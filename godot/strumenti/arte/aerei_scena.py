"""Scena Blender: materiali dalle texture dipinte, luci del contratto, scatti dall'alto e per l'hangar, rifinitura 2D."""
import math
import os
import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image
from scipy.ndimage import gaussian_filter
from aerei_base import grid_mesh, hexc

THREADS = int(os.environ.get('AEREI_THREADS', '2'))


def lin(c):
    c = np.asarray(c, float)
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def img(name, arr, color):
    h, w = arr.shape[:2]
    im = bpy.data.images.new(name, w, h, alpha=True)
    im.colorspace_settings.name = 'sRGB' if color else 'Non-Color'
    im.alpha_mode = 'CHANNEL_PACKED'
    a = np.ones((h, w, 4), np.float32)
    a[..., :arr.shape[2]] = arr
    im.pixels.foreach_set(np.clip(a, 0, 1).ravel())
    im.update()
    return im


class Nodes:
    def __init__(self, mat):
        mat.use_nodes = True
        self.t = mat.node_tree
        self.t.nodes.clear()

    def n(self, kind, inp=None, **kw):
        x = self.t.nodes.new('ShaderNode' + kind)
        for k, v in kw.items():
            setattr(x, k, v)
        for k, v in (inp or {}).items():
            if isinstance(v, bpy.types.NodeSocket):
                self.t.links.new(v, x.inputs[k])
            else:
                x.inputs[k].default_value = v
        return x


def mat_flat(c, rough, metal):
    m = bpy.data.materials.new('tinta')
    N = Nodes(m)
    b = N.n('BsdfPrincipled', {'Base Color': (*lin(hexc(c)), 1), 'Roughness': rough, 'Metallic': metal})
    N.n('OutputMaterial', {'Surface': b.outputs[0]})
    return m


def mat_tex(T, name, glass=None, coat=.12):
    m = bpy.data.materials.new(name)
    N = Nodes(m)
    ic = img(name + '_c', np.dstack([T.col, T.alpha]), True)
    im = img(name + '_m', np.dstack([np.clip(T.rough, .12, 1), T.metal, np.clip(.5 + T.h * 20, 0, 1)]), False)
    tc = N.n('TexImage', image=ic, extension='EXTEND')
    tm = N.n('TexImage', image=im, extension='EXTEND')
    sp = N.n('SeparateColor', {'Color': tm.outputs[0]})
    bp = N.n('Bump', {'Height': sp.outputs[2], 'Strength': .5, 'Distance': .04})
    b = N.n('BsdfPrincipled', {'Base Color': tc.outputs[0], 'Roughness': sp.outputs[0], 'Metallic': sp.outputs[1], 'Normal': bp.outputs[0],
                               'Coat Weight': coat, 'Coat Roughness': .25})
    out = b.outputs[0]
    if glass:
        tr = N.n('BsdfTransparent', {'Color': (*glass, 1)})
        gl = N.n('BsdfGlossy', {'Color': (1, 1, 1, 1), 'Roughness': .10})
        df = N.n('BsdfDiffuse', {'Color': (.03, .11, .17, 1)})
        lw = N.n('LayerWeight', {'Blend': .32})
        mp = N.n('MapRange', {'Value': lw.outputs[1], 'From Min': 0., 'From Max': 1., 'To Min': .10, 'To Max': .8})
        a = N.n('MixShader', {'Fac': .35})
        N.t.links.new(tr.outputs[0], a.inputs[1])
        N.t.links.new(df.outputs[0], a.inputs[2])
        g = N.n('MixShader', {'Fac': mp.outputs[0]})
        N.t.links.new(a.outputs[0], g.inputs[1])
        N.t.links.new(gl.outputs[0], g.inputs[2])
        f = N.n('MixShader', {'Fac': tc.outputs[1]})
        N.t.links.new(g.outputs[0], f.inputs[1])
        N.t.links.new(out, f.inputs[2])
        out = f.outputs[0]
    N.n('OutputMaterial', {'Surface': out})
    return m


def new_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.device = 'CPU'
    s.cycles.use_denoising = True
    s.cycles.denoiser = 'OPENIMAGEDENOISE'
    s.cycles.use_adaptive_sampling = True
    s.cycles.adaptive_threshold = .03
    s.cycles.max_bounces = 5
    s.cycles.transparent_max_bounces = 8
    s.cycles.sample_clamp_indirect = 3
    s.cycles.caustics_reflective = s.cycles.caustics_refractive = False
    s.render.threads_mode = 'FIXED'
    s.render.threads = THREADS
    s.render.film_transparent = True
    s.render.use_persistent_data = True
    s.render.image_settings.file_format = 'PNG'
    s.render.image_settings.color_mode = 'RGBA'
    s.render.image_settings.color_depth = '8'
    s.view_settings.view_transform = 'Standard'
    s.view_settings.look = 'None'
    s.cycles.pixel_filter_type = 'BLACKMAN_HARRIS'
    s.cycles.filter_width = 1.2
    return s


def build(pl, blades=False):
    """crea gli oggetti e li lega a un perno: l'asse di rollio passa per z=pl.info['zr']"""
    root = bpy.data.objects.new('perno', None)
    bpy.context.scene.collection.objects.link(root)
    cache = {}
    sc, zr = pl.info['sc'], pl.info.get('zr', 0.)
    for g in pl.parts:
        if getattr(g, 'blade', False) and not blades:
            continue
        me = grid_mesh(g)
        if g.paint:
            T = g.maps(*g.tex)
            T.LW, T.fine, T.wear, T.pl = pl.LW, pl.hangar, pl.wear, pl
            g.paint(T)
            m = mat_tex(T, g.name, getattr(g, 'glass', None))
        else:
            k = tuple(g.mat)
            m = cache.get(k) or cache.setdefault(k, mat_flat(*g.mat))
        me.materials.append(m)
        o = bpy.data.objects.new(g.name, me)
        bpy.context.scene.collection.objects.link(o)
        o.parent = root
        o.location = (0, sc, -zr)
        if getattr(g, 'glass', None):
            o.visible_shadow = False
    return root


def add_sun(direction, energy, color, size=3.):
    L = bpy.data.lights.new('sole', 'SUN')
    L.energy, L.color, L.angle = energy, color, math.radians(size)
    o = bpy.data.objects.new('sole', L)
    bpy.context.scene.collection.objects.link(o)
    o.rotation_euler = Vector(direction).to_track_quat('Z', 'Y').to_euler()
    return o


def world(top, hor, low, strength, spots=()):
    """cielo a sfumatura; spots: (direzione, nitidezza, colore, forza) = chiarori visti solo nei riflessi e nella luce morbida"""
    w = bpy.data.worlds.new('cielo')
    bpy.context.scene.world = w
    N = Nodes(w)
    tc = N.n('TexCoord')
    sp = N.n('SeparateXYZ', {'Vector': tc.outputs['Generated']})
    mr = N.n('MapRange', {'Value': sp.outputs[2], 'From Min': -1., 'From Max': 1.})
    cr = N.n('ValToRGB', {'Fac': mr.outputs[0]})
    e = cr.color_ramp.elements
    e[0].position, e[0].color = 0., (*low, 1)
    e[1].position, e[1].color = 1., (*top, 1)
    x = e.new(.47); x.color = (*low, 1)
    x = e.new(.54); x.color = (*hor, 1)
    col = cr.outputs[0]
    for d, k, c, f in spots:
        vm = N.n('VectorMath', {0: tc.outputs['Generated'], 1: Vector(d).normalized()}, operation='DOT_PRODUCT')
        mx = N.n('Math', {0: vm.outputs['Value'], 1: 0.}, operation='MAXIMUM')
        pw = N.n('Math', {0: mx.outputs[0], 1: k}, operation='POWER')
        ml = N.n('Math', {0: pw.outputs[0], 1: f}, operation='MULTIPLY')
        ad = N.n('MixRGB', {'Fac': ml.outputs[0], 'Color1': col, 'Color2': (*c, 1)}, blend_type='ADD')
        ad.use_clamp = False
        col = ad.outputs[0]
    b = N.n('Background', {'Color': col, 'Strength': strength})
    N.n('OutputWorld', {'Surface': b.outputs[0]})


SUN = Vector((-.4545, .4545, .766))


def light_top():
    add_sun(SUN, 5.4, (1., .92, .78), 3)
    add_sun((.75, -.55, .30), .5, (.55, .78, 1.), 20)          # controluce freddo dal basso a destra
    world((.30, .42, .60), (.62, .74, .86), (.04, .11, .16), .52, [((-.62, .40, .68), 26, (1., .95, .85), 11.)])


def camera_top(w, h, mpu):
    c = bpy.data.cameras.new('cam')
    c.type = 'ORTHO'
    c.ortho_scale = max(w, h) * mpu
    o = bpy.data.objects.new('cam', c)
    bpy.context.scene.collection.objects.link(o)
    o.location = (0, 0, 60)
    c.clip_end = 200
    bpy.context.scene.camera = o


def shoot(W, H, samples, path='/tmp/air/_r.png'):
    s = bpy.context.scene
    path = path.replace('.png', f'_{os.getpid()}.png')
    s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage = W, H, 100
    s.cycles.samples = samples
    s.render.filepath = path
    bpy.ops.render.render(write_still=True)
    im = Image.open(path).convert('RGBA')
    im.load()
    return im


def finish(im, size, rim=.36, sat=1.08, con=1.08, sharp=.55, light=(-.7071, -.7071)):
    """riduce in alfa premoltiplicato, affila, aggiunge il filo di luce dal lato del sole e scurisce l'altro"""
    a = np.asarray(im, np.float32) / 255
    al = a[..., 3:]
    p = np.dstack([a[..., :3] * al, al])
    k = im.width / size[0]
    ch = [np.asarray(Image.fromarray(p[..., i]).resize(size, Image.BOX if k >= 2 and k == int(k) else Image.LANCZOS), np.float32) for i in range(4)]
    al = np.clip(ch[3], 0, 1)
    c = np.stack(ch[:3], 2) / np.maximum(al, 1e-3)[..., None]
    # colore dei pixel di bordo preso dall'interno: niente aloni
    wt = al ** 2
    bl = np.stack([gaussian_filter(c[..., i] * wt, 1.) for i in range(3)], 2) / np.maximum(gaussian_filter(wt, 1.), 1e-4)[..., None]
    c = np.where((al < .55)[..., None], bl, c)
    # nitidezza
    b = np.stack([gaussian_filter(c[..., i] * al, .9) for i in range(3)], 2) / np.maximum(gaussian_filter(al, .9), .05)[..., None]
    c = c + (c - b) * sharp
    # filo di luce
    s = gaussian_filter(al, 1.0)
    gy, gx = np.gradient(s)
    d = (gx * -light[0] + gy * -light[1]) * 1.9        # positivo sul bordo verso il sole
    edge = np.clip(d, -1, 1)
    c = c + (np.array([1., .96, .86]) - c) * (np.clip(edge, 0, 1) * rim)[..., None]
    c = c * (1 - np.clip(-edge, 0, 1) * rim * .9)[..., None]
    # contrasto e saturazione
    c = np.clip(c, 0, 1)
    L = (c * [.3, .59, .11]).sum(2, keepdims=True)
    c = L + (c - L) * sat
    c = .5 + (c - .5) * con
    # alfa un poco più netta
    al = np.clip((al - .04) / .92, 0, 1)
    out = np.dstack([np.clip(c, 0, 1), al])
    out[al <= 0] = 0
    return Image.fromarray((out * 255 + .5).astype(np.uint8), 'RGBA')
