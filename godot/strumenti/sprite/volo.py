"""Gli aerei in volo del menu principale: python volo.py [modulo...]   (tutti se non si dice quale)

Stessi modelli e stesse livree dell'hangar, ma in virata, con il sole basso alle spalle e le eliche che girano.
Scrive assets/ui/art/flight/<id>.webp. Variabili: LARGO (pixel, 1500), CAMP (campioni, 48), USCITA (cartella).
"""
import importlib
import os
import sys
import time
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [QUI]
import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image
import banco as B

LARGO, CAMP = int(os.environ.get('LARGO', 1500)), int(os.environ.get('CAMP', 48))
ALTO = round(LARGO * .62)
USCITA = os.environ.get('USCITA', os.path.normpath(os.path.join(QUI, '..', '..', 'assets', 'ui', 'art', 'flight')))
SOLO_POSTO = os.environ.get('SOLO_POSTO', '')      # cartella delle immagini di prima (stessa LARGO): si rifa' solo il posto di guida
MEZZI = ['wildcat_f4f', 'folgore_c202', 'dauntless_sbd', 'lightning_p38', 'airacobra_p39', 'devastator_tbd', 'spitfire_mk5', 'shinden_j7w', 'warhawk_p40',
         'pesce_exo1', 'falce_ooma', 'pfeil_do335', 'sturmovik_il2', 'hurricane_mk2', 'dewoitine_d520']
IMBARDATA, ROLLIO, BECCHEGGIO, OCCHIO = 218, 16, 4, 13


def disco(pale, n=768):
    """Pale in movimento: una scia sfumata per pala e un filo giallo dove passano le punte."""
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    x, y = (x + .5) / n * 2 - 1, (y + .5) / n * 2 - 1
    r, th = np.hypot(x, y), np.arctan2(y, x)
    passo = 2 * np.pi / pale
    d = (th - .5) % passo
    scia = np.exp(-d / .5) + np.exp(-(passo - d) / .07)
    tondo = lambda a, b, v: np.clip((v - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((v - a) / (b - a), 0, 1))
    pieno = (1 - tondo(.96, .995, r)) * tondo(.05, .18, r)
    punta = tondo(.90, .92, r)
    a = pieno * ((.05 + .40 * np.clip(scia, 0, 1)) * (1 - punta) + punta * (.10 + .30 * np.clip(scia, 0, 1)))
    luce = np.exp(-(((th + 2.3 + np.pi) % (2 * np.pi) - np.pi) / .34) ** 2) * tondo(.2, .5, r) * (1 - punta)
    c = np.array([40, 44, 48], np.float32) * (1 - punta[..., None]) + np.array([214, 168, 58], np.float32) * punta[..., None]
    c = c * (1 - .75 * luce[..., None]) + np.array([255, 236, 200], np.float32) * .75 * luce[..., None]
    a = np.clip(a + pieno * luce * .12, 0, .75) * 255
    return Image.fromarray(np.dstack([c, a]).clip(0, 255).astype(np.uint8), 'RGBA')


def monta_elica(e):
    m = bpy.data.materials.new('disco')
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    t, d, v, x, o = (N('ShaderNode' + k) for k in ('TexImage', 'BsdfDiffuse', 'BsdfTransparent', 'MixShader', 'OutputMaterial'))
    t.image, t.extension = B._img(disco(e.get('pale', 3)), 'disco'), 'CLIP'
    L(t.outputs['Color'], d.inputs['Color'])
    L(t.outputs['Alpha'], x.inputs[0])
    L(v.outputs[0], x.inputs[1])
    L(d.outputs[0], x.inputs[2])
    L(x.outputs[0], o.inputs[0])
    px, py, pz, R = e['x'], e['y'] + .02, e['z'], e['r']
    me = bpy.data.meshes.new('disco')
    me.from_pydata([(px - R, py, pz - R), (px + R, py, pz - R), (px + R, py, pz + R), (px - R, py, pz + R)], [], [(0, 1, 2, 3)])
    uv = me.uv_layers.new()
    for i, c in enumerate([(0, 0), (1, 0), (1, 1), (0, 1)]):
        uv.data[i].uv = c
    me.materials.append(m)
    ob = bpy.data.objects.new('disco', me)
    bpy.context.collection.objects.link(ob)
    ob.visible_shadow = False


def luci():
    # sole basso dietro a sinistra (filo caldo), cielo chiaro davanti, riflesso del mare dal basso
    for nome, d, forza, col, ang in (('sole', (-.70, .55, .42), 7.0, (1, .72, .42), 4), ('cielo', (-.30, -.70, .62), 3.0, (1, .94, .86), 16),
                                     ('mare', (.55, -.55, -.40), .8, (.42, .66, .95), 40)):
        l = bpy.data.lights.new(nome, 'SUN')
        l.energy, l.color, l.angle = forza, col, np.radians(ang)
        o = bpy.data.objects.new(nome, l)
        bpy.context.collection.objects.link(o)
        o.rotation_euler = Vector(d).to_track_quat('Z', 'Y').to_euler()


def inquadra(perno):
    """Camera ferma attorno all'aereo in posa, con un margine per il dondolio."""
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in bpy.context.scene.objects:
        if o.type in ('MESH', 'CURVE'):
            e = o.evaluated_get(dg)
            m = e.to_mesh()
            v = np.empty(len(m.vertices) * 3, np.float32)
            m.vertices.foreach_get('co', v)
            M = np.array(e.matrix_world)
            pts.append(v.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3])
            e.to_mesh_clear()
    p = np.concatenate(pts)
    c = (p.min(0) + p.max(0)) / 2
    p = p - c
    el, dist = np.radians(OCCHIO), np.abs(p).max() * 5
    oc = np.array([0, -np.cos(el), np.sin(el)]) * dist
    q = p - oc
    z = q @ (-oc / dist)
    x, y = q[:, 0] / z, q @ np.array([0, np.sin(el), np.cos(el)]) / z
    cd = bpy.data.cameras.new('volo')
    cam = bpy.data.objects.new('volo', cd)
    s = bpy.context.scene
    s.collection.objects.link(cam)
    s.camera = cam
    largo = max(x.max() - x.min(), (y.max() - y.min()) * LARGO / ALTO) * 1.04
    cd.lens = cd.sensor_width / largo
    cd.shift_x, cd.shift_y = (x.min() + x.max()) / 2 / largo, (y.min() + y.max()) / 2 / largo
    cam.location = Vector(oc + c)
    cam.rotation_euler = Vector(oc).to_track_quat('Z', 'Y').to_euler()


def scatta(nome):
    B.OPACO = .06
    s = B.nuovo(CAMP)
    meta = importlib.import_module('mezzi.' + nome).costruisci()
    for e in meta['eliche']:
        monta_elica(e)
    perno = B.perno()
    g = np.radians
    perno.matrix_world = Matrix.Rotation(g(IMBARDATA), 4, 'Z') @ Matrix.Rotation(g(BECCHEGGIO), 4, 'X') @ Matrix.Rotation(g(ROLLIO), 4, 'Y')
    luci()
    inquadra(perno)
    s.render.resolution_x, s.render.resolution_y = LARGO, ALTO
    r = B.solo_posto(perno, LARGO, ALTO) if SOLO_POSTO else None
    x = B._fotografa(LARGO, ALTO, 1)
    a = x[..., 3:]
    lin = np.clip(x[..., :3] / np.maximum(a, 1e-4), 0, None)
    c = np.where(lin <= .0031308, lin * 12.92, 1.055 * np.maximum(lin, 1e-8) ** (1 / 2.4) - .055)
    im = Image.fromarray((np.clip(np.concatenate([B.gradazione(np.clip(c, 0, 1)), a], -1), 0, 1) * 255 + .5).astype(np.uint8), 'RGBA')
    os.makedirs(USCITA, exist_ok=True)
    f = os.path.join(USCITA, meta['id'] + '.webp')
    im = B.nitido(B.vetro_liscio(im), 45)
    if r:
        im = B.innesta(Image.open(os.path.join(SOLO_POSTO, meta['id'] + '.webp')), im, r)
    im.save(f, quality=90, alpha_quality=95, method=5)
    return f


if __name__ == '__main__':
    for n in sys.argv[1:] or MEZZI:
        t = time.time()
        f = scatta(n)
        print(n, round(time.time() - t), 's', os.path.getsize(f) // 1024, 'KB', flush=True)
