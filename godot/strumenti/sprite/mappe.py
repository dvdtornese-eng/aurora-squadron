"""Mappe di vernice dell'officina: python mappe.py [modulo...]   (tutti se non si dice quale)

Per ogni immagine di un aereo (volo, tonneau, hangar, menu) scatta dalla stessa camera una mappa della stessa forma:
R, G = punto del modello (x verso l'ala destra, y verso il muso), B = vernice di base, A = vernice di rifinitura.
Dove B e A sono zero non si tinge: insegne, scritte, vetri, metallo, motore. Il gioco (shaders/view/paint.gdshaderinc) con questa
mappa colora la materia e lascia luci, ombre e lamiere del rendering. Scrive assets/paint/.
"""
import colorsys
import importlib
import json
import os
import sys
import time
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [QUI]
import bpy
import numpy as np
from mathutils import Matrix
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt
import tela as T
import banco as B

RADICE = os.path.normpath(os.path.join(QUI, '..', '..'))
USCITA = os.path.join(RADICE, 'assets', 'paint')
BASE, RIFINITURA, INTATTA = (255, 0, 0), (0, 255, 0), (0, 0, 0)
INSEGNE = ('hinomaru', 'stella_usa', 'coccarda', 'stella')
CAMPIONI = 8
ZONE = {}      # nome del materiale -> materiale che emette la zona


# ---------- le tele ricordano che cosa e' stato dipinto ----------
def _zona_di(colore):
    r, g, b = (v / 255 for v in T.rgb(colore))
    _, s, v = colorsys.rgb_to_hsv(r, g, b)
    return RIFINITURA if s > .55 and v > .42 else BASE


def _prepara_tele():
    init, incolla, pannello, testo = T.Tela.__init__, T.Tela.incolla, T.Tela.pannello, T.Tela.testo

    def nuovo(self, *a, **k):
        init(self, *a, **k)
        self.zona = Image.new('RGB', (self.w, self.h), BASE)
        self.ferma = None      # None: la zona segue il colore; altrimenti vale questa ('nulla' = non toccarla)

    def dipingi(self, colore, maschera, alfa=1.0):
        incolla(self, colore, maschera, alfa)
        if self.ferma == 'nulla' or alfa < .6:
            return
        self.zona.paste(self.ferma or _zona_di(colore), (0, 0), maschera.point(lambda v: 255 if v > 127 else 0))

    def solco(self, *a, **k):
        prima, self.ferma = self.ferma, 'nulla'
        pannello(self, *a, **k)
        self.ferma = prima

    def scritta(self, x, y, s, alto, colore='#e8e6dc', ang=0.0, alfa=1.0, font=T.FONT, specchio=False):
        col, self.col = self.col, self.zona
        testo(self, x, y, s, alto, '#000000', ang, 1.0, font, specchio)
        self.col = col
        testo(self, x, y, s, alto, colore, ang, alfa, font, specchio)
        self.scritte.pop()

    def intatta(f):
        def g(self, *a, **k):
            prima, self.ferma = self.ferma, INTATTA
            f(self, *a, **k)
            self.ferma = prima
        return g

    T.Tela.__init__, T.Tela.incolla, T.Tela.pannello, T.Tela.testo = nuovo, dipingi, solco, scritta
    for nome in INSEGNE:
        setattr(T.Tela, nome, intatta(getattr(T.Tela, nome)))


class _TelaZona:
    """Una tela che al posto dei colori porta le zone: la vernice la proietta come quella vera."""
    def __init__(self, t):
        self.xmin, self.xmax, self.ymin, self.ymax = t.xmin, t.xmax, t.ymin, t.ymax
        self.col, self.scritte, self._t = t.zona, t.scritte, t
        self.ril, self.met, self.lucido = (Image.new('L', (4, 4), v) for v in (128, 0, 128))

    def fianco_sinistro(self):
        col, self._t.col = self._t.col, self._t.zona
        try:
            return self._t.fianco_sinistro()
        finally:
            self._t.col = col


def _emette(m, da):
    nt = m.node_tree
    e, o = nt.nodes.new('ShaderNodeEmission'), nt.nodes.new('ShaderNodeOutputMaterial')
    nt.links.new(da, e.inputs[0])
    nt.links.new(e.outputs[0], o.inputs[0])
    o.is_active_output = True
    for n in [n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL' and n != o]:
        nt.nodes.remove(n)


def _prepara_vernice():
    vera = B.vernice

    def vernice(nome, sopra, sotto=None, lato=None, rilievo=.012, lustro=.12):
        m = vera(nome, sopra, sotto, lato, rilievo, lustro)
        z = vera(nome + '-zona', *(t and _TelaZona(t) for t in (sopra, sotto, lato)))
        nt = z.node_tree
        for n in nt.nodes:
            if n.type == 'TEX_IMAGE':
                n.interpolation = 'Linear'
                if n.image.colorspace_settings.name != 'Non-Color':
                    n.image.colorspace_settings.name = 'Non-Color'
        b = nt.nodes['Principled BSDF']
        _emette(z, b.inputs['Base Color'].links[0].from_socket)
        ZONE[m.name] = z
        return m
    B.vernice = vernice


def _nero():
    m = bpy.data.materials.get('intatto')
    if m:
        return m
    m = bpy.data.materials.new('intatto')
    m.use_nodes = True
    rgb = m.node_tree.nodes.new('ShaderNodeRGB')
    rgb.outputs[0].default_value = (0, 0, 0, 1)
    _emette(m, rgb.outputs[0])
    return m


def _mat_punti(rif, lato_m):
    m = bpy.data.materials.new('punti')
    m.use_nodes = True
    nt = m.node_tree
    tc, v = nt.nodes.new('ShaderNodeTexCoord'), nt.nodes.new('ShaderNodeVectorMath')
    tc.object = rif
    v.operation = 'MULTIPLY_ADD'
    v.inputs[1].default_value = (1 / lato_m,) * 3
    v.inputs[2].default_value = (.5, .5, .5)
    nt.links.new(tc.outputs['Object'], v.inputs[0])
    _emette(m, v.outputs[0])
    return m


class Modello:
    """Un aereo pronto per le mappe: si mette in posa come per lo sprite, poi si scatta."""
    def __init__(self, nome, hangar=False, eliche=False):
        ZONE.clear()
        self.s = B.nuovo(CAMPIONI)
        self.s.cycles.use_denoising = False
        self.s.cycles.filter_width = .9
        self.mod = importlib.import_module('mezzi.' + nome)
        import aereo as A
        A.A_BORDO = not hangar      # come nelle foto: a terra i sedili sono vuoti
        self.meta = self.mod.costruisci() or self.mod.META
        self.meta = {**self.mod.META, **self.meta}
        if hangar:
            M = A.Materiali()
            for i, e in enumerate(self.meta['eliche']):
                A.elica_ferma(M, e['x'], e['y'], e['z'], e['r'], e.get('pale', 3), ang=.35 + i * .7, punta=e.get('punta', '#d8b13a'))
        if eliche:
            import volo as V
            for e in self.meta['eliche']:
                V.monta_elica(e)
        self.perno = B.perno()
        self.rif = bpy.data.objects.new('riferimento', None)
        self.s.collection.objects.link(self.rif)
        self.rif.parent = self.perno
        self.lato_m = self.meta['apertura_m'] * 1.3
        nero = _nero()
        for o in self.s.objects:
            if o.type not in ('MESH', 'CURVE'):
                continue
            for slot in o.material_slots:
                if slot.material:
                    slot.material = ZONE.get(slot.material.name, nero)
        self.punti = _mat_punti(self.rif, self.lato_m)

    def scatta(self, W, H):
        """Mappa RGBA di W x H con la camera e la posa correnti."""
        s = self.s
        s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage = W, H, 100
        zona = B._fotografa(W, H, 1)
        s.view_layers[0].material_override = self.punti
        punti = B._fotografa(W, H, 1)
        s.view_layers[0].material_override = None
        a = zona[..., 3:]
        self.pieno = pieno = a[..., 0] > .35
        piano = lambda x: x / np.maximum(a, 1e-4)
        out = np.dstack([piano(punti)[..., :2], piano(zona)[..., :2]])
        if pieno.any():      # oltre il bordo si ripete il vicino: niente frange quando il gioco filtra
            i = distance_transform_edt(~pieno, return_distances=False, return_indices=True)
            out = out[i[0], i[1]]
        return (np.clip(out, 0, 1) * 255 + .5).astype(np.uint8)


def _salva(immagine, nome):
    immagine.save(os.path.join(USCITA, nome), lossless=True, exact=True, method=6, quality=90)


def _img(a):
    return Image.fromarray(a, 'RGBA')


def volo_di_gioco(nome):
    """Strisce di virata e tonneau (stessa misura dello sprite) e pezzi dell'esplosione."""
    import produci as P
    m = Modello(nome)
    meta = m.meta
    mpu = meta['apertura_m'] / meta['apertura_u']
    fitto = meta.get('pxu', B.PXU)
    W, H = (int(round(v * fitto)) for v in meta['riquadro_u'])
    centro = meta.get('centro_u', (0, 0))
    B._camera(meta['riquadro_u'][0] * mpu, meta['riquadro_u'][1] * mpu, (centro[0] * mpu, -centro[1] * mpu))

    def pose(angoli):
        foto = []
        for a in angoli:
            m.perno.rotation_euler = (0, np.radians(a), 0)
            foto.append(_img(m.scatta(W, H)))
        return foto
    virata = meta.get('virate', P.VIRATA)
    dritte = pose(virata)
    sprite = meta['id']
    _salva(P.striscia(dritte)[0], sprite + '.webp')
    if meta.get('tonneau', True):
        _salva(P.striscia(pose(P.GIRO))[0], sprite + '_roll.webp')
    livello = dritte[virata.index(0)]
    voce = json.load(open(os.path.join(RADICE, 'assets', 'aircraft', 'manifest.json')))[sprite]
    foglio = Image.open(os.path.join(RADICE, 'assets', 'aircraft', voce['debris']['file']))
    pezzi = Image.new('RGBA', foglio.size)
    for p in voce['debris']['parts']:
        x, y, w, h = p['rect']
        cx, cy = W / 2 + p['x'] * voce['scale'], H / 2 + p['y'] * voce['scale']
        x0, y0 = int(round(cx - w / 2)), int(round(cy - h / 2))
        pezzi.paste(livello.crop((x0, y0, x0 + w, y0 + h)), (x, y))
    _salva(pezzi, sprite + '_debris.webp')
    # misure per i disegni (in coordinate di mappa) e luminanza media di ogni zona nello sprite
    colore = np.asarray(Image.open(os.path.join(RADICE, 'assets', 'aircraft', voce['file'])).convert('RGBA'), np.float32) / 255
    colore = colore[:, voce['level'] * W:(voce['level'] + 1) * W]
    a = np.asarray(livello, np.float32) / 255
    dentro = colore[..., 3] > .9
    ys = a[..., 1][dentro]
    xs = a[..., 0][dentro]
    lum = colore[..., :3] @ np.array([.3, .59, .11], np.float32)
    media = lambda zona, d: float(np.median(lum[zona])) if zona.sum() > 40 else d
    base = media(dentro & (a[..., 2] > .8), .4)
    return sprite, dict(x=[round(float(xs.min()), 4), round(float(xs.max()), 4)], y=[round(float(ys.min()), 4), round(float(ys.max()), 4)],
                        lum=[round(base, 3), round(media(dentro & (a[..., 3] > .8), base), 3)])


def hangar(nome):
    """Le 36 viste dell'hangar a meta' misura, nella stessa griglia dei fogli a colori."""
    import giostra as G
    m = Modello(nome, hangar=True)
    bpy.context.view_layer.update()
    G.camera(m.perno)
    LF, HF = G.LF // 2, G.HF // 2
    foto = []
    for k in range(G.VISTE):
        m.perno.rotation_euler = (0, 0, np.radians(G.EROE + k * 360 / G.VISTE))
        foto.append(_img(m.scatta(LF, HF)))
    # la griglia e' quella di giostra.salva: stessi riquadri in proporzione, percio' stesse coordinate UV
    W, H = G.LF * 4 // 2, G.HF * 5 // 2
    for f, tag in enumerate('ab'):
        im = Image.new('RGBA', (W, H))
        for i, x in enumerate(foto[f * 18:f * 18 + 18]):
            x0, y0 = i % 4 * G.LF / 2, i // 4 * G.HF / 2
            x1, y1 = (i % 4 + 1) * G.LF / 2, (i // 4 + 1) * G.HF / 2
            cella = (int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1)))
            im.paste(x.resize((cella[2] - cella[0], cella[3] - cella[1]), Image.NEAREST), cella[:2])
        _salva(im, f"{m.meta['id']}_{tag}.webp")


def menu(nome):
    """La virata del menu principale."""
    import volo as V
    m = Modello(nome, eliche=True)
    g = np.radians
    m.perno.matrix_world = Matrix.Rotation(g(V.IMBARDATA), 4, 'Z') @ Matrix.Rotation(g(V.BECCHEGGIO), 4, 'X') @ Matrix.Rotation(g(V.ROLLIO), 4, 'Y')
    V.inquadra(m.perno)      # con i dischi delle eliche, come la foto: senza, la vernice cade spostata
    for o in m.s.objects:
        if o.name.startswith('disco'):
            o.hide_render = True
    mappa = m.scatta(V.LARGO // 2, V.ALTO // 2)
    foto = Image.open(os.path.join(V.USCITA, m.meta['id'] + '.webp')).convert('RGBA').resize((mappa.shape[1], mappa.shape[0]))
    fuori = float((np.asarray(foto)[..., 3][m.pieno] < 60).mean())
    if fuori > .01:
        raise SystemExit(f"{nome}: la mappa del menu non combacia con la foto, {fuori:.1%} dell'aereo cade fuori")
    _salva(_img(mappa), m.meta['id'] + '_flight.webp')


if __name__ == '__main__':
    os.makedirs(USCITA, exist_ok=True)
    _prepara_tele()
    _prepara_vernice()
    import volo as V
    solo = os.environ.get('SOLO', 'volo,hangar,menu').split(',')
    for nome in sys.argv[1:] or V.MEZZI:
        t = time.time()
        if 'volo' in solo:
            sprite, voce = volo_di_gioco(nome)
            p = os.path.join(USCITA, 'manifest.json')
            import fcntl
            with open(os.path.join(B.TMP, 'paint.lock'), 'w') as lucchetto:
                fcntl.flock(lucchetto, fcntl.LOCK_EX)
                d = json.load(open(p)) if os.path.exists(p) else {}
                d[sprite] = voce
                with open(p, 'w') as f:
                    json.dump(dict(sorted(d.items())), f, indent=1)
                    f.write('\n')
        if 'hangar' in solo:
            hangar(nome)
        if 'menu' in solo:
            menu(nome)
        print('FATTO', nome, round(time.time() - t), 's', flush=True)
