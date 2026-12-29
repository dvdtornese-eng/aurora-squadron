"""Vetrina: ritratto a tre quarti di un mezzo (hangar, briefing, schede nemici). Resta un'immagine 2D con alfa.

python vetrina.py nome [azimut elevazione] [larghezza]   -> assets/vetrina/<id>.webp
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
import aereo as A


def inquadra(az, el, larg_px, prop, margine=1.06, focale=70):
    """Camera prospettica che gira attorno al mezzo e lo inquadra per intero."""
    s = bpy.context.scene
    pts = []
    dg = bpy.context.evaluated_depsgraph_get()
    for o in s.objects:
        if o.type in ('MESH', 'CURVE') and not o.name.startswith('_'):
            e = o.evaluated_get(dg)
            pts += [e.matrix_world @ Vector(c) for c in e.bound_box]
    P = np.array([tuple(p) for p in pts])
    c = (P.min(0) + P.max(0)) / 2
    R = np.linalg.norm(P.max(0) - P.min(0)) / 2
    a, h = np.radians(az), np.radians(el)
    d = np.array([np.sin(a) * np.cos(h), np.cos(a) * np.cos(h), np.sin(h)])
    cd = bpy.data.cameras.new('vetrina')
    cam = bpy.data.objects.new('vetrina', cd)
    s.collection.objects.link(cam)
    s.camera = cam
    cd.lens, cd.clip_end = focale, 5000
    s.render.resolution_x, s.render.resolution_y = larg_px, int(larg_px * prop)
    dist = R * 5.2
    cam.location = Vector(c + d * dist)
    cam.rotation_euler = Vector(d).to_track_quat('Z', 'Y').to_euler()
    bpy.context.view_layer.update()
    # centra e stringe sull'ingombro vero
    for _ in range(3):
        inv = cam.matrix_world.inverted()
        q = np.array([tuple(inv @ Vector(p)) for p in P])
        x, y = q[:, 0] / -q[:, 2], q[:, 1] / -q[:, 2]
        cx, cy = (x.min() + x.max()) / 2, (y.min() + y.max()) / 2
        sx, sy = (x.max() - x.min()), (y.max() - y.min())
        cam.location += cam.matrix_world.to_3x3() @ Vector((cx * dist, cy * dist, 0))
        bpy.context.view_layer.update()
        cd.lens = cd.sensor_width / (max(sx, sy / prop) * margine)
    return cam


def principale():
    nome = sys.argv[1]
    az, el = (float(sys.argv[2]), float(sys.argv[3])) if len(sys.argv) > 3 else (38, 24)
    larg = int(sys.argv[4]) if len(sys.argv) > 4 else 1400
    t = time.time()
    s = B.nuovo(int(os.environ.get('CAMP', 64)))
    m = importlib.import_module('mezzi.' + nome)
    meta = m.costruisci()
    M = A.Materiali()
    for i, e in enumerate(meta.get('eliche', [])):
        k = meta['apertura_m'] / meta['apertura_u'] if e.get('unita') else 1
        A.elica_ferma(M, e['x'] * k, e['y'] * k, e['z'] * k, e['r'] * k, e.get('pale', 3), ang=.35 + i * .7, punta=e.get('punta', '#d8b13a'))
    B.luce(1, 3.6, 2.4)
    for l in bpy.data.objects:         # luce da studio: chiave alta davanti a sinistra, taglio freddo da dietro
        if l.type == 'LIGHT':
            d = Vector((-.35, .55, .75)) if l.name.startswith('sole') else Vector((.8, -.5, .35))
            l.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    inquadra(az, el, larg, .6)
    x = B._fotografa(larg, int(larg * .6), 1)
    a = x[..., 3:]
    lin = np.clip(x[..., :3] / np.maximum(a, 1e-4), 0, None)
    c = np.where(lin <= .0031308, lin * 12.92, 1.055 * np.maximum(lin, 1e-8) ** (1 / 2.4) - .055)
    im = Image.fromarray((np.clip(np.concatenate([B.gradazione(np.clip(c, 0, 1)), a], -1), 0, 1) * 255 + .5).astype(np.uint8), 'RGBA')
    im = B.nitido(im, 45)
    out = os.environ.get('OUT') or os.path.join(QUI, '..', '..', 'assets', 'vetrina', meta['id'] + '.webp')
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    im.save(out, quality=90, method=4) if out.endswith('.webp') else im.save(out)
    print('FATTO', out, im.size, round(time.time() - t, 1), 's')


if __name__ == '__main__':
    principale()
