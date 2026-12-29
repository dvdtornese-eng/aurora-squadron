"""Resa comune degli oggetti di scenario di Aurora Squadron 2D (Blender Cycles -> sprite PNG).

Misure: scena in metri, 2 unita' di gioco per metro, 4 pixel per unita' = 8 pixel per metro.
Vista ortografica dall'alto (x a destra, y in su = nord in alto). Sole in alto a sinistra: verso il sole (-0.48, +0.58, 0.66).
Ogni oggetto produce  NOME.png (colore, alfa) e NOME_ombra.png (L, meta' risoluzione, solo ombra portata) piu' una riga di dati.
"""
import bpy, math, json, os, sys
import numpy as np
from mathutils import Vector
from PIL import Image

PX_M = 8          # pixel per metro
UNITA_M = 2       # unita' di gioco per metro
SOLE = Vector((-0.48, 0.58, 0.66)).normalized()

def scena_vuota():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'
    s.cycles.use_denoising = True; s.cycles.max_bounces = 6; s.cycles.transparent_max_bounces = 24
    s.render.film_transparent = True
    s.view_settings.view_transform = 'Standard'; s.view_settings.look = 'None'
    s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'
    s.render.threads_mode = 'FIXED'; s.render.threads = int(os.environ.get('FILI', '2'))
    w = bpy.data.worlds.new('cielo'); s.world = w; w.use_nodes = True
    b = w.node_tree.nodes['Background']; b.inputs[0].default_value = (0.42, 0.58, 0.85, 1); b.inputs[1].default_value = 0.85
    l = bpy.data.lights.new('sole', 'SUN'); l.energy = 3.6; l.angle = math.radians(1.2); l.color = (1.0, 0.94, 0.83)
    o = bpy.data.objects.new('sole', l); o.rotation_euler = SOLE.to_track_quat('Z', 'Y').to_euler(); s.collection.objects.link(o)
    c = bpy.data.cameras.new('cam'); c.type = 'ORTHO'; c.clip_end = 500
    co = bpy.data.objects.new('cam', c); co.location = (0, 0, 200); s.collection.objects.link(co); s.camera = co
    return s

def aggiungi_da_file(percorso, filtro=None):
    """Importa gli oggetti di un file .blend; ritorna la lista degli oggetti collegati alla scena."""
    with bpy.data.libraries.load(percorso, link=False) as (da, a):
        a.objects = [n for n in da.objects if filtro is None or filtro(n)]
    out = []
    for o in a.objects:
        if o is None or o.type not in ('MESH', 'CURVE', 'EMPTY'): continue
        bpy.context.scene.collection.objects.link(o); out.append(o)
    bpy.context.view_layer.update()
    return out

def limiti(objs):
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get()
    lo = Vector((1e9,)*3); hi = Vector((-1e9,)*3)
    for o in objs:
        if o.type == 'EMPTY': continue
        e = o.evaluated_get(dg)
        for c in e.bound_box:
            p = e.matrix_world @ Vector(c)
            for i in range(3): lo[i] = min(lo[i], p[i]); hi[i] = max(hi[i], p[i])
    return lo, hi

def _render(percorso, cx, cy, wm, hm, px_m, campioni):
    s = bpy.context.scene; cam = s.camera
    s.render.resolution_x = max(2, round(wm * px_m)); s.render.resolution_y = max(2, round(hm * px_m)); s.render.resolution_percentage = 100
    cam.data.ortho_scale = max(wm, hm); cam.location = (cx, cy, 200)
    s.cycles.samples = campioni; s.render.filepath = percorso
    bpy.ops.render.render(write_still=True)

def rendi(objs, nome, cartella, campioni=48, margine=0.4, altezza=None, centro=None):
    """Rende il gruppo objs in colore e in sola ombra. L'ancora dello sprite e' l'origine (0,0) del mondo, o centro=(x,y)."""
    os.makedirs(cartella, exist_ok=True); s = bpy.context.scene
    lo, hi = limiti(objs); ax, ay = centro or (0.0, 0.0); alt = altezza if altezza is not None else hi.z
    r = max(abs(lo.x-ax), abs(hi.x-ax), 0.2) + margine; q = max(abs(lo.y-ay), abs(hi.y-ay), 0.2) + margine
    wm, hm = 2*math.ceil(r*4)/4, 2*math.ceil(q*4)/4        # sprite centrato sull'ancora
    p = f'{cartella}/{nome}.png'; _render(p, ax, ay, wm, hm, PX_M, campioni)
    # ombra: oggetti invisibili alla camera, piano che raccoglie solo ombra
    sh = alt / SOLE.z; ox, oy = -SOLE.x*sh, -SOLE.y*sh      # spostamento massimo dell'ombra (in metri, y verso l'alto)
    we, he = wm/2 + abs(ox) + 0.5, hm/2 + abs(oy) + 0.5
    bpy.ops.mesh.primitive_plane_add(size=1000, location=(0, 0, 0)); piano = bpy.context.object; piano.is_shadow_catcher = True
    vis = [(o, o.visible_camera) for o in objs]
    for o in objs: o.visible_camera = False
    mondo = s.world.node_tree.nodes['Background'].inputs[1]; v = mondo.default_value; mondo.default_value = 0.0001
    po = f'{cartella}/{nome}_ombra.png'; _render(po, ax, ay, 2*we, 2*he, PX_M/2, max(16, campioni//2))
    mondo.default_value = v
    for o, k in vis: o.visible_camera = k
    bpy.data.objects.remove(piano, do_unlink=True)
    a = np.asarray(Image.open(po).convert('RGBA'))[..., 3]; Image.fromarray(a).save(po)
    d = dict(nome=nome, w=round(wm*UNITA_M, 2), h=round(hm*UNITA_M, 2), ow=round(2*we*UNITA_M, 2), oh=round(2*he*UNITA_M, 2), alt=round(alt*UNITA_M, 1))
    json.dump(d, open(f'{cartella}/{nome}.json', 'w')); print('FATTO', json.dumps(d), flush=True)
    return d
