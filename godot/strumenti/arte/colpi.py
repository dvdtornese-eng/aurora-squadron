"""I colpi nemici: dodici proiettili 3D, otto fotogrammi l'uno, in un foglio solo (assets/effects/foe_shots.webp).

    python colpi.py            # il foglio del gioco
    python colpi.py --solo orb # rifa' solo quella riga, le altre restano come sono
    python colpi.py --prova    # ingrandito su quattro fondi, in /tmp/colpi.png

Ogni riga e' un tipo, nell'ordine di `FoeFire.Look` (scripts/combat/foe_fire.gd). Ogni corpo ha il contorno scuro, perche' un pericolo
si riconosca su sabbia, schiuma e neve; l'alone e il battito li aggiunge shaders/view/foe_shot.gdshader. Niente giallo ne' oro: quelli sono
di monete e colpi del giocatore. Quelli che volano di punta (dardo, cristallo, cometa, pungiglione) si disegnano col muso in alto e la luce
girata, come i nemici: il gioco li ruota verso dove vanno.
"""
import os
import sys

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(QUI, '..', 'sprite'))
import bpy
import numpy as np
from mathutils import Vector
from PIL import Image, ImageFilter
import banco as B

CELLA = 80            # pixel di un fotogramma
FOTOGRAMMI = 8
CAMPO = 2.6           # unita' di Blender inquadrate: il corpo pieno ha raggio 1
DIREZIONALI = {'dart', 'crystal', 'comet', 'stinger'}


def mat(colore, ruvido=.35, metallo=0.0, luce=0.0, lustro=0.0, emette=None):
    m = B.materiale('m', colore, ruvido, metallo, lustro)
    if luce:
        b = m.node_tree.nodes['Principled BSDF']
        c = tuple(b.inputs['Base Color'].default_value)
        if emette:
            v = [int(emette[i:i + 2], 16) / 255 for i in (1, 3, 5)]
            c = (*[x ** 2.2 for x in v], 1)
        b.inputs['Emission Color'].default_value = c
        b.inputs['Emission Strength'].default_value = luce
    return m


def oggetto(nome, mesh, m, liscio=True):
    ob = bpy.data.objects.new(nome, mesh)
    bpy.context.collection.objects.link(ob)
    mesh.materials.append(m)
    for p in mesh.polygons:
        p.use_smooth = liscio
    return ob


def da_bmesh(bm, m, liscio=True, nome='o'):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    return oggetto(nome, me, m, liscio)


def palla(r, m, pos=(0, 0, 0), scala=(1, 1, 1), suddivisioni=4, liscio=True):
    import bmesh
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=suddivisioni, radius=r)
    o = da_bmesh(bm, m, liscio)
    o.location, o.scale = pos, scala
    return o


def cono(r1, r2, lungo, m, pos=(0, 0, 0), verso=(0, 0, 1), lati=24, liscio=True):
    import bmesh
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=lati, radius1=r1, radius2=r2, depth=lungo)
    o = da_bmesh(bm, m, liscio)
    d = Vector(verso).normalized()
    o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    o.location = Vector(pos)
    return o


def toro(R, r, m, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=48, minor_segments=12, rotation=rot)
    o = bpy.context.object
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def gruppo(rot):
    """Tutto quello che c'e' (meno le luci) gira insieme."""
    e = bpy.data.objects.new('giro', None)
    bpy.context.collection.objects.link(e)
    for o in list(bpy.context.scene.objects):
        if o is not e and o.parent is None and o.type != 'LIGHT':
            o.parent = e
    e.rotation_euler = rot
    return e


def disturba(ob, forza, scala, seme):
    from mathutils import noise
    for v in ob.data.vertices:
        n = noise.noise(v.co * scala + Vector((seme, seme * 2, seme * 3)))
        v.co *= 1 + forza * n


# ---------- i dodici colpi; f = 0..1 lungo il giro ----------
def dart(f):
    acciaio, punta = mat('#5b6672', .28, .9), mat('#ff2f55', .3, .2, 1.1)
    cono(.36, .36, 1.1, acciaio, (0, -.12, 0), (0, 1, 0))
    cono(.36, .02, .66, punta, (0, .76, 0), (0, 1, 0))
    toro(.37, .07, punta, (np.pi / 2, 0, 0)).location = (0, .1, 0)
    for i in range(3):
        a = 2 * np.pi * (i / 3 + f / 3)
        d = Vector((np.cos(a), 0, np.sin(a)))
        cono(.2, .02, .62, acciaio, d * .42 + Vector((0, -.55, 0)), d + Vector((0, -.9, 0)), lati=4, liscio=False)
    cono(.3, .02, .5 + .22 * np.sin(f * 2 * np.pi), mat('#ff4a2a', .5, 0, 1.3), (0, -.9, 0), (0, -1, 0))


def mine(f):
    ferro, cuore = mat('#3a3f4c', .3, .85), mat('#ff2e9a', .4, 0, 3.0)
    palla(.66, ferro)
    for rot in ((0, 0, 0), (np.pi / 2, 0, 0), (0, np.pi / 2, 0)):
        toro(.665, .05, cuore, rot)
    t = (1 + 5 ** .5) / 2
    for v in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)):
        d = Vector(v).normalized()
        cono(.17, .0, .48, ferro, d * .82, d, lati=10)
        palla(.055, cuore, d * 1.05, suddivisioni=2)
    gruppo((.5, f * 2 * np.pi / 5, f * 2 * np.pi / 3))


def crystal(f):
    import bmesh
    vetro = mat('#8a4dff', .08, .35, .55, 1.0)
    chiaro = mat('#5ff0ff', .1, .1, 1.6, 1.0)

    def gemma(r, su, giu, m, pos=(0, 0, 0), lati=6):
        bm = bmesh.new()
        anello = [bm.verts.new((r * np.cos(i * 2 * np.pi / lati), 0, r * np.sin(i * 2 * np.pi / lati))) for i in range(lati)]
        a, b = bm.verts.new((0, su, 0)), bm.verts.new((0, -giu, 0))
        for i in range(lati):
            bm.faces.new((anello[i], anello[(i + 1) % lati], a))
            bm.faces.new((anello[(i + 1) % lati], anello[i], b))
        o = da_bmesh(bm, m, False)
        o.location = pos
        return o
    gemma(.5, 1.15, .8, vetro)
    for i in range(3):
        a = 2 * np.pi * i / 3
        gemma(.19, .5, .35, chiaro, (.52 * np.cos(a), -.3, .52 * np.sin(a)), 4)
    gruppo((0, f * 2 * np.pi / 3, 0))


def comet(f):
    roccia, lava = mat('#3b2018', .8, 0), mat('#ff4a10', .5, 0, 1.6)
    a = palla(.66, roccia, (0, .28, 0), suddivisioni=3, liscio=False)
    disturba(a, .28, 2.2, 3)
    b = palla(.63, lava, (0, .28, 0), suddivisioni=3)
    disturba(b, .5, 2.6, 11)
    a.rotation_euler = b.rotation_euler = (0, f * 2 * np.pi, 0)
    rng = np.random.default_rng(5)
    for i in range(7):
        x = rng.uniform(-.42, .42)
        lungo = .7 + .5 * abs(np.sin(f * 2 * np.pi + i * 1.7))
        cono(.2 - .1 * abs(x), .0, lungo, mat('#f01a12' if i % 2 else '#ff5a14', .5, 0, 1.15),
             (x, -.15 - lungo / 2, rng.uniform(-.2, .2)), (x * .25, -1, 0), lati=8)


def ball(f):
    ghisa, rosso = mat('#252a33', .22, .95), mat('#ff3b30', .4, 0, 3.0)
    palla(.86, ghisa)
    toro(.865, .075, mat('#6d7480', .3, .9), (np.pi / 2, 0, 0))
    for i in range(8):
        a = 2 * np.pi * i / 8
        palla(.07, mat('#aab2bd', .25, 1), (.89 * np.cos(a), .1 * np.sin(a * 0), .89 * np.sin(a)), suddivisioni=2)
    cono(.16, .14, .28, mat('#8b929c', .3, .9), (.18, .86, .1), (.2, 1, .12))
    palla(.12 + .09 * abs(np.sin(f * 4 * np.pi)), rosso, (.24, 1.05, .14), suddivisioni=2)
    gruppo((.35, f * 2 * np.pi, .2))


def slime(f):
    pelle, bolla = mat('#5ee61a', .06, 0, .35, 1.0), mat('#d6ff7a', .05, 0, 1.2, 1.0)
    o = palla(.82, pelle, suddivisioni=5)
    disturba(o, .22, 1.7, 2 + np.sin(f * 2 * np.pi) * .45)
    for i, (r, d) in enumerate(((.17, .72), (.12, .9), (.09, 1.02))):
        a = 2 * np.pi * (f + i * .37)
        palla(r, bolla if i == 0 else pelle, (np.cos(a) * d, np.sin(a) * d * .9, .45), suddivisioni=3)


def bolt(f):
    nucleo, gabbia = mat('#7fd8ff', .15, 0, .9), mat('#56697d', .25, .95)
    scarica = mat('#27c8ff', .4, 0, 5.0)
    palla(.5, nucleo)
    toro(.74, .085, gabbia, (np.radians(65), 0, f * np.pi))
    toro(.74, .085, gabbia, (np.radians(65), 0, f * np.pi + np.pi / 2))
    rng = np.random.default_rng(int(f * FOTOGRAMMI) + 40)
    for i in range(5):
        a = rng.uniform(0, 2 * np.pi)
        p = Vector((np.cos(a) * .45, np.sin(a) * .45, .35))
        for j in range(3):
            q = p + Vector((np.cos(a) * .22 + rng.uniform(-.17, .17), np.sin(a) * .22 + rng.uniform(-.17, .17), 0))
            cono(.055, .03, (q - p).length, scarica, (p + q) / 2, q - p, lati=6)
            p = q


def saw(f):
    lama, mozzo = mat('#c3ccd6', .22, 1.0), mat('#ff2b3f', .35, .3, 2.0)
    cono(.72, .72, .22, lama, (0, 0, 0), (0, 0, 1), lati=40, liscio=False)
    for i in range(8):
        a = 2 * np.pi * (i / 8)
        d = Vector((np.cos(a), np.sin(a), 0))
        t = Vector((-np.sin(a), np.cos(a), 0))
        cono(.2, .0, .52, lama, d * .76 + t * .14, d * .55 + t, lati=4, liscio=False)
    toro(.46, .06, mat('#4a525e', .3, .9)).location = (0, 0, .12)
    palla(.3, mozzo, (0, 0, .1), (1, 1, .7))
    gruppo((.32, 0, f * 2 * np.pi / 8))


def stinger(f):
    chitina, veleno = mat('#4a2a6e', .18, .5, 0, 1.0), mat('#7dff4f', .25, 0, 2.2)
    cono(.34, .0, 1.35, chitina, (0, .42, 0), (0, 1, 0))
    palla(.42, chitina, (0, -.36, 0), (1, 1.1, 1))
    palla(.25, veleno, (0, -.42, .24), (1, 1.2, .8))
    for s in (-1, 1):
        cono(.15, .0, .8, chitina, (s * .42, -.68, 0), (s * .55, -1, .1 * np.sin(f * 2 * np.pi)), lati=8)
    for i in range(3):
        toro(.3 - i * .075, .045, veleno, (np.pi / 2, 0, 0)).location = (0, .2 + i * .27, 0)


def void(f):
    buio, orlo = mat('#170a30', .06, .6, 0, 1.0), mat('#c45bff', .3, 0, 3.2)
    palla(.66, buio)
    toro(.8, .075, orlo, (np.radians(18), np.radians(10), 0))
    for i in range(3):
        a = 2 * np.pi * (f + i / 3)
        palla(.14, orlo, (np.cos(a) * .98, np.sin(a) * .98, .1), suddivisioni=2)
        palla(.07, orlo, (np.cos(a - .45) * .98, np.sin(a - .45) * .98, .1), suddivisioni=2)
    palla(.17, mat('#ffd9ff', .3, 0, 2.5), (-.16, .2, .66), suddivisioni=3)


def plasma(f):
    cuore, anello = mat('#ff2aa8', .15, .2, .7, 1.0), mat('#ffc4ee', .2, .6, .5)
    o = palla(.55, cuore, suddivisioni=4)
    disturba(o, .12, 3.0, f * 2)
    toro(.84, .06, anello, (np.radians(70), 0, f * np.pi))
    toro(.84, .06, anello, (np.radians(70), np.radians(60), -f * np.pi))
    palla(.2, mat('#ffffff', .3, 0, 2.5), (-.1, .12, .5), suddivisioni=2)


def orb(f):
    """Il puntino rosso, il colpo di base di tutti: una goccia di brace lucida, col cuore chiaro che batte."""
    batte = .5 + .5 * np.sin(f * 2 * np.pi)
    palla(.7, mat('#ff1f2e', .1, 0, 1.0 + .35 * batte, 1.0))
    palla(.27 + .05 * batte, mat('#ffe1d6', .3, 0, 2.6), (-.05, .1, .62), (1, 1, .5), suddivisioni=3)


TIPI = [dart, mine, crystal, comet, ball, slime, bolt, saw, stinger, void, plasma, orb]


def scatta(fn, f):
    s = B.nuovo(20)
    fn(f)
    B.luce(-1 if fn.__name__ in DIREZIONALI else 1, sole=4.6, radente=1.8)
    cam = bpy.data.cameras.new('c')
    cam.type, cam.ortho_scale = 'ORTHO', CAMPO
    o = bpy.data.objects.new('c', cam)
    bpy.context.collection.objects.link(o)
    o.location = (0, 0, 10)
    s.camera = o
    s.render.resolution_x = s.render.resolution_y = CELLA
    s.render.image_settings.file_format, s.render.image_settings.color_mode = 'PNG', 'RGBA'
    s.render.image_settings.compression = 15
    s.render.filepath = f'{B.TMP}/colpo-{os.getpid()}.png'
    bpy.ops.render.render(write_still=True)
    return contorno(Image.open(s.render.filepath).convert('RGBA'))


def contorno(im):
    """Un filo scuro tutto intorno: e' la firma del pericolo."""
    a = im.getchannel('A')
    largo = a.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(.7))
    sotto = Image.new('RGBA', im.size, (16, 4, 14, 0))
    sotto.putalpha(largo.point(lambda v: int(v * .9)))
    sotto.alpha_composite(im)
    return sotto


def main():
    dove = os.path.join(QUI, '..', '..', 'assets', 'effects', 'foe_shots.webp')
    righe = []
    solo = sys.argv[sys.argv.index('--solo') + 1:] if '--solo' in sys.argv else []
    vecchio = Image.open(dove).convert('RGBA') if solo else None
    for y, fn in enumerate(TIPI):
        if solo and fn.__name__ not in solo:
            righe.append([vecchio.crop((x * CELLA, y * CELLA, (x + 1) * CELLA, (y + 1) * CELLA)) for x in range(FOTOGRAMMI)])
            continue
        righe.append([scatta(fn, i / FOTOGRAMMI) for i in range(FOTOGRAMMI)])
        print(fn.__name__, flush=True)
    foglio = Image.new('RGBA', (CELLA * FOTOGRAMMI, CELLA * len(TIPI)), (0, 0, 0, 0))
    for y, riga in enumerate(righe):
        for x, im in enumerate(riga):
            foglio.paste(im, (x * CELLA, y * CELLA))
    if '--prova' in sys.argv:
        fondi = [(30, 84, 108), (196, 172, 118), (232, 238, 244), (26, 28, 40)]
        tela = Image.new('RGBA', (foglio.width * 2, foglio.height * 2), (0, 0, 0, 255))
        for i, c in enumerate(fondi):
            q = Image.new('RGBA', foglio.size, c + (255,))
            q.alpha_composite(foglio)
            tela.paste(q, ((i % 2) * foglio.width, (i // 2) * foglio.height))
        tela.save('/tmp/colpi.png', compress_level=1)
        return
    foglio.save(dove, quality=90, alpha_quality=100, method=5)
    print(dove, os.path.getsize(dove))


if __name__ == '__main__':
    main()
