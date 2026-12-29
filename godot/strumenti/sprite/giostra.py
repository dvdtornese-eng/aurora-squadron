"""Giostra dell'hangar: python giostra.py modulo [modulo...]

36 viste a passi di 10 gradi, scattate a 960 x 640 e salvate a 640 x 427 (due fogli piu' grandi non stanno nella memoria grafica
di un telefono), in due fogli da 18 (4 colonne x 5 righe): assets/hangar/<id>_a.webp e <id>_b.webp.
Il fotogramma 0 e' il tre quarti col muso verso chi guarda, a destra; poi l'aereo gira in senso antiorario visto dall'alto.
"""
import importlib
import json
import os
import sys
import time
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [QUI]
import bpy
import numpy as np
from mathutils import Vector
from PIL import Image
import banco as B
import aereo as A
import produci as P

L = int(os.environ.get('LARGO', 960))
H, VISTE, EROE, ALTEZZA = L * 2 // 3, 36, 220, 20
LF, HF = 640, 427       # vista salvata
CAMP = int(os.environ.get('CAMP', 26))
SOLO_POSTO = os.environ.get('SOLO_POSTO', '')      # cartella dei fogli di prima: si rifa' solo il posto di guida e il resto resta com'e' (dieci volte piu' svelto)


def luci():
    for nome, d, forza, col, ang in (('chiave', (-.55, -.55, .62), 4.0, (1, .90, .74), 6), ('taglio', (.80, .60, .42), 3.0, (.58, .80, 1), 8), ('basso', (.35, -.85, .12), .7, (.8, .9, 1), 30)):
        l = bpy.data.lights.new(nome, 'SUN')
        l.energy, l.color, l.angle = forza, col, np.radians(ang)
        o = bpy.data.objects.new(nome, l)
        bpy.context.collection.objects.link(o)
        o.rotation_euler = Vector(d).to_track_quat('Z', 'Y').to_euler()


def camera(perno):
    """Camera ferma che contiene l'aereo in tutte le viste del giro."""
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in bpy.context.scene.objects:
        if o.type in ('MESH', 'CURVE'):
            e = o.evaluated_get(dg)
            M = np.array(e.matrix_world)
            me = e.to_mesh()
            v = np.empty(len(me.vertices) * 3, np.float32)
            me.vertices.foreach_get('co', v)
            v = v.reshape(-1, 3)[::7]
            pts.append(v @ M[:3, :3].T + M[:3, 3])
            e.to_mesh_clear()
    p = np.concatenate(pts)
    # si gira attorno al centro dell'ingombro, non al motore
    c = (p.min(0) + p.max(0)) / 2
    p = p - c
    for o in perno.children:
        o.location = o.location - Vector(c)
    r = np.abs(p).max() * 2
    el, dist = np.radians(ALTEZZA), r * 3.1
    oc = np.array([0, -np.cos(el), np.sin(el)]) * dist
    av, su = -oc / dist, np.array([0, np.sin(el), np.cos(el)])
    x0 = x1 = y0 = y1 = 0
    for k in range(VISTE):
        t = np.radians(EROE + k * 360 / VISTE)
        q = p @ np.array([[np.cos(t), np.sin(t), 0], [-np.sin(t), np.cos(t), 0], [0, 0, 1]]) - oc
        z = q @ av
        x, y = q[:, 0] / z, q @ su / z
        x0, x1, y0, y1 = min(x0, x.min()), max(x1, x.max()), min(y0, y.min()), max(y1, y.max())
    cd = bpy.data.cameras.new('hangar')
    cam = bpy.data.objects.new('hangar', cd)
    s = bpy.context.scene
    s.collection.objects.link(cam)
    s.camera = cam
    cd.clip_end = 5000
    largo = max(2 * max(-x0, x1), (y1 - y0) * L / H) * 1.03
    cd.lens = cd.sensor_width / largo
    cd.shift_y = (y0 + y1) / 2 / largo
    cam.location = oc
    cam.rotation_euler = Vector(oc).to_track_quat('Z', 'Y').to_euler()


def _di_prima(ident, k):
    f = Image.open(os.path.join(SOLO_POSTO, f"{ident}_{'ab'[k // 18]}.webp")).convert('RGBA')
    k %= 18
    return f.crop((k % 4 * LF, k // 4 * HF, (k % 4 + 1) * LF, (k // 4 + 1) * HF))


def giostra(nome, viste=range(VISTE)):
    t = time.time()
    B.OPACO = .06
    A.A_BORDO = False
    s = B.nuovo(CAMP)
    s.render.use_persistent_data = True      # fra una vista e l'altra gira solo l'aereo
    m = importlib.import_module('mezzi.' + nome)
    meta = m.costruisci()
    M = A.Materiali()
    for i, e in enumerate(meta['eliche']):
        A.elica_ferma(M, e['x'], e['y'], e['z'], e['r'], e.get('pale', 3), ang=.35 + i * .7, punta=e.get('punta', '#d8b13a'))
    perno = B.perno()
    bpy.context.view_layer.update()
    luci()
    camera(perno)
    s.render.resolution_x, s.render.resolution_y = L, H
    foto = []
    for k in viste:
        perno.rotation_euler = (0, 0, np.radians(EROE + k * 360 / VISTE))
        if SOLO_POSTO:
            r = B.solo_posto(perno, L, H)
        x = B._fotografa(L, H, 1)
        a = x[..., 3:]
        lin = np.clip(x[..., :3] / np.maximum(a, 1e-4), 0, None)
        c = np.where(lin <= .0031308, lin * 12.92, 1.055 * np.maximum(lin, 1e-8) ** (1 / 2.4) - .055)
        im = Image.fromarray((np.clip(np.concatenate([B.gradazione(np.clip(c, 0, 1)), a], -1), 0, 1) * 255 + .5).astype(np.uint8), 'RGBA')
        im = B.nitido(B.vetro_liscio(im), 45)
        foto.append(B.innesta(_di_prima(meta['id'], k), im, r) if SOLO_POSTO else im)
    print('scattato', nome, len(foto), round(time.time() - t, 1), 's', flush=True)
    return meta, foto


def salva(meta, foto):
    cart = os.path.join(P.RADICE, 'assets', 'hangar')
    nomi = []
    for f, tag in enumerate('ab'):
        im = Image.new('RGBA', (LF * 4, HF * 5))
        for i, x in enumerate(foto[f * 18:f * 18 + 18]):
            im.paste(x.convert('RGBa').resize((LF, HF), Image.LANCZOS).convert('RGBA'), (i % 4 * LF, i // 4 * HF))
        nomi.append(f"{meta['id']}_{tag}.webp")
        im.save(os.path.join(cart, nomi[-1]), quality=94, alpha_quality=100, method=5)
    p = os.path.join(cart, 'manifest.json')
    d = json.load(open(p)) if os.path.exists(p) else {}
    d[meta['id']] = dict(files=nomi, w=LF / 2, h=HF / 2, scale=2, frames=VISTE, per_file=18, cols=4, rows=5, yaw_step=360 // VISTE,
                         note='giostra dell\'hangar: 18 viste per foglio, riga per riga; il fotogramma 0 e\' il tre quarti, poi 10 gradi per fotogramma')
    json.dump(d, open(p, 'w'), ensure_ascii=False, indent=1)


if __name__ == '__main__':
    prova = os.environ.get('VISTE')
    for nome in sys.argv[1:]:
        if prova:
            meta, foto = giostra(nome, [int(v) for v in prova.split(',')])
            for v, f in zip(prova.split(','), foto):
                f.save(os.path.join(B.TMP, f'hangar_{nome}_{v}.png'))
        else:
            salva(*giostra(nome))
