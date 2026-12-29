"""Forme per Blender: fusoliere, ali, tettucci, cilindri, scatole. Misure in metri.

Assi: x = destra, y = avanti (muso), z = verso l'occhio di chi guarda (alto).
Nello sprite finale il muso sta in su (-Y di Godot).
"""
import bpy
import numpy as np
from scipy.interpolate import PchipInterpolator


def _maglia(nome, vert, facce, mat, liscio=True):
    me = bpy.data.meshes.new(nome)
    me.from_pydata([tuple(map(float, v)) for v in vert], [], facce)
    me.update()
    ob = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(ob)
    if mat:
        me.materials.append(mat)
    if liscio:
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    return ob


def _spigoli(ob, gradi=40):
    """Facce lisce ma spigoli vivi oltre l'angolo dato."""
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.shade_auto_smooth(angle=np.radians(gradi)) if hasattr(bpy.ops.object, 'shade_auto_smooth') else None
    ob.select_set(False)
    return ob


def _griglia(righe, chiudi_giro=True):
    n, m = len(righe), len(righe[0])
    v = [p for r in righe for p in r]
    f = []
    for i in range(n - 1):
        for j in range(m if chiudi_giro else m - 1):
            a, b = i * m + j, i * m + (j + 1) % m
            f.append((a, b, b + m, a + m))
    return v, f


def fusoliera(stazioni, mat, x0=0.0, z0=0.0, giri=56, passi=90, nome='fusoliera', chiudi=True):
    """stazioni: lista di (y, mezza_larghezza, z_alto, z_basso, esponente) dal muso alla coda.
    esponente 2 = ellisse, 3-4 = piu' squadrata. Tra una stazione e l'altra la curva e' morbida."""
    s = np.array(sorted(stazioni, key=lambda q: -q[0]), float)
    t = -s[:, 0]
    # piu' campioni vicino alle punte, cosi' muso e coda restano tondi
    u = np.unique(np.concatenate([t, np.linspace(t[0], t[-1], passi)]))
    c = [PchipInterpolator(t, s[:, k])(u) for k in range(1, 5)]
    righe = []
    for i, ti in enumerate(u):
        w, za, zb, e = c[0][i], c[1][i], c[2][i], c[3][i]
        zm, r = (za + zb) / 2, max((za - zb) / 2, 1e-4)
        a = np.linspace(0, 2 * np.pi, giri, endpoint=False)
        ca, sa = np.cos(a), np.sin(a)
        px = np.sign(ca) * np.abs(ca) ** (2 / e) * max(w, 1e-4)
        pz = np.sign(sa) * np.abs(sa) ** (2 / e) * r + zm
        righe.append([(x0 + px[j], -ti, z0 + pz[j]) for j in range(giri)])
    v, f = _griglia(righe)
    if chiudi:
        n = len(righe)
        f.append(tuple(range(giri)))
        f.append(tuple(range((n - 1) * giri + giri - 1, (n - 1) * giri - 1, -1)))
    return _maglia(nome, v, f, mat)


def _profilo(n=22, camber=.02):
    b = (1 - np.cos(np.linspace(0, np.pi, n))) / 2
    yt = 5 * (.2969 * np.sqrt(b) - .1260 * b - .3516 * b ** 2 + .2843 * b ** 3 - .1036 * b ** 4)
    yc = camber * 4 * b * (1 - b)
    su = [(b[i], yc[i] + yt[i]) for i in range(n - 1, -1, -1)]
    giu = [(b[i], yc[i] - yt[i]) for i in range(1, n - 1)]
    return su + giu


def pianta_trapezia(semi, corda_int, corda_est, y_int, freccia=0.0, diedro=0.0, z0=0.0, x0=0.0,
                    spess=(.15, .09), punta=.16, ginocchio=None, passi=26, forma='tonda'):
    """Pianta di una mezza ala: ritorna stazioni (x, y_entrata, y_uscita, z, spessore/corda).

    semi = distanza della punta dall'asse; y_int = y del bordo d'entrata alla radice (x0);
    freccia = quanto arretra il bordo d'entrata dalla radice alla punta (metri, verso la coda);
    diedro = gradi; punta = lunghezza del raccordo tondo come frazione dell'ala;
    ginocchio = (frazione, gradi) se il diedro comincia piu' fuori (es. SBD, B5N)."""
    L = semi - x0
    x = np.concatenate([np.linspace(0, 1 - punta, passi, endpoint=False),
                        1 - punta + punta * np.sin(np.linspace(0, np.pi / 2, passi))])
    out = []
    for t in x:
        le = y_int - freccia * t
        corda = corda_int + (corda_est - corda_int) * t
        te = le - corda
        if t > 1 - punta and forma == 'tonda':
            q = np.sqrt(max(0, 1 - ((t - 1 + punta) / punta) ** 2))
            m = le - corda * .42
            le, te = m + (le - m) * q, m + (te - m) * q
        if ginocchio:
            z = z0 + max(0, t - ginocchio[0]) * L * np.tan(np.radians(ginocchio[1])) + t * L * np.tan(np.radians(diedro))
        else:
            z = z0 + t * L * np.tan(np.radians(diedro))
        out.append((x0 + t * L, le, te, z, spess[0] + (spess[1] - spess[0]) * t))
    return out


def ala(stazioni, mat, specchia=True, nome='ala', camber=.02, verticale=False):
    """Superficie portante da stazioni (x, y_entrata, y_uscita, z, spessore/corda).
    verticale=True: la x delle stazioni diventa altezza z (derive e timoni), la z diventa x."""
    prof = _profilo(camber=0 if verticale else camber)
    obs = []
    for lato in ((1, -1) if specchia else (1,)):
        righe = []
        for (x, le, te, z, tc) in stazioni:
            c = max(le - te, .01)
            r = []
            for (b, h) in prof:
                y, hh = le - b * c, h * tc * c
                r.append((z + hh, y, x) if verticale else (lato * x, y, z + hh))
            righe.append(r)
        v, f = _griglia(righe)
        m = len(prof)
        n = len(righe)
        f.append(tuple(range(m)))
        f.append(tuple(range((n - 1) * m, n * m)))
        ob = _maglia(nome, v, f, mat)
        me = ob.data
        # normali coerenti verso l'esterno anche sul lato specchiato
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.mesh.normals_make_consistent(inside=False)
        bpy.ops.object.mode_set(mode='OBJECT')
        ob.select_set(False)
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        obs.append(ob)
    return obs


def cilindro(a, b, r, mat, r2=None, lati=24, nome='cilindro', tappi=True):
    """Cilindro o cono da a a b (punti 3D)."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    L = np.linalg.norm(d)
    d /= max(L, 1e-9)
    u = np.cross(d, (0, 0, 1) if abs(d[2]) < .9 else (1, 0, 0))
    u /= np.linalg.norm(u)
    w = np.cross(d, u)
    r2 = r if r2 is None else r2
    an = np.linspace(0, 2 * np.pi, lati, endpoint=False)
    righe = [[tuple(p + (u * np.cos(t) + w * np.sin(t)) * max(q, 1e-4)) for t in an] for p, q in ((a, r), (b, r2))]
    v, f = _griglia(righe)
    if tappi:
        f += [tuple(range(lati - 1, -1, -1)), tuple(range(lati, 2 * lati))]
    return _spigoli(_maglia(nome, v, f, mat))


def scatola(cx, cy, cz, dx, dy, dz, mat, smusso=.03, rot=0.0, nome='scatola', rastrema=(1, 1)):
    """Scatola centrata in (cx, cy) con base a cz; dx, dy, dz = misure intere; rastrema = scala del lato alto."""
    X, Y = dx / 2, dy / 2
    tx, ty = X * rastrema[0], Y * rastrema[1]
    v = [(-X, -Y, 0), (X, -Y, 0), (X, Y, 0), (-X, Y, 0), (-tx, -ty, dz), (tx, -ty, dz), (tx, ty, dz), (-tx, ty, dz)]
    f = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    ob = _maglia(nome, v, f, mat, liscio=False)
    ob.location = (cx, cy, cz)
    ob.rotation_euler = (0, 0, rot)
    if smusso:
        b = ob.modifiers.new('smusso', 'BEVEL')
        b.width, b.segments = smusso, 2
        b.limit_method = 'ANGLE'
        w = ob.modifiers.new('norm', 'WEIGHTED_NORMAL')
        w.keep_sharp = True
        me = ob.data
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    return ob


def prisma(pts, z0, z1, mat, smusso=.03, nome='prisma', scala_alto=1.0):
    """Solido con pianta qualsiasi (lista di (x, y) in senso antiorario) da z0 a z1."""
    c = np.mean(np.array(pts, float), 0)
    n = len(pts)
    v = [(x, y, z0) for x, y in pts] + [(c[0] + (x - c[0]) * scala_alto, c[1] + (y - c[1]) * scala_alto, z1) for x, y in pts]
    f = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    ob = _maglia(nome, v, f, mat, liscio=False)
    if smusso:
        b = ob.modifiers.new('smusso', 'BEVEL')
        b.width, b.segments = smusso, 2
        b.limit_method = 'ANGLE'
    return _spigoli(ob, 35)


def sfera(x, y, z, r, mat, scala=(1, 1, 1), nome='sfera', seg=28):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=(x, y, z), segments=seg, ring_count=seg // 2)
    ob = bpy.context.object
    ob.name, ob.scale = nome, scala
    ob.data.materials.append(mat)
    ob.data.polygons.foreach_set('use_smooth', [True] * len(ob.data.polygons))
    return ob


def anello(x, y, z, r, sezione, mat, asse='z', nome='anello'):
    rot = {'z': (0, 0, 0), 'y': (np.pi / 2, 0, 0), 'x': (0, np.pi / 2, 0)}[asse]
    bpy.ops.mesh.primitive_torus_add(location=(x, y, z), rotation=rot, major_radius=r, minor_radius=sezione,
                                     major_segments=40, minor_segments=10)
    ob = bpy.context.object
    ob.name = nome
    ob.data.materials.append(mat)
    ob.data.polygons.foreach_set('use_smooth', [True] * len(ob.data.polygons))
    return ob
