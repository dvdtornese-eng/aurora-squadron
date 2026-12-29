"""Banco: scena di Blender (Cycles, solo CPU), materiali, luce e scatto degli sprite.

Regole comuni con gli scenari: vista ortografica dall'alto, sole da in alto a sinistra nello schermo,
vista Standard, luce calda e ombre fredde, niente contorni neri.
"""
import json
import os
import sys
import bpy
import numpy as np
from mathutils import Vector
from PIL import Image

PXU = 4                         # pixel dello sprite per unita' logica del gioco (campo 360 x 640)
SOLE = np.array([-.48, .58, .66])  # verso il sole, y in su (nello schermo y e' -0.58)
QUI = os.path.dirname(os.path.abspath(__file__))
TMP = os.environ.get('SPRITE_TMP', '/tmp/sprite-tmp')
os.makedirs(TMP, exist_ok=True)


def nuovo(campioni=18, thread=None):
    """Scena vuota pronta allo scatto."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module='cycles')
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    c = s.cycles
    c.device, c.samples, c.use_denoising = 'CPU', campioni, True
    c.max_bounces, c.transparent_max_bounces = 5, 10
    c.caustics_reflective = c.caustics_refractive = False
    c.pixel_filter_type, c.filter_width = 'BLACKMAN_HARRIS', 1.1
    s.render.film_transparent = True
    s.render.use_persistent_data = True
    s.view_settings.view_transform = 'Standard'
    s.view_settings.look = 'None'
    if thread or os.environ.get('SPRITE_THREAD'):
        s.render.threads_mode, s.render.threads = 'FIXED', int(thread or os.environ['SPRITE_THREAD'])
    w = bpy.data.worlds.new('cielo')
    s.world = w
    w.use_nodes = True
    nt = w.node_tree
    nt.nodes.clear()
    out, bg = nt.nodes.new('ShaderNodeOutputWorld'), nt.nodes.new('ShaderNodeBackground')
    tc, sep = nt.nodes.new('ShaderNodeTexCoord'), nt.nodes.new('ShaderNodeSeparateXYZ')
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    # sotto: il mare che rimanda blu; orizzonte chiaro; zenit azzurro
    el = ramp.color_ramp.elements
    el[0].position, el[0].color = 0.0, (.02, .05, .09, 1)
    el[1].position, el[1].color = 1.0, (.36, .52, .78, 1)
    for p, col in ((.48, (.05, .10, .15, 1)), (.54, (.75, .80, .82, 1)), (.72, (.48, .62, .82, 1))):
        e = el.new(p)
        e.color = col
    mp = nt.nodes.new('ShaderNodeMapRange')
    mp.inputs['From Min'].default_value = -1
    nt.links.new(tc.outputs['Generated'], sep.inputs[0])
    nt.links.new(sep.outputs['Z'], mp.inputs['Value'])
    nt.links.new(mp.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], bg.inputs[0])
    bg.inputs[1].default_value = .62
    nt.links.new(bg.outputs[0], out.inputs[0])
    return s


def luce(verso=1, sole=4.3, radente=1.1):
    """verso = 1: soggetto col muso in su; -1: soggetto che in gioco vola verso il basso (ruotato di 180 gradi),
    cosi' la luce cotta torna dalla parte giusta quando il gioco lo gira."""
    d = SOLE * np.array([verso, verso, 1])

    def sun(dire, forza, col, ang, nome):
        l = bpy.data.lights.new(nome, 'SUN')
        l.energy, l.color, l.angle = forza, col, np.radians(ang)
        o = bpy.data.objects.new(nome, l)
        bpy.context.collection.objects.link(o)
        from mathutils import Vector
        o.rotation_euler = Vector(dire).to_track_quat('Z', 'Y').to_euler()
        return o
    sun(d, sole, (1, .93, .82), 2.0, 'sole')
    sun((-d[0], -d[1], .35), radente, (.62, .80, 1), 12, 'controluce')


# ---------- materiali ----------
def _img(pil, nome, colore=True):
    p = os.path.join(TMP, f'{nome}-{os.getpid()}.png')
    pil.save(p, compress_level=1)
    im = bpy.data.images.load(p)
    im.pack()
    os.remove(p)
    if not colore:
        im.colorspace_settings.name = 'Non-Color'
    return im


def materiale(nome, colore='#808080', ruvido=.5, metallo=0.0, lustro=0.0, luce_propria=0.0, alfa=1.0):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    from tela import rgb
    c = [(v / 255) for v in rgb(colore)]
    lin = [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in c]
    b.inputs['Base Color'].default_value = (*lin, 1)
    b.inputs['Roughness'].default_value = ruvido
    b.inputs['Metallic'].default_value = metallo
    b.inputs['Coat Weight'].default_value = lustro
    b.inputs['Alpha'].default_value = alfa
    if luce_propria:
        b.inputs['Emission Color'].default_value = (*lin, 1)
        b.inputs['Emission Strength'].default_value = luce_propria
    return m


def vernice(nome, sopra, sotto=None, lato=None, rilievo=.012, lustro=.12):
    """Vernice dalle tele: sopra proietta dall'alto, sotto dal basso, lato di fianco (x della tela = y del mezzo,
    y della tela = z del mezzo). Le proiezioni si scelgono secondo dove guarda la superficie."""
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    L, N = nt.links.new, nt.nodes.new
    tc = N('ShaderNodeTexCoord')
    sep = N('ShaderNodeSeparateXYZ')
    L(tc.outputs['Object'], sep.inputs[0])

    def proietta(t, ax, ay, tag, colore=None):
        u, v = N('ShaderNodeMapRange'), N('ShaderNodeMapRange')
        for n, a, lo, hi in ((u, ax, t.xmin, t.xmax), (v, ay, t.ymin, t.ymax)):
            n.clamp = False
            n.inputs['From Min'].default_value, n.inputs['From Max'].default_value = lo, hi
            L(sep.outputs[a], n.inputs['Value'])
        c = N('ShaderNodeCombineXYZ')
        L(u.outputs[0], c.inputs[0])
        L(v.outputs[0], c.inputs[1])
        r = []
        # colore, e in un'unica immagine: rilievo (R), metallo (G), ruvidita' (B)
        for pil, col, k in ((colore or t.col, True, 'col'), (Image.merge('RGB', (t.ril, t.met, t.lucido)), False, 'dati')):
            n = N('ShaderNodeTexImage')
            n.image, n.extension, n.interpolation = _img(pil, f'{nome}-{tag}-{k}', col), 'EXTEND', 'Cubic'
            L(c.outputs[0], n.inputs[0])
            r.append(n.outputs[0])
        return r
    col, dati = proietta(sopra, 'X', 'Y', 'sopra')
    geo = N('ShaderNodeNewGeometry')
    tr = N('ShaderNodeVectorTransform')
    tr.vector_type, tr.convert_from, tr.convert_to = 'NORMAL', 'WORLD', 'OBJECT'
    L(geo.outputs['True Normal'], tr.inputs[0])
    ns = N('ShaderNodeSeparateXYZ')
    L(tr.outputs[0], ns.inputs[0])

    def mescola(a, bb, fatt):
        o = []
        for p, q in zip(a, bb):
            mx = N('ShaderNodeMix')
            mx.data_type = 'RGBA'
            L(fatt, mx.inputs[0])
            L(p, mx.inputs[6])
            L(q, mx.inputs[7])
            o.append(mx.outputs[2])
        return o

    def soglia(da, a, val):
        r = N('ShaderNodeMapRange')
        r.inputs['From Min'].default_value, r.inputs['From Max'].default_value = da, a
        L(val, r.inputs['Value'])
        return r.outputs[0]
    if lato:
        ab = N('ShaderNodeMath')
        ab.operation = 'ABSOLUTE'
        L(ns.outputs['X'], ab.inputs[0])
        fianco = proietta(lato, 'Y', 'Z', 'lato')
        if lato.scritte:            # a sinistra la tela si vede rovescia: li' va la copia con le scritte rigirate
            mx = N('ShaderNodeMix')
            mx.data_type = 'RGBA'
            L(soglia(.01, -.01, ns.outputs['X']), mx.inputs[0])
            L(fianco[0], mx.inputs[6])
            L(proietta(lato, 'Y', 'Z', 'lato-sx', lato.fianco_sinistro())[0], mx.inputs[7])
            fianco[0] = mx.outputs[2]
        col, dati = mescola((col, dati), fianco, soglia(.66, .74, ab.outputs[0]))
    if sotto:
        col, dati = mescola((col, dati), proietta(sotto, 'X', 'Y', 'sotto'), soglia(-.30, -.38, ns.outputs['Z']))
    L(col, b.inputs['Base Color'])
    s2 = N('ShaderNodeSeparateColor')
    L(dati, s2.inputs[0])
    L(s2.outputs['Green'], b.inputs['Metallic'])
    L(s2.outputs['Blue'], b.inputs['Roughness'])
    bu = N('ShaderNodeBump')
    bu.inputs['Distance'].default_value = rilievo
    bu.inputs['Strength'].default_value = 1
    L(s2.outputs['Red'], bu.inputs['Height'])
    L(bu.outputs[0], b.inputs['Normal'])
    b.inputs['Coat Weight'].default_value = lustro
    b.inputs['Coat Roughness'].default_value = .25
    return m


OPACO = .15                     # velo del vetro: poco, cosi' si vede il pilota e la goccia resta fine


def vetro(nome='vetro', tinta=(.62, .84, .96), opaco=None):
    """Vetro fine che si legge anche in piccolo: trasparente, un riflesso netto, orlo appena azzurro."""
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    o, tr, gl, df = N('ShaderNodeOutputMaterial'), N('ShaderNodeBsdfTransparent'), N('ShaderNodeBsdfGlossy'), N('ShaderNodeBsdfDiffuse')
    gl.inputs['Roughness'].default_value = .06
    df.inputs[0].default_value = (*tinta, 1)
    a, b = N('ShaderNodeMixShader'), N('ShaderNodeMixShader')
    a.inputs[0].default_value = OPACO if opaco is None else opaco
    L(tr.outputs[0], a.inputs[1])
    L(df.outputs[0], a.inputs[2])
    fr = N('ShaderNodeLayerWeight')
    fr.inputs[0].default_value = .35
    mr = N('ShaderNodeMapRange')
    mr.inputs['To Min'].default_value, mr.inputs['To Max'].default_value = .07, .70
    L(fr.outputs['Facing'], mr.inputs['Value'])
    L(mr.outputs[0], b.inputs[0])
    L(a.outputs[0], b.inputs[1])
    L(gl.outputs[0], b.inputs[2])
    L(b.outputs[0], o.inputs[0])
    return m


# ---------- scatto ----------
def perno(nome='perno'):
    """Raccoglie tutti gli oggetti senza genitore sotto un vuoto, cosi' il rollio gira tutto insieme."""
    e = bpy.data.objects.new(nome, None)
    bpy.context.collection.objects.link(e)
    for o in list(bpy.context.scene.objects):
        if o is not e and o.parent is None and o.type not in ('LIGHT', 'CAMERA', 'EMPTY'):
            o.parent = e
    return e


def _camera(larg_m, alt_m, centro=(0, 0)):
    s = bpy.context.scene
    cam = s.camera
    if cam is None:
        cam = bpy.data.objects.new('occhio', bpy.data.cameras.new('occhio'))
        s.collection.objects.link(cam)
        s.camera = cam
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = max(larg_m, alt_m)
    cam.data.clip_end = 2000
    cam.location, cam.rotation_euler = (centro[0], centro[1], 500), (0, 0, 0)
    return cam


def scatta(larg_u, alt_u, m_per_u, centro_u=(0, 0), ss=2, normali=True):
    """Fotografa la scena dall'alto. Misure in unita' logiche; torna (RGBA, normali) come immagini PIL a PXU px per unita'.
    ss = sovracampionamento: si scatta piu' grande e si riduce, cosi' i bordi restano puliti."""
    s = bpy.context.scene
    W, H = int(round(larg_u * PXU)), int(round(alt_u * PXU))
    s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage = W * ss, H * ss, 100
    _camera(larg_u * m_per_u, alt_u * m_per_u, (centro_u[0] * m_per_u, -centro_u[1] * m_per_u))
    col = _fotografa(W, H, ss)
    a = col[..., 3:]
    lin = np.clip(col[..., :3] / np.maximum(a, 1e-4), 0, None)
    srgb = np.where(lin <= .0031308, lin * 12.92, 1.055 * np.maximum(lin, 1e-8) ** (1 / 2.4) - .055)
    foto = Image.fromarray((np.clip(np.concatenate([gradazione(np.clip(srgb, 0, 1)), a], -1), 0, 1) * 255 + .5).astype(np.uint8), 'RGBA')
    if not normali:
        return foto, None
    # secondo scatto: ogni superficie emette la propria normale; pochi campioni, niente filtro del rumore
    vl, c = s.view_layers[0], s.cycles
    n0, d0 = c.samples, c.use_denoising
    vl.material_override, c.samples, c.use_denoising = _materiale_normali(), 8, False
    s.render.resolution_x, s.render.resolution_y = W, H
    q = _fotografa(W, H, 1)
    vl.material_override, c.samples, c.use_denoising = None, n0, d0
    n = q[..., :3] / np.maximum(q[..., 3:], 1e-4) * 2 - 1
    n = n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-4)
    n = np.where(q[..., 3:] > .02, n, np.array([0, 0, 1], np.float32))
    return foto, Image.fromarray(((n * .5 + .5) * 255 + .5).clip(0, 255).astype(np.uint8), 'RGB')


def _materiale_normali():
    m = bpy.data.materials.get('normali')
    if m:
        return m
    m = bpy.data.materials.new('normali')
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    g, v, e, o = N('ShaderNodeNewGeometry'), N('ShaderNodeVectorMath'), N('ShaderNodeEmission'), N('ShaderNodeOutputMaterial')
    v.operation = 'MULTIPLY_ADD'
    v.inputs[1].default_value = v.inputs[2].default_value = (.5, .5, .5)
    L(g.outputs['Normal'], v.inputs[0])
    L(v.outputs[0], e.inputs[0])
    L(e.outputs[0], o.inputs[0])
    return m


def _fotografa(W, H, ss):
    """Scatta e torna un array lineare premoltiplicato (H, W, 4), gia' ridotto di ss."""
    s = bpy.context.scene
    p = os.path.join(TMP, f'scatto-{os.getpid()}.exr')
    im = s.render.image_settings
    im.file_format, im.color_mode, im.color_depth, im.exr_codec = 'OPEN_EXR', 'RGBA', '16', 'ZIPS'
    s.render.filepath = p
    bpy.ops.render.render(write_still=True)
    import OpenEXR
    ch = OpenEXR.File(p, separate_channels=True).channels()
    x = np.stack([np.asarray(ch[k].pixels, np.float32) for k in 'RGBA'], -1)
    os.remove(p)
    x[..., 3] = np.clip(x[..., 3], 0, 1)
    return x.reshape(H, ss, W, ss, 4).mean((1, 3))


def gradazione(c):
    """Colore finale: ombre appena blu, luci appena calde, contrasto e colore un filo piu' vivi."""
    l = c @ np.array([.3, .59, .11], np.float32)
    l = l[..., None]
    k = np.clip(l, 0, 1)
    c = c + (1 - k) ** 2 * np.array([-.012, .0, .022], np.float32) + k ** 2 * np.array([.018, .008, -.014], np.float32)
    c = l + (c - l) * 1.14
    s = c * c * (3 - 2 * np.clip(c, 0, 1))
    return np.clip(c * .72 + s * .28, 0, 1)


def vetro_liscio(im):
    """Toglie la grana dal vetro che ha solo cielo dietro: li' la trasparenza e' a caso, punto per punto, e il programma non la pulisce.
    Riflessi e bordi restano: si impasta solo cio' che somiglia ai vicini."""
    from scipy.ndimage import binary_opening, gaussian_filter
    f = np.asarray(im, np.float32)
    p = np.dstack([f[..., :3] * f[..., 3:] / 255, f[..., 3]])
    vetro = binary_opening((f[..., 3] > 3) & (f[..., 3] < 170), iterations=3).astype(np.float32)
    if not vetro.any():
        return im
    for raggio, soglia in ((2.5, 20), (4, 10)):
        peso = gaussian_filter(vetro, raggio) + 1e-4
        largo = np.dstack([gaussian_filter(p[..., k] * vetro, raggio) / peso for k in range(4)])
        quanto = vetro * np.exp(-(np.abs(largo - p).max(-1) / soglia) ** 4)
        p = p + (largo - p) * quanto[..., None]
    a = p[..., 3:]
    return Image.fromarray(np.dstack([np.clip(p[..., :3] * 255 / np.maximum(a, 1), 0, 255), a]).round().astype(np.uint8), 'RGBA')


def nitido(im, forza=70):
    from PIL import ImageFilter
    a = im.getchannel('A')
    n = im.convert('RGB').filter(ImageFilter.UnsharpMask(1.1, forza, 2))
    n.putalpha(a)
    return n


def solo_posto(perno, largo, alto, orlo=16):
    """Da qui in poi si scatta solo il posto di guida. Torna dov'e': sinistra, alto, destra, basso in punti della foto."""
    from bpy_extras.object_utils import world_to_camera_view
    s = bpy.context.scene
    bpy.context.view_layer.update()
    q = [world_to_camera_view(s, s.camera, o.matrix_world @ Vector(a)) for o in perno.children_recursive
         if o.name.split('.')[0] in ('vetro', 'vasca', 'busto', 'casco', 'schienale') for a in o.bound_box]
    x, y = [v.x * largo for v in q], [(1 - v.y) * alto for v in q]
    r = max(0, int(min(x)) - orlo), max(0, int(min(y)) - orlo), min(largo, int(max(x)) + orlo), min(alto, int(max(y)) + orlo)
    s.render.use_border, s.render.use_crop_to_border = True, False
    s.render.border_min_x, s.render.border_max_x, s.render.border_min_y, s.render.border_max_y = r[0] / largo, r[2] / largo, 1 - r[3] / alto, 1 - r[1] / alto
    return r


def innesta(prima, nuova, r):
    """Il posto di guida nuovo dentro la foto di prima, sfumato sul bordo del riquadro. Vale la misura di `prima`."""
    from PIL import ImageFilter
    m = Image.new('L', nuova.size, 0)
    m.paste(255, (r[0] + 8, r[1] + 8, r[2] - 8, r[3] - 8))
    m = np.asarray(m.filter(ImageFilter.GaussianBlur(3)).resize(prima.size, Image.LANCZOS), np.float32)[..., None] / 255
    a, b = (np.asarray(i.convert('RGBa').resize(prima.size, Image.LANCZOS), np.float32) for i in (prima, nuova))
    return Image.fromarray((a * (1 - m) + b * m + .5).astype(np.uint8), 'RGBa').convert('RGBA')


# ---------- bordi ----------
def sbordo(im):
    """Riempie di colore i pixel trasparenti vicini al bordo: niente aloni scuri con le mipmap."""
    from scipy.ndimage import distance_transform_edt
    x = np.asarray(im).copy()
    a = x[..., 3]
    if (a > 8).any() and (a <= 8).any():
        i = distance_transform_edt(a <= 8, return_distances=False, return_indices=True)
        x[..., :3] = np.where((a <= 8)[..., None], x[i[0], i[1], :3], x[..., :3])
    return Image.fromarray(x, 'RGBA')
