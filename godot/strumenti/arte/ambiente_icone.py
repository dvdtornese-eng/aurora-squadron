"""Distintivi dei premi (metallo smaltato), moneta, glifi dell'interfaccia e icona dell'app.
uso: python ambiente_icone.py [distintivi moneta glifi app]"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
import bpy
import effetti_volumi as V, effetti_comune as C
from ambiente_blender import *
VOCI = {}

def ambiente_riflessi(base=1.0):
    """cielo a sfumatura con un chiarore largo: serve al metallo per avere qualcosa da riflettere"""
    w = bpy.context.scene.world; nt = w.node_tree; bg = [n for n in nt.nodes if n.type == "BACKGROUND"][0]; tc = nt.nodes.new("ShaderNodeTexCoord"); sp = nt.nodes.new("ShaderNodeVectorMath"); sp.operation = "DOT_PRODUCT"; sp.inputs[1].default_value = (-.42, .50, .755); nt.links.new(tc.outputs["Generated"], sp.inputs[0])
    mr = nt.nodes.new("ShaderNodeMapRange"); mr.inputs["From Min"].default_value = -1; nt.links.new(sp.outputs["Value"], mr.inputs["Value"]); cr = nt.nodes.new("ShaderNodeValToRGB"); nt.links.new(mr.outputs[0], cr.inputs[0]); e = cr.color_ramp.elements
    e[0].position = 0; e[0].color = (.03 * base, .05 * base, .06 * base, 1); e[1].position = 1; e[1].color = (3.4, 3.1, 2.7, 1)
    for p, c in ((.45, (.07 * base, .10 * base, .12 * base, 1)), (.62, (.32, .42, .55, 1)), (.80, (.62, .70, .80, 1)), (.93, (1.3, 1.25, 1.15, 1))): x = e.new(p); x.color = c
    nt.links.new(cr.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = .85

def tornito(prof, mat, col, n=160, nome="t"):
    a = np.linspace(0, 2 * np.pi, n + 1); p = np.array(prof, np.float32); A, I = np.meshgrid(a, np.arange(len(p)), indexing="ij"); G = np.stack([np.cos(A) * p[I, 0], np.sin(A) * p[I, 0], p[I, 1]], -1); M = Mucchio(); M.griglia(G, col); return M.oggetto(nome, mat, True)

def sagoma(poligoni, mat, z=0., estr=.09, smusso=.035, nome="g"):
    """poligoni pieni (e fori) -> rilievo smussato"""
    cu = bpy.data.curves.new(nome, "CURVE"); cu.dimensions = "2D"; cu.fill_mode = "BOTH"; cu.extrude = estr; cu.bevel_depth = smusso; cu.bevel_resolution = 3
    for P in poligoni:
        s = cu.splines.new("POLY"); s.points.add(len(P) - 1); s.use_cyclic_u = True
        for q, (x, y) in zip(s.points, P): q.co = (x, y, 0, 1)
    cu.materials.append(mat); o = bpy.data.objects.new(nome, cu); bpy.context.scene.collection.objects.link(o); o.location.z = z; return o

def giraP(P, a, s=1, dx=0, dy=0): c, n = math.cos(a), math.sin(a); return [((x * c - y * n) * s + dx, (x * n + y * c) * s + dy) for x, y in P]
def arco(cx, cy, r, a0, a1, n=24): return [(cx + r * math.cos(t), cy + r * math.sin(t)) for t in np.linspace(a0, a1, n)]
def stella(r, k=.40, n=5, rot=math.pi / 2): return [((r if i % 2 == 0 else r * k) * math.cos(rot + i * math.pi / n), (r if i % 2 == 0 else r * k) * math.sin(rot + i * math.pi / n)) for i in range(2 * n)]

def liscia(P, giri=2, piega=52):
    """arrotonda i vertici poco angolati (taglio degli angoli), lascia vive le punte"""
    P = [np.array(p, float) for p in P]
    for _ in range(giri):
        n = len(P); Q = []
        for i in range(n):
            a, b, c = P[i - 1], P[i], P[(i + 1) % n]; u, v = b - a, c - b; an = math.degrees(abs(math.atan2(u[0] * v[1] - u[1] * v[0], u @ v)))
            Q += [b] if an > piega or an < 1 else [b - u * .25, b + v * .25]
        P = Q
    return [tuple(q) for q in P]

def forme():
    ch = lambda y, w=.52, h=.30, t=.17: [(-w, y - h), (0, y + h * .35), (w, y - h), (w, y - h + t * 1.18), (0, y + h * .35 + t * 1.18), (-w, y - h + t * 1.18)]
    scudo = [(-.46, .44), (-.20, .47), (0, .58), (.20, .47), (.46, .44)] + [(x, y) for x, y in ((.47, .10), (.42, -.14), (.31, -.34), (.16, -.50), (0, -.61), (-.16, -.50), (-.31, -.34), (-.42, -.14), (-.47, .10))]
    croce = [(-.18, .54), (.18, .54), (.18, .18), (.54, .18), (.54, -.18), (.18, -.18), (.18, -.54), (-.18, -.54), (-.18, -.18), (-.54, -.18), (-.54, .18), (-.18, .18)]
    corpo = [(-.02, .66), (.02, .66)] + [(.12, .58), (.215, .44), (.25, .27), (.245, .10), (.20, -.10), (.13, -.28), (.10, -.36)] + [(-.10, -.36), (-.13, -.28), (-.20, -.10), (-.245, .10), (-.25, .27), (-.215, .44), (-.12, .58)]
    pinne = [(-.09, -.26), (-.30, -.44), (-.30, -.66), (-.10, -.56), (-.055, -.66), (.055, -.66), (.10, -.56), (.30, -.66), (.30, -.44), (.09, -.26)]
    razzo = [(0, .70), (.075, .58), (.125, .42), (.135, .25), (.135, -.12), (.34, -.34), (.34, -.50), (.135, -.40), (.10, -.46), (-.10, -.46), (-.135, -.40), (-.34, -.50), (-.34, -.34), (-.135, -.12), (-.135, .25), (-.125, .42), (-.075, .58)]
    fiamma = [(-.085, -.52), (.085, -.52), (.115, -.62), (.05, -.70), (0, -.86), (-.05, -.70), (-.115, -.62)]
    a = -.62
    return dict(
        power=("e89a16", "5a3306", [([ch(.36), ch(-.01), ch(-.38)], "fff3d6")]),
        shield=("5fbfe8", "0f3d58", [([scudo], "eef8ff"), ([giraP(stella(.27), 0, 1, 0, .02)], "2a87b8")]),
        med=("3fae52", "0d3f22", [([croce], "f6fff2")]),
        bomb=("d8392a", "4d0e0b", [([giraP(pinne, a, 1.06)], "e9dcc4"), ([giraP(corpo, a, 1.06)], "fff4e2"), ([giraP([(-.262, .36), (.262, .36), (.262, .245), (-.262, .245)], a, 1.06)], "f0b020")]),
        missile=("2f74d6", "0c2350", [([giraP(razzo, a, 1.02, -.02, .05)], "f2f6ff"), ([giraP(fiamma, a, 1.02, -.02, .05)], "ffb02a"), ([giraP([(-.150, .28), (.150, .28), (.150, .16), (-.150, .16)], a, 1.02, -.02, .05)], "e0482e")]))

def distintivi():
    s = scena(sole=3.0, cielo=.8, angolo=8, campioni=64); ambiente_riflessi(); prov = []
    for nome, (anello, fondo, gl) in forme().items():
        togli_tutto(); [bpy.data.objects.remove(o, do_unlink=True) for o in list(bpy.data.objects) if o.type == "CURVE"]; [bpy.data.materials.remove(m) for m in list(bpy.data.materials)]
        acc = materiale("acciaio", .30, 0, .95, .5, bump=(9, .10, .02)); sm = materiale("smalto" + nome, .26, 0, 0, .6, bump=(5, .05, .02)); cam = materiale("campo" + nome, .42, 0, .15, .5, bump=(14, .14, .02))
        tornito([(.985, -.10), (1.0, .02), (.985, .10), (.955, .135), (.915, .14), (.885, .115), (.875, .07)], acc, lin("b9bfc2"))                # cerchio d'acciaio
        tornito([(.875, .07), (.865, .10), (.84, .115), (.76, .115), (.735, .10), (.725, .05)], sm, lin(anello))                                      # anello smaltato
        tornito([(.728, .05), (.725, .105), (.710, .118), (.690, .105), (.680, .02)], acc, lin("d5d3c8"))                                             # filetto
        # campo bombato, piu' chiaro al centro
        r = np.linspace(.682, .0005, 30); c0, c1 = lin(fondo), lin(anello); a = np.linspace(0, 2 * np.pi, 121); A, R = np.meshgrid(a, r, indexing="ij"); G = np.stack([np.cos(A) * R, np.sin(A) * R, .02 + .06 * (1 - (R / .69) ** 2)], -1); k = np.clip(1 - R[:-1, :-1] / .70, 0, 1)[..., None] * .42; M = Mucchio(); M.griglia(G, c0 * 1.25 * (1 - k) + c1 * k * .8); M.oggetto("campo", cam, True)
        for j in range(8): t = math.pi / 8 + j * math.pi / 4; x, y = .80 * math.cos(t), .80 * math.sin(t); q = np.linspace(0, np.pi / 2, 7); m = tornito([(.040 * math.cos(z), .028 * math.sin(z)) for z in q], acc, lin("e6e2d4"), 20, f"r{j}"); m.location = (x, y, .113)
        for j, (P, col) in enumerate(gl): sagoma([giraP(liscia(p), 0, dict(power=.80, shield=.93, med=.86, bomb=.80, missile=.88)[nome]) for p in P], materiale(f"gl{nome}{j}", .34, 0, .05, .5, colore=tuple(float(v) * .80 for v in lin(col))), z=.13 + .055 * j, estr=.055, smusso=.022, nome=f"g{j}")
        im = scatta(2.06, scala=128 / 2.06, ss=4); im = ritocca(im, 1.06, 1.08)
        # usura leggera: graffi chiari e bordo scuro
        n = 128; y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n; g = V.rumore(x * 3, y * 26, 0 * x, 1.6, 3, 0, 5) * 1.6; im[..., :3] = np.clip(im[..., :3] * (1 + .05 * g[..., None]), 0, 1)
        C.salva(im, f"{C.ICONE}/{nome}.webp"); prov.append(im); VOCI[nome] = dict(file=f"{nome}.webp", w=32, h=32, px=128, color="#" + anello)
    C.provino(prov, "distintivi.png", cella=256, cols=5, fondi=("mare", "sabbia"), scala=1.9); C.provino([C.riduci(p, 72) for p in prov], "distintivi_tel.png", cella=90, cols=5)

def moneta():
    scena(sole=3.0, cielo=.8, angolo=8, campioni=64); ambiente_riflessi(6.5); [bpy.data.materials.remove(m) for m in list(bpy.data.materials)]; oro = materiale("oro", .24, 0, 1.0, .5, colore=tuple(float(v) for v in lin("f2b530")), bump=(7, .08, .02)); osc = materiale("oro2", .38, 0, 1.0, .5, colore=tuple(float(v) for v in lin("cf8416")))
    p = bpy.data.objects.new("perno", None); bpy.context.scene.collection.objects.link(p); T = .085
    o = [tornito([(.86, T * .55), (.88, T * 1.2), (.92, T * 1.35), (.965, T * 1.2), (1.0, T * .6), (1.0, -T * .6), (.965, -T * 1.2), (.92, -T * 1.35), (.88, -T * 1.2), (.86, -T * .55)], oro, (1, 1, 1))]
    for s in (1, -1):
        d = tornito([(.862, T * .55), (.0005, T * .55)], osc, (1, 1, 1), nome=f"d{s}"); st = sagoma([stella(.66, .44)], oro, z=T * .75, estr=.03, smusso=.05, nome=f"s{s}")
        for q in (d, st):
            if s < 0: q.rotation_euler = (0, math.pi, 0); q.location.z = -q.location.z
        o += [d, st]
    for q in o: q.parent = p
    fr = []
    for k in range(8): p.rotation_euler = (math.radians(-8), k * math.pi / 8, 0); im = ritocca(scatta(2.1, scala=64 / 2.1, ss=6), 1.08, 1.06); fr.append(im)
    C.salva(C.foglio(fr, 8), f"{C.ICONE}/coin.webp"); VOCI["coin"] = dict(file="coin.webp", w=12, h=12, frame_px=64, cols=8, rows=1, frames=8, fps=14, loop=True, note="mezzo giro: le due facce sono uguali, il ciclo si chiude"); C.provino(fr, "moneta.png", cella=128, cols=8, scala=2, fondi=("mare", "sabbia"))

def glifi():
    n, S = 96, 10; N = n * S
    def tela(): I = Image.new("L", (N, N)); return I, ImageDraw.Draw(I)
    u = lambda *v: [q * S for q in v]
    def tondo(P, r): # poligono con angoli arrotondati (somma di Minkowski con un cerchio)
        I, d = tela(); P = [(x * S, y * S) for x, y in P]; d.polygon(P, fill=255); d.line(P + [P[0], P[1]], fill=255, width=int(2 * r * S), joint="curve"); [d.ellipse([x - r * S, y - r * S, x + r * S, y + r * S], fill=255) for x, y in P]; return I
    def linea(P, w):
        I, d = tela(); P = [(x * S, y * S) for x, y in P]; d.line(P, fill=255, width=int(w * S), joint="curve"); [d.ellipse([x - w * S / 2, y - w * S / 2, x + w * S / 2, y + w * S / 2], fill=255) for x, y in (P[0], P[-1])]; return I
    A = lambda *I: np.maximum.reduce([np.asarray(i, np.float32) / 255 for i in I]); no = lambda a, b: np.clip(a - np.asarray(b, np.float32) / 255, 0, 1)
    def cerchio(cx, cy, r): I, d = tela(); d.ellipse(u(cx - r, cy - r, cx + r, cy + r), fill=255); return I
    def arcol(cx, cy, r, a0, a1, w): return linea([(cx + r * math.cos(math.radians(t)), cy + r * math.sin(math.radians(t))) for t in np.linspace(a0, a1, 60)], w)
    cassa = tondo([(17, 39), (28, 39), (45, 24), (45, 72), (28, 57), (17, 57)], 4); G = {}
    G["pause"] = A(tondo([(30, 24), (37, 24), (37, 72), (30, 72)], 5), tondo([(59, 24), (66, 24), (66, 72), (59, 72)], 5)); G["play"] = A(tondo([(34, 24), (34, 72), (74, 48)], 6))
    denti = [tondo([(48 + x * math.cos(t) - y * math.sin(t), 48 + x * math.sin(t) + y * math.cos(t)) for x, y in ((20, -6.5), (33, -4.2), (33, 4.2), (20, 6.5))], 2.2) for t in np.arange(8) * math.pi / 4]; G["settings"] = no(A(cerchio(48, 48, 25.5), *denti), cerchio(48, 48, 10.5))
    G["sound_on"] = A(cassa, arcol(47, 48, 16, -42, 42, 7), arcol(47, 48, 30, -46, 46, 7)); G["sound_off"] = A(cassa, linea([(60, 38), (80, 58)], 7.5), linea([(80, 38), (60, 58)], 7.5))
    G["arrow_left"] = A(linea([(57, 22), (32, 48), (57, 74)], 11)); G["arrow_right"] = G["arrow_left"][:, ::-1]
    corpo = tondo([(27, 47), (69, 47), (69, 74), (27, 74)], 6); buco = A(cerchio(48, 57, 5.2), tondo([(46.6, 58), (49.4, 58), (50, 67), (46, 67)], 1.2)); G["lock"] = np.clip(A(corpo, arcol(48, 34, 14.5, 180, 360, 8), linea([(33.5, 34), (33.5, 46)], 8), linea([(62.5, 34), (62.5, 46)], 8)) - buco, 0, 1)
    G["star"] = A(tondo([(48 + x, 50 - y) for x, y in stella(34, .47)], 3.2)); casa = A(tondo([(48, 21), (80, 49), (16, 49)], 3.5), tondo([(27, 46), (69, 46), (69, 74), (27, 74)], 3.5)); G["home"] = no(casa, tondo([(43, 57), (53, 57), (53, 80), (43, 80)], 2))
    G["retry"] = A(arcol(48, 50, 25, -28, 262, 9), tondo([(61, 39.5), (79, 41), (75, 22)], 2.5))
    G["fullscreen"] = A(*[linea([(48 + sx * 28, 48 + sy * 12), (48 + sx * 28, 48 + sy * 28), (48 + sx * 12, 48 + sy * 28)], 9) for sx in (-1, 1) for sy in (-1, 1)])
    coppa = tondo([(33, 20), (63, 20), (62, 36), (56, 47), (48, 51), (40, 47), (34, 36)], 3); G["trophy"] = A(coppa, arcol(33, 31, 10.5, 95, 275, 6), arcol(63, 31, 10.5, -95, 85, 6), tondo([(45.5, 50), (50.5, 50), (50.5, 64), (45.5, 64)], 1.5), tondo([(37, 70), (59, 70), (61, 76), (35, 76)], 3))
    prov = []
    for k, a in G.items(): a8 = np.asarray(Image.fromarray(a, "F").resize((n, n), Image.LANCZOS)); im = np.dstack([np.ones((n, n, 3), np.float32), np.clip(a8, 0, 1)]); C.salva(im, f"{C.ICONE}/ui_{k}.webp"); VOCI[f"ui_{k}"] = dict(file=f"ui_{k}.webp", w=24, h=24, px=96, note="bianco, da tingere"); prov.append(im)
    C.provino(prov, "glifi.png", cella=110, cols=13, fondi=("mare", (30, 34, 38)))

def aereo_icona(S, MODELLI, Matrix, dove):
    """vista di tre quarti in salita del modello del Wildcat; resta in una cartella temporanea per non rifarla ogni volta"""
    pl = MODELLI["wildcat"](TS=.85, hangar=True, LW=.013); pl.wear = .4; S.new_scene(); root = S.build(pl, blades=True); S.add_sun((-.55, -.50, .62), 5.0, (1., .90, .72), 5); S.add_sun((.70, .75, .15), 5.5, (1., .62, .30), 7); S.add_sun((.2, -.6, -.6), .9, (.45, .72, .85), 30)
    S.world((.26, .34, .44), (.62, .46, .32), (.08, .13, .16), .65, [((-.5, -.45, .74), 14, (1., .93, .80), 5.), ((.6, .7, .3), 14, (1., .60, .30), 6.)])
    c = bpy.data.cameras.new("cam"); c.lens, c.sensor_width = 70, 36; o = bpy.data.objects.new("cam", c); bpy.context.scene.collection.objects.link(o); bpy.context.scene.camera = o; ext = max(pl.span, pl.length); dist = ext * 70 / 36 * 1.12; el = math.radians(16); o.location = (0, -dist * math.cos(el), dist * math.sin(el)); o.rotation_euler = (math.pi / 2 - el, 0, 0)
    root.matrix_world = Matrix.Rotation(math.radians(-14), 4, "Y") @ Matrix.Rotation(math.radians(180 + 36), 4, "Z") @ Matrix.Rotation(math.radians(20), 4, "X") @ Matrix.Rotation(math.radians(-24), 4, "Y")
    S.shoot(1500, 1500, 48).save(dove)

def app():
    """icona 1024: caccia in salita sul sole del Pacifico. L'aereo e' il modello vero (aerei_modelli), reso qui da un'altra vista"""
    N = 1024; W = N * 2; y, x = np.mgrid[0:W, 0:W].astype(np.float32); X = (x + .5) / W; Y = (y + .5) / W; sx, sy = .50, .56; r = np.hypot(X - sx, Y - sy); a = np.arctan2(Y - sy, X - sx); mix = lambda A, B, t: A * (1 - t[..., None]) + B * t[..., None]; liscio = lambda p, q, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - p) / (q - p), 0, 1)); col = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)
    n = 13; f = ((a / (2 * np.pi) * 2 * n + .5) % 2 - 1); aa = 1.2 / (r * W / (2 * n) * 2 * np.pi + 1); raggi = liscio(-aa, aa, np.abs(f) - .5)
    A1 = mix(col("fff0c4"), col("f5a83c"), liscio(.10, .55, r)); A1 = mix(A1, col("d9622a"), liscio(.48, .86, r)); B1 = mix(col("ffd98a"), col("e5782c"), liscio(.10, .50, r)); B1 = mix(B1, col("a93a22"), liscio(.45, .85, r)); im = mix(A1, B1, raggi * .62); alto = liscio(.42, .0, Y) * liscio(.30, .75, r); alto = alto * .95; im = mix(im, mix(col("d9826a"), col("b9614f"), raggi * .7), np.clip(alto * 2, 0, 1)); im = mix(im, mix(col("4f7f98"), col("3c6883"), raggi * .75), np.clip(alto * 2 - 1, 0, 1))
    sole = liscio(.152, .149, r); im = mix(im, col("fffbe9"), sole); im = im + (np.exp(-(r / .24) ** 2) * .30)[..., None] * col("ffe9b0")
    # mare: bande di onde con riflesso del sole
    oz = .745; d = np.clip((Y - oz) / (1 - oz), 0, 1); prof = 1 / (d * 3.2 + .10); o = V.rumore((X - .5) * prof * 3.2, prof * 9, 0 * X, 1.6, 4, 0, 5) * 1.6; ma = mix(col("2a8a9a"), col("0b3550"), d ** .7); ma = ma * (1 + .22 * o)[..., None]; rif = np.exp(-((X - sx) / (.055 + .20 * d)) ** 2) * np.clip(o * 2.4 + .35, 0, 1.2) * (1 - .55 * d); ma = mix(ma, col("ffd58a"), np.clip(rif, 0, .92)); ma = ma + (np.exp(-d * 26) * .30)[..., None] * col("ffd9a0"); im = mix(im, ma, liscio(oz - .0008, oz + .0008, Y))
    im = np.dstack([np.clip(im, 0, 1), np.ones((W, W), np.float32)]); I = Image.fromarray((im * 255).astype(np.uint8), "RGBA"); sfondo = I.copy()
    def nuvola(k, larg, cx, cy, tinta, al): q = np.asarray(Image.open(f"{C.AMBIENTE}/cloud_low_{k}.webp").convert("RGBA")).astype(np.float32) / 255; q = q.copy(); g = np.clip((q[..., :3].mean(-1) - .42) / .53, 0, 1) ** 1.25; q[..., :3] = mix(mix(col("b5563a"), col("f0a469"), np.clip(g * 2, 0, 1)), col("fff0d2"), np.clip(g * 2 - 1, 0, 1)) * np.array(tinta); q[..., 3] *= al ; J = Image.fromarray((q * 255).astype(np.uint8), "RGBA"); w = int(larg * W); J = J.resize((w, int(w * J.height / J.width * .50)), Image.LANCZOS); I.alpha_composite(J, (int(cx * W - w / 2), int(cy * W - J.height / 2))) if cx * W - w / 2 >= 0 and cy * W - J.height / 2 >= 0 else I.paste(J, (int(cx * W - w / 2), int(cy * W - J.height / 2)), J)
    nuvola(3, .66, .13, .685, (1.0, .86, .72), .95); nuvola(6, .62, .90, .670, (1.0, .84, .70), .95); nuvola(1, .34, .60, .712, (1.0, .88, .76), .9)
    # le nuvole si perdono sull'orizzonte: sotto torna il mare pulito
    ve = (np.clip((oz - Y) / .035, 0, 1) * 255).astype(np.uint8); I = Image.composite(I, sfondo, Image.fromarray(ve, "L"))
    try:
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import aerei_scena as S; from aerei_modelli import MODELLI; from mathutils import Matrix, Vector
        ca = f"{C.PROVE}/icona_aereo.png"
        if not os.path.exists(ca): aereo_icona(S, MODELLI, Matrix, ca)
        p = Image.open(ca).convert("RGBA").rotate(13, Image.BICUBIC, expand=True)
        bb = p.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox(); p = p.crop(bb); k = .90 * W / max(p.size); p = p.resize((int(p.width * k), int(p.height * k)), Image.LANCZOS); px, py = int(.50 * W - p.width / 2), int(.47 * W - p.height / 2)
        omb = Image.new("RGBA", I.size); omb.paste((60, 18, 8, 150), (px + 14, py + 40), p.getchannel("A")); omb = Image.fromarray(np.dstack([np.full((W, W, 3), (60, 18, 8), np.uint8), (gaussian_filter(np.asarray(omb.getchannel("A")).astype(np.float32), 26)).astype(np.uint8)]), "RGBA"); I.alpha_composite(omb); I.alpha_composite(p, (px, py))
    except Exception as e: print("aereo non disponibile, icona senza aereo:", e)
    q = np.asarray(I.convert("RGB")).astype(np.float32) / 255; v = 1 - .30 * np.clip(np.hypot(X - .5, Y - .5) / .72, 0, 1)[..., None] ** 3; q = np.clip(q * v, 0, 1); J = Image.fromarray((q * 255).astype(np.uint8)).resize((N, N), Image.LANCZOS); J.save(f"{C.ICONE}/icon_1024.png", optimize=True); VOCI["icon_1024"] = dict(file="icon_1024.png", w=1024, h=1024, note="icona dell'app, quadrata e piena"); J.save(f"{C.PROVE}/app.png"); T = Image.new("RGB", (420, 200), (240, 240, 240)); [T.paste(J.resize((s, s), Image.LANCZOS), (x0, 10)) for s, x0 in ((180, 10), (120, 200), (60, 330))]; T.save(f"{C.PROVE}/app_p.png")

if __name__ == "__main__":
    for k in sys.argv[1:] or ["distintivi", "moneta", "glifi", "app"]: globals()[k](); print(k, flush=True)
    C.manifest(C.ICONE, VOCI)
