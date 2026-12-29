"""Misura quanto e' piatto ogni nemico e lo scrive nel manifest (ART-BIBLE, «Volume»):  python rilievo.py [modulo...]

`piatto` = parte del contorno che guarda ancora dritta verso chi gioca. Il cartone ha la faccia piatta fino al taglio
(0,4-0,8); un corpo con spessore e bordo tondo gira via dalla parte dell'orlo (0,1-0,3). Lo misura la geometria (normali),
non il colore: le livree non lo ingannano. Gli aerei zombie hanno gia' la mappa delle normali accanto al foglio, e si leggono
da li' (senza Blender). Mezzi di terra, navi e convoglio (strumenti/arte) si misurano con `mezzi`, da rifare dopo ogni
mezzi.py perche' riscrive il manifest; i massi se la scrivono da soli (rocce.py). La prova tests/collaudo/prova_volume.gd rifiuta chi non ha la misura o supera il tetto.
    python rilievo.py mezzi                  # solo mezzi, navi e convoglio
    python rilievo.py --prova modulo id      # stampa soltanto
"""
import importlib
import json
import os
import sys
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [QUI, os.path.join(QUI, '..', 'sprite')]
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt

MODULI = ('pezzi', 'marea', 'mutazione', 'macchine', 'invasione', 'octopus', 'prigionieri', 'stracci', 'pirati', 'armi', 'poteri')
RADICE = os.path.abspath(os.path.join(QUI, '..', '..', 'assets'))


def piatto(normali, alfa):
    """normali = immagine RGB (z nel blu), alfa = maschera della stessa misura. Guarda i 3 pixel lungo il contorno."""
    z = np.asarray(normali.convert('RGB'), np.float32)[..., 2] / 127.5 - 1
    dentro = np.asarray(alfa) > 24        # anche le membrane trasparenti contano per intero
    orlo = dentro & (distance_transform_edt(dentro) <= 3)
    return round(float((z[orlo] > .9).mean()), 3) if orlo.any() else 0.0


def del_soggetto(d):
    import cuoci as C
    B = C.B
    import kit as K
    import bpy
    B.nuovo(1)
    e = K.perno()
    d['fn'](K)
    for o in list(bpy.context.scene.objects):
        if o is not e and o.parent is None and o.type not in ('LIGHT', 'CAMERA', 'EMPTY'):
            o.parent = e
    prima, B.PXU = B.PXU, d.get('pxu', 4)
    foto, normali = B.scatta(d['w'], d['h'], 1.0, d.get('centro', (0, 0)), ss=1, normali=True)
    B.PXU = prima
    return piatto(normali, foto.getchannel('A'))


def scrivi(cartella, id, valore):
    p = os.path.join(RADICE, cartella, 'manifest.json')
    m = json.load(open(p))
    if id in m:
        m[id]['piatto'] = valore
        with open(p, 'w') as f:
            json.dump(m, f, ensure_ascii=False, indent=1)
            f.write('\n')


def zombie():
    p = os.path.join(RADICE, 'zombies', 'manifest.json')
    for id, d in json.load(open(p)).items():
        if 'normal' not in d:
            continue
        foto = Image.open(os.path.join(RADICE, 'zombies', d['file'])).convert('RGBA')
        n = Image.open(os.path.join(RADICE, 'zombies', d['normal']))
        v = piatto(n, foto.getchannel('A').resize(n.size))
        scrivi('zombies', id, v)
        print('zombie', id, v, flush=True)


def mezzi(prova=False):
    """Mezzi e navi: si rifa' il modello e lo si guarda dall'alto con un materiale che scrive le normali."""
    sys.path.insert(0, os.path.join(QUI, '..', 'arte'))
    import tempfile
    import mezzi_kit as M
    import bpy
    file = os.path.join(tempfile.mkdtemp(), 'n.png')
    for modulo, cartella, scala in (('mezzi_terra', 'enemies/ground', 4), ('mezzi_mare', 'enemies/sea', 4), ('mezzi_navi', 'enemies/sea', 4), ('mezzi_convoglio', 'bosses', 3)):
        for id, p in importlib.import_module(modulo).PEZZI.items():
            if '_dead' in id or id.endswith('_under'):        # relitti e sagoma sott'acqua non sono masse
                continue
            w, h, fn, opzioni = p[:4]
            k = M.Kit(w, h, scala, seme=sum(map(ord, id)), **opzioni)
            fn(k)
            sc = bpy.context.scene
            camera = bpy.data.cameras.new('c'); camera.type = 'ORTHO'; camera.clip_end = 1000; camera.ortho_scale = max(w, h)
            occhio = bpy.data.objects.new('c', camera); occhio.location = (0, 0, 300); sc.collection.objects.link(occhio); sc.camera = occhio
            m = bpy.data.materials.new('n'); m.use_nodes = True; N = m.node_tree.nodes; L = m.node_tree.links; N.clear()
            g = N.new('ShaderNodeNewGeometry'); v = N.new('ShaderNodeVectorMath'); v.operation = 'MULTIPLY_ADD'
            L.new(g.outputs['Normal'], v.inputs[0]); v.inputs[1].default_value = v.inputs[2].default_value = (.5, .5, .5)
            e = N.new('ShaderNodeEmission'); L.new(v.outputs[0], e.inputs[0]); L.new(e.outputs[0], N.new('ShaderNodeOutputMaterial').inputs[0])
            sc.view_layers[0].material_override = m
            r = sc.render; r.engine = 'CYCLES'; sc.cycles.samples = 4; sc.cycles.use_denoising = False
            r.film_transparent = True; r.resolution_x, r.resolution_y = w * scala, h * scala; r.filepath = file
            sc.view_settings.view_transform = 'Raw'; r.image_settings.file_format = 'PNG'; r.image_settings.color_mode = 'RGBA'
            bpy.ops.render.render(write_still=True)
            im = Image.open(file).convert('RGBA')
            valore = piatto(im, im.getchannel('A'))
            print(modulo, id, valore, flush=True)
            if not prova:
                scrivi(cartella, id, valore)


if __name__ == '__main__' and 'mezzi' in sys.argv[1:]:
    mezzi('--prova' in sys.argv)
elif __name__ == '__main__':
    import cuoci as C
    sys.modules['cuoci'] = C
    arg = [a for a in sys.argv[1:] if not a.startswith('--')]
    prova = '--prova' in sys.argv
    moduli = arg[:1] or MODULI
    for m in moduli:
        importlib.import_module(m)
    solo = arg[1:]
    for id, d in list(C.REGISTRO.items()):
        if d['tipo'] != 'corpo' or (solo and id not in solo):
            continue
        v = del_soggetto(d)
        print(d['fn'].__module__, id, v, flush=True)
        if not prova:
            scrivi(d['cartella'], id, v)
    if not arg:
        zombie()
        mezzi(prova)
