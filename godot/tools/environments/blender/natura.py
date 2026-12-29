"""Oggetti NATURALI di Aurora Squadron 2D (palme, alberi, giungla, barriera, rocce...). Tutto procedurale, texture CC0 Poly Haven.

Uso:  python3 natura.py                 rigenera tutto
      python3 natura.py palma_01 ...    solo gli oggetti indicati (vale anche un prefisso: palma)
      python3 natura.py foglio          rifa' il foglio di contatto _foglio.png
Uscita: $SCENARI/out/natura/   (cartella di lavoro: variabile SCENARI, altrimenti ~/scenari)
"""
import sys, os, math, zlib, json, copy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image

BASE = os.environ.get('SCENARI', os.path.expanduser('~/scenari'))
USCITA = f'{BASE}/out/natura'
PH = f'{BASE}/ph'
CAMP = int(os.environ.get('CAMP', '64'))
ORO = math.pi*(3-math.sqrt(5))                       # angolo aureo
SU = np.array([0., 0., 1.])

def caso(nome): return np.random.default_rng(zlib.crc32(nome.encode()))
def nrm(v): return v/np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
def mix(a, b, t): return np.asarray(a)*(1-t)+np.asarray(b)*t
def rgb(*c): return np.array(c, float)

# ---------------------------------------------------------------- maglie
class Maglia:
    """Accumula strisce, tubi e sfere con colore per vertice e normale di ombreggiatura; poi crea l'oggetto Blender."""
    def __init__(s): s.v = []; s.f = []; s.c = []; s.n = []; s.k = 0
    def griglia(s, P, C, N=None, chiusa=False):
        """P (G,S,T,3): G superfici con S sezioni di T punti. C ugual forma (o trasmissibile)."""
        G, S, T, _ = P.shape
        i = np.arange(G*S*T).reshape(G, S, T)+s.k
        j = np.concatenate([i, i[:, :, :1]], 2) if chiusa else i
        q = np.stack([j[:, :-1, :-1], j[:, :-1, 1:], j[:, 1:, 1:], j[:, 1:, :-1]], -1).reshape(-1, 4)
        s.v.append(P.reshape(-1, 3)); s.f.append(q); s.c.append(np.broadcast_to(np.maximum(C, 0), P.shape).reshape(-1, 3))
        s.n.append(np.full((G*S*T, 3), 0.) if N is None else np.broadcast_to(N, P.shape).reshape(-1, 3)); s.k += G*S*T
    def strisce(s, P, W, C, N=None):
        """Lamine: P (N,S,3) asse, W (N,S,3) semilarghezza, C (N,S,3) colore, N (N,3) normale di volume."""
        s.griglia(np.stack([P-W, P+W], 2), C[:, :, None, :], None if N is None else N[:, None, None, :])
    def tubo(s, P, R, C, lati=8, schiaccia=None):
        """Tubo lungo P (S,3), raggi R (S), colori C (S,3)."""
        P = np.asarray(P, float); T = nrm(np.gradient(P, axis=0)); a = np.array([1., 0, 0]) if abs(T[0][0]) < .8 else np.array([0, 1., 0])
        A = nrm(np.cross(T, a)); B = np.cross(T, A); t = np.linspace(0, 2*math.pi, lati, endpoint=False)
        r = np.asarray(R)[:, None, None]
        if schiaccia is not None: r = r*schiaccia
        O = A[:, None, :]*np.cos(t)[None, :, None]+B[:, None, :]*np.sin(t)[None, :, None]
        s.griglia((P[:, None, :]+O*r)[None], np.asarray(C)[None, :, None, :], O[None], chiusa=True)
    def sfera(s, c, r, col, n=10):
        u = np.linspace(0.02, math.pi-.02, n); w = np.linspace(0, 2*math.pi, n+2, endpoint=False)
        D = np.stack([np.sin(u)[:, None]*np.cos(w), np.sin(u)[:, None]*np.sin(w), np.cos(u)[:, None]*np.ones_like(w)], -1)
        s.griglia((np.asarray(c)+D*np.asarray(r))[None], np.asarray(col), D[None], chiusa=True)
    def dati(s): return [np.concatenate(x) for x in (s.v, s.f, s.c, s.n)]
    def oggetto(s, nome, mat):
        V, F, C, N = s.dati(); return maglia_bl(nome, V, F, C, mat, N)

def maglia_bl(nome, V, F, C, mat, N=None, liscia=True):
    import bpy
    if N is not None:                                 # facce girate dalla parte della normale di volume (Cycles inverte le normali viste da dietro)
        fn = np.cross(V[F[:, 2]]-V[F[:, 0]], V[F[:, 3]]-V[F[:, 1]]); g = (fn*N[F].sum(1)).sum(1) < 0; F = F.copy(); F[g] = F[g][:, ::-1]
    m = bpy.data.meshes.new(nome); m.vertices.add(len(V)); m.vertices.foreach_set('co', V.astype('f').ravel())
    nl = F.shape[1]; m.loops.add(F.size); m.loops.foreach_set('vertex_index', F.astype('i').ravel())
    m.polygons.add(len(F)); m.polygons.foreach_set('loop_start', np.arange(0, F.size, nl, dtype='i'))
    m.update(calc_edges=True)
    a = m.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    a.data.foreach_set('color', np.concatenate([np.clip(C, 0, 4), np.ones((len(C), 1))], 1).astype('f').ravel())
    m.polygons.foreach_set('use_smooth', np.full(len(F), liscia))
    if N is not None and np.abs(N).sum() > 0:         # normali "di volume": i bozzi si leggono anche a 8 px/m
        g = np.zeros(len(V)*3, 'f'); m.vertices.foreach_get('normal', g); g = g.reshape(-1, 3)
        forte = np.linalg.norm(N, axis=1, keepdims=True); g = np.where((g*N).sum(1, keepdims=True) < 0, -g, g)
        m.normals_split_custom_set_from_vertices(nrm(g*(1-np.minimum(forte, 1)*.999)+N).astype('f'))
    o = bpy.data.objects.new(nome, m); bpy.context.scene.collection.objects.link(o); m.materials.append(mat)
    return o

# ---------------------------------------------------------------- materiali
def _mat(nome):
    import bpy
    m = bpy.data.materials.new(nome); m.use_nodes = True; nt = m.node_tree
    return m, nt, nt.nodes['Principled BSDF'], nt.nodes['Material Output']

def mat_foglia(trasl=.28, ruv=.55, spec=.25):
    m, nt, p, u = _mat('foglia'); N = nt.nodes; L = nt.links
    a = N.new('ShaderNodeVertexColor'); a.layer_name = 'Col'
    p.inputs['Roughness'].default_value = ruv; p.inputs['Specular IOR Level'].default_value = spec
    L.new(a.outputs[0], p.inputs['Base Color'])
    t = N.new('ShaderNodeBsdfTranslucent'); k = N.new('ShaderNodeMixRGB'); k.blend_type = 'MULTIPLY'; k.inputs[0].default_value = 1; k.inputs[2].default_value = (1.35, 1.25, .5, 1)
    L.new(a.outputs[0], k.inputs[1]); L.new(k.outputs[0], t.inputs[0])
    x = N.new('ShaderNodeMixShader'); x.inputs[0].default_value = trasl
    L.new(p.outputs[0], x.inputs[1]); L.new(t.outputs[0], x.inputs[2]); L.new(x.outputs[0], u.inputs[0]); return m

def mat_colore(ruv=.8, spec=.2, scala=6., forza=.25, rilievo=.0):
    """Colore per vertice con un po' di rumore."""
    m, nt, p, u = _mat('colore'); N = nt.nodes; L = nt.links
    a = N.new('ShaderNodeVertexColor'); a.layer_name = 'Col'; g = N.new('ShaderNodeNewGeometry')
    n = N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = scala; n.inputs['Detail'].default_value = 5; L.new(g.outputs['Position'], n.inputs['Vector'])
    r = N.new('ShaderNodeMapRange'); r.inputs[1].default_value = .3; r.inputs[2].default_value = .7; r.inputs[3].default_value = 1-forza; r.inputs[4].default_value = 1+forza
    L.new(n.outputs[0], r.inputs[0]); v = N.new('ShaderNodeVectorMath'); v.operation = 'SCALE'; L.new(a.outputs[0], v.inputs[0]); L.new(r.outputs[0], v.inputs['Scale'])
    L.new(v.outputs[0], p.inputs['Base Color']); p.inputs['Roughness'].default_value = ruv; p.inputs['Specular IOR Level'].default_value = spec
    if rilievo:
        b = N.new('ShaderNodeBump'); b.inputs['Strength'].default_value = rilievo; b.inputs['Distance'].default_value = .15; L.new(n.outputs[0], b.inputs['Height']); L.new(b.outputs[0], p.inputs['Normal'])
    return m

# ---------------------------------------------------------------- palme
VERDE = dict(fresco=rgb(.165, .255, .042), scuro=rgb(.060, .130, .028), giallo=rgb(.290, .300, .070), paglia=rgb(.440, .355, .135), secco=rgb(.270, .185, .095))

def fronda(M, rng, base, az, elev, caduta, L, tinta, punta, largo=.95, coppie=24, curva=0., rollio=0., chiuso=0.):
    """Una fronda di palma: rachide arcuata e foglioline singole sui due lati."""
    S = 18; s = np.linspace(0, 1, S); e = elev-caduta*s**1.35; a = az+curva*s
    T = np.stack([np.cos(e)*np.cos(a), np.cos(e)*np.sin(a), np.sin(e)], -1)
    P = base+np.concatenate([np.zeros((1, 3)), np.cumsum((T[1:]+T[:-1])/2*(L/(S-1)), 0)])
    lato = np.stack([-np.sin(a), np.cos(a), 0*a], -1); su = np.cross(T, lato); su = su*np.sign(su[:, 2:3]+1e-6)
    r = rollio*(.3+.7*s)[:, None]; lato, su = lato*np.cos(r)+su*np.sin(r), su*np.cos(r)-lato*np.sin(r)
    M.tubo(P, .060*(1-.75*s)+.012, mix(tinta*1.7+.05, tinta*1.3, s[:, None]), 5)
    for v in (-1, 1):
        q = np.linspace(.13, .995, coppie)+rng.normal(0, .006, coppie); q = np.clip(q, 0, 1)
        f = lambda X: np.stack([np.interp(q, s, X[:, i]) for i in range(3)], -1)
        p, t, l, u = f(P), nrm(f(T)), nrm(f(lato))*v, nrm(f(su))
        ln = largo*(.42+.70*np.sin(math.pi*np.clip(q*.86+.12, 0, 1))**.8)*(1-.35*q**5)*rng.uniform(.80, 1.12, coppie)
        ang = np.radians(74-38*q+rng.normal(0, 5, coppie)); alza = np.radians(24-20*q+rng.normal(0, 7, coppie))-chiuso
        d = nrm(t*np.cos(ang)[:, None]+(l*np.cos(alza)[:, None]+u*np.sin(alza)[:, None])*np.sin(ang)[:, None])
        p1 = p+d*(ln*.52)[:, None]; giu = nrm(d*.75-SU*rng.uniform(.35, .8, coppie)[:, None]); p2 = p1+giu*(ln*.48)[:, None]
        w = nrm(np.cross(d, u))*(.078*rng.uniform(.85, 1.15, coppie)*(1-.35*q))[:, None]
        Q = np.stack([p, p1, p2], 1); W = np.stack([w*.75, w, w*.18], 1)
        b = (rng.uniform(.82, 1.18, coppie)*(1.0 if v > 0 else .97))[:, None]
        g = q[:, None]*.55; c0 = mix(tinta*.72, tinta, q[:, None])*b; c1 = mix(tinta, punta, g)*b*1.05; c2 = mix(tinta, punta, .35+g)*b*1.12
        M.strisce(Q, W, np.stack([c0, c1, c2], 1), u*.35)
    return P

PALME = {  # h altezza, inc inclinazione (m) e verso (gradi), n fronde, L lunghezza, vento (verso, forza), secche, vuoto (verso, ampiezza)
    'palma_01': dict(h=11.0, inc=3.6, verso=-60, n=18, L=4.5, secche=2, cocchi=7),
    'palma_02': dict(h=13.5, inc=5.4, verso=200, n=15, L=4.4, secche=1, cocchi=5, vento=(200, .75)),                    # spettinata dal vento
    'palma_03': dict(h=9.0, inc=2.2, verso=100, n=22, L=5.0, secche=3, cocchi=8, caduta=.22),                           # vecchia, chioma fitta e pesante
    'palma_04': dict(h=12.0, inc=5.0, verso=-10, n=13, L=4.8, secche=2, cocchi=3, vento=(-40, .95), giallo=.15),         # fronde tutte da un lato
    'palma_05': dict(h=8.2, inc=1.6, verso=-120, n=10, L=4.3, secche=0, cocchi=0, caduta=-.30, giovane=1),               # giovane, stella rada
    'palma_06': dict(h=14.0, inc=4.4, verso=145, n=16, L=4.5, secche=2, cocchi=6, vuoto=(-40, 150)),                     # con un vuoto da un lato
    'palma_07': dict(h=10.0, inc=5.8, verso=-95, n=19, L=4.3, secche=1, cocchi=9, giallo=.60),                          # giallastra
    'palma_08': dict(h=12.5, inc=3.0, verso=35, n=11, L=4.7, secche=6, cocchi=4, caduta=.10, giallo=.25, vuoto=(170, 80)), # malandata, molte secche
}

def tronco_palma(M, rng, h, inc, verso, r=.20):
    t = np.linspace(0, 1, 46); d = np.array([math.cos(verso), math.sin(verso), 0]); lat = np.array([-d[1], d[0], 0])
    P = d*(inc*(t*1.35-.35*t**2.4))[:, None]+lat*(rng.uniform(-.5, .5)*np.sin(t*math.pi))[:, None]+SU*(h*t)[:, None]
    R = r*(1-.28*t)+.17*np.exp(-t*16)
    an = np.where(np.arange(46) % 3 == 0, .62, 1.0)*rng.uniform(.9, 1.1, 46)
    M.tubo(P, R, mix(rgb(.40, .325, .225), rgb(.50, .415, .29), t[:, None])*an[:, None], 9); return P

def palma(M, Q, rng, h, inc, verso, n, L, secche, cocchi, vento=None, caduta=0., giallo=0., vuoto=None, giovane=0, posto=(0, 0, 0)):
    """M foglie, Q legno e cocchi."""
    P = tronco_palma(Q, rng, h, inc, math.radians(verso))+np.asarray(posto); c = P[-1]; asse = nrm(P[-1]-P[-4])
    k = Q.v[-1]; Q.v[-1] = k+np.asarray(posto)
    f0 = rng.uniform(0, 6.28); i = 0; fatte = 0
    while fatte < n:
        eta = fatte/(n-1); az = f0+i*ORO+rng.normal(0, .13); i += 1
        if vuoto and eta > .25 and abs((math.degrees(az)-vuoto[0]+180) % 360-180) < vuoto[1]*.5 and i < 60: continue
        fatte += 1
        el = math.radians(76-74*eta**.85+rng.normal(0, 5)); ca = math.radians(52+26*eta+rng.normal(0, 8))+caduta
        l = L*(.62+.38*min(1, eta*2.2+.1))*rng.uniform(.90, 1.07)*(1-.10*eta)
        if vento:                                      # fronde spinte dal vento: quelle sopravento si piegano
            w = math.radians(vento[0]); az += vento[1]*math.sin(w-az)*1.1; ca += vento[1]*.5*(1-math.cos(w-az))
        col = mix(VERDE['fresco'], VERDE['scuro'], min(1, eta*1.15))*rng.uniform(.86, 1.16)
        col = mix(col, VERDE['giallo'], np.clip(giallo*rng.uniform(.4, 1.3)+(.30 if rng.random() < .16 and eta > .6 else 0), 0, .8))
        pun = mix(col*1.35, VERDE['giallo'], .30+.30*rng.random())
        b = c+asse*(.30*(1-eta))+np.array([math.cos(az), math.sin(az), 0])*.12
        fronda(M, rng, b, az, el, ca, l, col, pun, largo=.86 if not giovane else .78, curva=rng.normal(0, .20), rollio=rng.normal(0, .35), chiuso=.0)
    for j in range(secche):
        az = f0+1.1+j*2.3+rng.normal(0, .3); col = mix(VERDE['paglia'], VERDE['secco'], rng.random()*.6)
        fronda(M, rng, c-asse*.15, az, math.radians(rng.uniform(-14, 6)), math.radians(rng.uniform(34, 52)), L*rng.uniform(.92, 1.06), col, col*1.12, largo=.62, coppie=20, curva=rng.normal(0, .35), rollio=rng.normal(0, .5), chiuso=.5)
    for j in range(cocchi):
        az = f0+j*2.4+rng.normal(0, .3); r = rng.uniform(.17, .22); col = [rgb(.26, .27, .06), rgb(.34, .25, .08), rgb(.20, .13, .06)][int(rng.integers(3))]
        Q.sfera(c+np.array([math.cos(az)*.52, math.sin(az)*.52, -.10-.25*rng.random()]), (r, r, r*1.2), col, 8)
    Q.sfera(c+asse*.05, (.24, .24, .42), rgb(.30, .27, .12), 8)

def fai_palma(nome):
    M, Q = Maglia(), Maglia(); palma(M, Q, caso(nome), **PALME[nome])
    return [M.oggetto('fronde', mat_foglia(.25, .45, .4)), Q.oggetto('tronco', mat_colore(.85, .15, 5, .22))]

# ---------------------------------------------------------------- chiome di latifoglie
def rosette(M, rng, P, N, tinta, volume, lung=.5, larg=.17, n=6, apre=.45, forza_v=1.9):
    """Ciuffi di foglie: n foglie a raggiera in ogni punto P con asse N. tinta (K,3)."""
    K = len(P); a = np.where(np.abs(N[:, 2:3]) < .9, SU, np.array([1., 0, 0])); X = nrm(np.cross(N, a)); Y = np.cross(N, X)
    f = rng.uniform(0, 6.28, (K, 1))+np.arange(n)*2*math.pi/n+rng.normal(0, .22, (K, n))
    sol = apre+rng.normal(0, .22, (K, n)); l = lung*rng.uniform(.65, 1.2, (K, n))
    D = (X[:, None]*np.cos(f)[..., None]+Y[:, None]*np.sin(f)[..., None])*np.cos(sol)[..., None]+N[:, None]*np.sin(sol)[..., None]
    D = D.reshape(-1, 3); l = l.reshape(-1, 1); p = np.repeat(P, n, 0); nn = np.repeat(N, n, 0)
    w = nrm(np.cross(D, nn))*larg*rng.uniform(.8, 1.2, (K*n, 1))*l/lung
    p1 = p+D*l*.5; p2 = p1+nrm(D-SU*.45)*l*.5
    c = np.repeat(tinta, n, 0)*rng.uniform(.86, 1.14, (K*n, 1))
    M.strisce(np.stack([p, p1, p2], 1), np.stack([w*.35, w, w*.15], 1), np.stack([c*.72, c, c*1.12], 1), np.repeat(volume, n, 0)*forza_v)

def bozzo(M, rng, c, r, tinta, dens=13., lung=.26, larg=.10, n=5, apre=.35, sotto=-.25, piatto=.95, buio=.22, pieno=True):
    """Un ciuffo di chioma: foglie sulla superficie di un ellissoide, piu' scure in basso e dentro."""
    k = max(12, int(dens*2*math.pi*r*r*(1-sotto)/1.6)); z = rng.uniform(sotto, 1, k); f = rng.uniform(0, 6.28, k); q = np.sqrt(1-z*z)
    D = np.stack([q*np.cos(f), q*np.sin(f), z], -1); g = r*(1+.16*np.sin(3*f+c[0]*2)*q+rng.normal(0, .045, k))
    P = c+D*g[:, None]*np.array([1, 1, piatto]); N = nrm(D+SU*.35+rng.normal(0, .30, (k, 3)))
    om = buio+(1-buio)*np.clip((z-sotto)/(1-sotto), 0, 1)**1.15*np.clip(g/r, .7, 1.15)**2.5*1.1
    caldo = mix(rgb(1.08, 1.08, 1.10), rgb(1.52, 1.34, .92), np.clip((z-.1)/.9, 0, 1)[:, None])   # cime dei bozzi piu' chiare e calde
    rosette(M, rng, P, N, tinta*caldo*om[:, None]*rng.uniform(.88, 1.12, (k, 1)), nrm(D*np.array([1, 1, 1.25])), lung, larg, n, apre)
    if pieno:                                         # nucleo scuro: chiude i buchi minuti, restano scuri solo gli spazi fra i bozzi
        u = np.linspace(.02, math.pi*.62, 9); w = np.linspace(0, 6.2832, 16, endpoint=False)
        E = np.stack([np.sin(u)[:, None]*np.cos(w), np.sin(u)[:, None]*np.sin(w), np.cos(u)[:, None]*np.ones_like(w)], -1)
        e = r*.90*(1+.16*np.sin(3*w+c[0]*2)*np.sin(u)[:, None]); M.griglia((c+E*e[..., None]*np.array([1, 1, piatto]))[None], (tinta*mix(.18, .55, np.clip(E[..., 2:3], 0, 1)))[None], E[None], chiusa=True)

def chioma(M, Q, rng, R, H, tinta, tinta2, forma='tonda', passo=.32, dens=13., lung=.26, larg=.10, n=5, apre=.35, buchi=0., rami=True, cupola=.55, posto=(0, 0)):
    """Chioma piena: bozzi distribuiti su una cupola irregolare di raggio R alta H. Ritorna i bozzi."""
    x0, y0 = posto; onda = rng.uniform(0, 6.28, 4); am = rng.uniform(.015, .065, 4)
    bordo = lambda f: R*(1+sum(am[i]*np.sin((i+2)*f+onda[i]) for i in range(4))-am.sum()*.35)
    B = []; prove = 0
    while prove < 2500:
        prove += 1; f = rng.uniform(0, 6.28); q = math.sqrt(rng.random()); rr = bordo(f); u = q
        rl = R*passo*rng.uniform(.72, 1.22)*(1.12-.35*u); d = min(q*rr, rr-rl*.78)
        x, y = d*math.cos(f), d*math.sin(f)
        if any((x-b[0])**2+(y-b[1])**2 < ((rl+b[3])*.60)**2 for b in B): continue
        if buchi and rng.random() < buchi*.12 and u > .3: B.append((x, y, -1, rl*.8)); continue
        a = d/rr; z = H-rl*.95-(H*cupola)*(a**2.2 if forma == 'tonda' else a**4*.6)*min(1., R/6.)*.62+rng.normal(0, .075*R)
        B.append((x, y, max(z, H*.25), rl))
    B = [b for b in B if b[2] > 0]
    for x, y, z, rl in B:
        t = mix(tinta, tinta2, np.clip(rng.normal(.4, .28), 0, 1))*rng.uniform(.86, 1.16)
        bozzo(M, rng, np.array([x+x0, y+y0, z]), rl, t, dens, lung, larg, n, apre)
        k = rng.integers(2, 4)                                                        # fogliame interno piu' basso e scuro
        for _ in range(k):
            o = rng.normal(0, rl*.55, 2); bozzo(M, rng, np.array([x+x0+o[0], y+y0+o[1], z-rl*rng.uniform(.75, 1.15)]), rl*.72, t*.42, dens*.55, lung*1.1, larg*1.2, n, apre, buio=.5)
    if rami:
        c = rgb(.20, .165, .125); r0 = .045*R+.08; bz = H*.42
        Q.tubo(np.array([[x0, y0, 0], [x0+.1, y0, bz*.5], [x0, y0+.1, bz]]), [r0*1.5, r0, r0*.9], np.tile(c, (3, 1)), 9)
        for x, y, z, rl in B:
            m = np.array([x*.45+x0, y*.45+y0, mix(bz, z, .62)]); Q.tubo(np.array([[x0, y0, bz*.95], m, [x+x0, y+y0, z]]), [r0*.55, r0*.36, r0*.16], np.tile(c, (3, 1)), 6)
    return B

ALBERI = {  # tinta, tinta2 in lineare
    'albero_01': dict(R=5.0, H=11, tinta=rgb(.075, .150, .030), tinta2=rgb(.130, .210, .040)),
    'albero_02': dict(R=7.6, H=13, tinta=rgb(.100, .165, .036), tinta2=rgb(.170, .230, .050), forma='ombrello', passo=.22, lung=.22, larg=.08, dens=16.),
    'albero_03': dict(R=4.2, H=9, tinta=rgb(.050, .118, .032), tinta2=rgb(.085, .165, .042), passo=.40, lung=.34, larg=.13, n=6, dens=9.),
    'albero_04': dict(R=6.2, H=15, tinta=rgb(.140, .200, .040), tinta2=rgb(.235, .275, .060), passo=.27, buchi=.8),
    'albero_05': dict(R=7.2, H=16, tinta=rgb(.064, .130, .034), tinta2=rgb(.110, .180, .044), passo=.24),
    'albero_06': dict(R=4.8, H=10, tinta=rgb(.120, .210, .046), tinta2=rgb(.185, .275, .055), passo=.36, lung=.52, larg=.16, n=7, dens=5.5, apre=.3),
    'albero_07': dict(R=5.8, H=12, tinta=rgb(.088, .160, .050), tinta2=rgb(.140, .215, .070), forma='ombrello', passo=.27, buchi=.7, lung=.22, larg=.08, dens=16.),
    'albero_08': dict(R=6.8, H=14, tinta=rgb(.058, .138, .038), tinta2=rgb(.150, .228, .050), passo=.30, lung=.30, larg=.11, dens=11.),
}

def fai_albero(nome):
    M, Q = Maglia(), Maglia(); chioma(M, Q, caso(nome), **ALBERI[nome])
    return [M.oggetto('foglie', mat_foglia()), Q.oggetto('rami', mat_colore())]

# ---------------------------------------------------------------- piante basse
CESPUGLI = {
    'cespuglio_01': dict(R=1.45, H=1.7, tinta=rgb(.085, .165, .034), tinta2=rgb(.140, .220, .045), passo=.42, lung=.22, larg=.08, dens=22.),
    'cespuglio_02': dict(R=1.35, H=1.5, tinta=rgb(.060, .135, .036), tinta2=rgb(.095, .180, .045), passo=.48, lung=.30, larg=.11, dens=14.),
    'cespuglio_03': dict(R=1.0, H=1.0, tinta=rgb(.140, .210, .045), tinta2=rgb(.210, .265, .060), passo=.52, lung=.20, larg=.07, dens=26.),
    'cespuglio_04': dict(R=1.2, H=1.4, tinta=rgb(.115, .205, .046), tinta2=rgb(.170, .260, .052), passo=.40, lung=.52, larg=.18, dens=7., n=5, apre=.25),
    'cespuglio_05': dict(R=1.5, H=1.3, tinta=rgb(.170, .190, .060), tinta2=rgb(.250, .240, .085), passo=.40, lung=.18, larg=.06, dens=30.),
    'cespuglio_06': dict(R=.60, H=.8, tinta=rgb(.075, .155, .040), tinta2=rgb(.120, .200, .050), passo=.58, lung=.34, larg=.10, dens=16., n=6),
}

def fai_cespuglio(nome):
    M, Q = Maglia(), Maglia(); rng = caso(nome); p = CESPUGLI[nome]
    B = chioma(M, Q, rng, rami=False, cupola=.9, **p)
    if nome in ('cespuglio_01', 'cespuglio_05'):       # fioritura chiara e discreta
        for x, y, z, r in B:
            for _ in range(3):
                d = nrm(rng.normal(0, 1, 3)+SU*1.6); Q.sfera(np.array([x, y, z])+d*r*1.06, (.075,)*3, rgb(.62, .60, .46) if nome[-1] == '1' else rgb(.62, .48, .16), 5)
    return [M.oggetto('foglie', mat_foglia())]+([Q.oggetto('fiori', mat_colore())] if Q.v else [])

def spada(M, rng, c, asse, n, lung, larg, tinta, punta, apre0=1.25, apre1=-.15, piega=1.0, seg=6):
    """Rosetta di foglie lunghe e strette (pandano, erbe): n foglie a spirale, archi che ricadono."""
    K = np.arange(n); eta = K/max(n-1, 1); az = K*ORO+rng.normal(0, .12, n); el = apre0+(apre1-apre0)*eta**.8+rng.normal(0, .10, n)
    a = np.array([1., 0, 0]) if abs(asse[0]) < .8 else np.array([0, 1., 0]); X = nrm(np.cross(asse, a)); Y = np.cross(asse, X)
    o = X*np.cos(az)[:, None]+Y*np.sin(az)[:, None]; L = lung*rng.uniform(.78, 1.12, n)*(.72+.28*np.minimum(1, eta*2)); s = np.linspace(0, 1, seg)
    e = el[:, None]-piega*(.75+.5*rng.random((n, 1)))*s[None]**1.6
    D = o[:, None]*np.cos(e)[..., None]+asse*np.sin(e)[..., None]; P = c+o[:, None]*.06+np.cumsum(np.concatenate([D[:, :1]*0, (D[:, 1:]+D[:, :-1])/2], 1), 1)*(L/(seg-1))[:, None, None]
    lato = nrm(np.cross(D, asse)); W = lato*(larg*(1-s**2.2*.92)*(.7+.6*np.minimum(1, s*3)))[None, :, None]
    b = rng.uniform(.80, 1.20, (n, 1, 1)); t = s[None, :, None]; C = mix(mix(tinta*.55, tinta, np.minimum(1, t*2.5)), punta, np.clip(t*1.5-.55, 0, 1))*b
    N = nrm(np.cross(D[:, 1], lato[:, 1])); N = N*np.sign((N*asse).sum(1, keepdims=True)+1e-6)
    M.strisce(P, W, C, N*.4)

PANDANI = {'pandano_01': dict(teste=5, R=1.55, H=4.2, L=1.35, tinta=rgb(.115, .190, .055)),
           'pandano_02': dict(teste=3, R=1.05, H=3.4, L=1.50, tinta=rgb(.150, .215, .050)),
           'pandano_03': dict(teste=7, R=1.95, H=5.0, L=1.25, tinta=rgb(.085, .165, .060))}

def fai_pandano(nome):
    M, Q = Maglia(), Maglia(); rng = caso(nome); p = PANDANI[nome]; f0 = rng.uniform(0, 6.28); leg = rgb(.33, .28, .21); m = p['teste']
    for i in range(m):
        centro = i == 0 and m > 3; a = f0+i*2*math.pi/(m-(m > 3))+rng.normal(0, .2); q = 0 if centro else p['R']*rng.uniform(.85, 1.1)
        c = np.array([math.cos(a)*q, math.sin(a)*q, p['H']*(1. if centro else rng.uniform(.66, .88))]); asse = nrm(np.array([math.cos(a)*q*.32, math.sin(a)*q*.32, 1.]))
        t = p['tinta']*rng.uniform(.85, 1.2); spada(M, rng, c, asse, 40, p['L']*rng.uniform(.9, 1.1), .078, t, mix(t, rgb(.34, .33, .12), .55), piega=1.15)
        spada(M, rng, c-asse*.3, asse, 10, p['L']*.95, .055, rgb(.30, .225, .115), rgb(.40, .31, .16), apre0=-.1, apre1=-.7, piega=.7)      # foglie secche sotto
        Q.tubo(np.array([[0, 0, .4], c*np.array([.35, .35, 0])+SU*c[2]*.5, c]), [.14, .11, .09], np.tile(leg, (3, 1)), 7)
        if rng.random() < .5: Q.sfera(c+asse*.12+np.array([math.cos(a+1), math.sin(a+1), 0])*.35, (.17, .17, .2), rgb(.34, .27, .07), 7)
    for i in range(9):                                 # radici a trampolo
        a = i*.7+rng.normal(0, .15); r = rng.uniform(.5, .95); Q.tubo(np.array([[0, 0, 1.3], [math.cos(a)*r*.6, math.sin(a)*r*.6, .8], [math.cos(a)*r, math.sin(a)*r, 0]]), [.05, .045, .04], np.tile(leg*.8, (3, 1)), 5)
    return [M.oggetto('foglie', mat_foglia(.18, .4, .45)), Q.oggetto('legno', mat_colore())]

KUNAI = {'kunai_01': (1.7, 13, rgb(.300, .310, .080)), 'kunai_02': (1.2, 8, rgb(.370, .335, .105)), 'kunai_03': (1.55, 17, rgb(.260, .300, .074))}

def fai_kunai(nome):
    M = Maglia(); rng = caso(nome); R, n, t = KUNAI[nome]
    g = rng.uniform(0, 3.14); f = rng.uniform(0, 6.28, 2)
    for i in range(n):
        a = i*ORO+rng.normal(0, .25); q = R*math.sqrt((i+.5)/n)*(1+.22*math.sin(2*a+f[0])+.16*math.sin(3*a+f[1]))*rng.uniform(.75, 1.1)*.85; c = np.array([math.cos(a)*q, math.sin(a)*q, 0])
        k = mix(t, rgb(.430, .350, .140), np.clip(rng.normal(.22, .3), 0, .9))*rng.uniform(.78, 1.30); v = rng.uniform(.65, 1.25); asse = nrm(np.array([.55+c[0]*.10, -.34+c[1]*.10, 1.])+rng.normal(0, .16, 3)*np.array([1, 1, 0]))
        spada(M, rng, c, asse, int(rng.integers(34, 56)), 1.55*v, .046, k, mix(k*1.45, rgb(.58, .49, .21), .55), apre0=1.5, apre1=.55, piega=1.25, seg=6)
    return [M.oggetto('erba', mat_foglia(.3, .5, .3))]

MANGROVIE = {'mangrovia_01': dict(R=3.6, H=4.2, tinta=rgb(.095, .175, .038), tinta2=rgb(.150, .225, .048)), 'mangrovia_02': dict(R=4.2, H=5.0, tinta=rgb(.070, .150, .036), tinta2=rgb(.125, .205, .044)),
             'mangrovia_03': dict(R=2.9, H=3.4, tinta=rgb(.125, .195, .042), tinta2=rgb(.185, .245, .052)), 'mangrovia_04': dict(R=4.1, H=4.6, tinta=rgb(.080, .160, .045), tinta2=rgb(.135, .215, .050))}

def fai_mangrovia(nome):
    M, Q = Maglia(), Maglia(); rng = caso(nome); p = MANGROVIE[nome]; R = p['R']; H = p['H']
    chioma(M, Q, rng, passo=.27, buchi=2.2, lung=.26, larg=.105, dens=13., cupola=.45, **p); leg = rgb(.215, .175, .125)
    for i in range(int(16+R*5)):                       # radici ad arco che escono dalla chioma ed entrano in acqua
        a = i*ORO+rng.normal(0, .1); r1 = R*rng.uniform(.80, 1.22); r0 = R*rng.uniform(.05, .45); t = np.linspace(0, 1, 9); h = H*rng.uniform(.28, .45)
        r = r0+(r1-r0)*t; w = a+rng.normal(0, .25)*t; P = np.stack([r*np.cos(w), r*np.sin(w), h*np.maximum(0, 1-t**2.2)-.25*t**6], -1)
        Q.tubo(P, .085-.030*t, leg*rng.uniform(.8, 1.25)*np.where(P[:, 2:3] < .25, .45, 1.), 6)
        if rng.random() < .6:
            j = 5; b = w[j]+rng.choice([-1, 1])*.5; e = P[j]+np.array([math.cos(b), math.sin(b), 0])*R*.22; Q.tubo(np.array([P[j], mix(P[j], e, .6)+SU*.05, e*np.array([1, 1, 0])-SU*.2]), [.055, .05, .04], np.array([leg, leg, leg*.4]), 5)
    return [M.oggetto('foglie', mat_foglia(.22, .55, .25)), Q.oggetto('radici', mat_colore(.6, .4))]

# ---------------------------------------------------------------- rocce, scogli, coralli
_T3 = None
def rumore(p, scala, ott=4, seme=0, guadagno=.5):
    """Rumore 3D a ottave sui punti p (N,3), circa -1..1."""
    global _T3
    from scipy.ndimage import map_coordinates, spline_filter
    if _T3 is None: _T3 = spline_filter(np.random.default_rng(7).uniform(-1, 1, (32, 32, 32)), mode='grid-wrap')
    r = 0; a = 1.; t = 0
    for i in range(ott): r = r+a*map_coordinates(_T3, (p*scala*2**i+seme*7.31+i*5.17).T, order=3, mode='grid-wrap', prefilter=False); t += a; a *= guadagno
    return r/t*1.7

_SF = {}
def sfera_quad(n):
    """Sfera a facce quadre (cubo gonfiato) con vertici uniti."""
    if n not in _SF:
        g = np.tan(np.linspace(-1, 1, n)*math.pi/4); U, V = np.meshgrid(g, g, indexing='ij'); O = np.ones_like(U); D = []
        for i in range(3):
            for s in (1, -1):
                P = np.zeros((n, n, 3)); P[..., i] = s; P[..., (i+1) % 3] = U; P[..., (i+2) % 3] = V*s; D.append(P)
        D = nrm(np.stack(D)).reshape(-1, 3); k = np.arange(6*n*n).reshape(6, n, n)
        F = np.stack([k[:, :-1, :-1], k[:, 1:, :-1], k[:, 1:, 1:], k[:, :-1, 1:]], -1).reshape(-1, 4)
        _, pr, inv = np.unique(np.round(D*1e5).astype(int), axis=0, return_index=True, return_inverse=True); V = D[pr]; F = inv.ravel()[F]
        g = (np.cross(V[F[:, 2]]-V[F[:, 0]], V[F[:, 3]]-V[F[:, 1]])*V[F[:, 0]]).sum(1) < 0; F[g] = F[g][:, ::-1]; _SF[n] = (V, F)
    return _SF[n]

def masso(rng, c, dim, n=64, tagli=16, spigolo=16, ruvido=.075, affonda=.30, gira=None, onda=.11, crepe=.10):
    """Masso: poliedro da piani casuali con spigoli smussati, piu' rumore. Ritorna V, F, cavita'."""
    D, F = sfera_quad(n); N = nrm(rng.normal(0, 1, (tagli, 3))); h = rng.uniform(.72, 1.05, tagli)
    r = np.sum(np.maximum(D@N.T/h, 0)**spigolo, 1)**(-1/spigolo); r = np.minimum(r, 1.25); s = int(rng.integers(1000))
    b = rumore(D*r[:, None], 1.3, 3, s); f = rumore(D*r[:, None], 4.5, 4, s+1, .6); cr = 1-np.abs(rumore(D*r[:, None], 1.7, 2, s+2)); cre = np.clip((cr-.93)/.07, 0, 1)   # crepe
    r = r*(1+onda*b+ruvido*f-crepe*cre); a = rng.uniform(0, 6.28) if gira is None else gira; ca, sa = math.cos(a), math.sin(a)
    V = D*r[:, None]*np.asarray(dim)/2; V = np.stack([V[:, 0]*ca-V[:, 1]*sa, V[:, 0]*sa+V[:, 1]*ca, V[:, 2]], -1); V[:, 2] += dim[2]*(.5-affonda)
    return V+np.asarray(c), F, np.clip(.5+f*.9-cre*.8, 0, 1.3)

def normali(V, F):
    n = np.cross(V[F[:, 2]]-V[F[:, 0]], V[F[:, 3]]-V[F[:, 1]]); N = np.zeros_like(V)
    for i in range(4): np.add.at(N, F[:, i], n)
    return nrm(N)

def taglia_sotto(V, F, z): return F[(V[F][:, :, 2] > z).any(1)]

GRIGIO = dict(c=rgb(.225, .220, .205), ch=rgb(.370, .360, .330), sc=rgb(.085, .086, .090))
def colore_roccia(V, F, cav, rng, tav=GRIGIO, muschio=0.):
    s = int(rng.integers(500)); a = np.clip(.5+.75*rumore(V, .45, 4, s), 0, 1)[:, None]; b = np.clip(.5+.9*rumore(V, 2.6, 3, s+3), 0, 1)[:, None]; k = cav[:, None]
    C = mix(tav['c'], tav['ch'], a*.55+b*.45); C = mix(tav['sc'], C, np.clip(k*1.25, 0, 1))
    C = C*(.94+.12*np.clip(rumore(V, 6, 2, s+5), -1, 1))[:, None]; N = normali(V, F)
    if muschio:
        q = np.clip((rumore(V, .8, 4, s+9)+N[:, 2]*.55-.75+muschio)*3.2, 0, 1)[:, None]; C = mix(C, mix(rgb(.088, .098, .032), rgb(.170, .168, .058), b), q*.8)
    return C, N

ROCCE = {'roccia_01': [((0, 0), (5.2, 4.3, 3.4))], 'roccia_02': [((-.5, .3), (3.6, 3.0, 2.6)), ((1.6, -.9), (2.0, 1.7, 1.3)), ((.5, -1.9), (1.1, .9, .7))],
         'roccia_03': [((0, 0), (2.4, 2.0, 1.5)), ((1.5, .4), (.9, .8, .6))], 'roccia_04': [((-1.3, .6), (5.4, 4.2, 4.2)), ((2.3, -1.0), (3.6, 3.0, 2.4)), ((.2, -2.7), (1.9, 1.5, 1.1)), ((3.2, 1.6), (1.2, 1.0, .8))],
         'roccia_05': [((0, .5), (3.2, 2.2, 1.7)), ((-1.8, -.6), (1.6, 1.4, 1.1)), ((1.5, -1.1), (1.5, 1.2, .9)), ((-.2, -1.6), (.9, .8, .5)), ((2.4, .5), (.8, .7, .5))], 'roccia_06': [((-1.4, .5), (5.2, 4.4, 2.7)), ((1.9, -.3), (4.4, 3.6, 2.2)), ((3.4, -2.3), (1.6, 1.3, .9)), ((-2.6, -2.3), (1.3, 1.1, .8)), ((.4, 2.9), (1.1, .9, .6))]}

def ciuffi(M, rng, punti, L=.5, n=12, tinta=rgb(.17, .215, .055)):
    for p in punti: k = tinta*rng.uniform(.8, 1.2); spada(M, rng, p, nrm(SU+rng.normal(0, .2, 3)), n, L*rng.uniform(.7, 1.2), .035, k, mix(k, rgb(.42, .37, .16), .5), apre0=1.4, apre1=.1, piega=1., seg=4)

def fai_roccia(nome):
    rng = caso(nome+dict(roccia_04='c', roccia_05='d', roccia_06='b').get(nome, '')); O = []; m = mat_colore(.88, .25, 5., .16, .35); neve = 'neve' in nome
    for (x, y), d in (NEVI if neve else ROCCE)[nome]:
        n = 84 if d[0] > 3 else 48; g2 = copy.deepcopy(rng); V, F, k = masso(rng, (x, y, 0), d, n)
        C, N = colore_roccia(V, F, k, rng, dict(c=rgb(.105, .108, .115), ch=rgb(.185, .188, .195), sc=rgb(.040, .042, .048)) if neve else GRIGIO, 0. if neve else (.42 if nome in ('roccia_02', 'roccia_04', 'roccia_06') else .15))
        if neve:                                      # neve in cima e sulle spalle, spinta dal vento verso un lato
            L = masso(g2, (x, y, 0), d, n, spigolo=9, ruvido=.012, onda=.09, crepe=0)[0]; NL = normali(L, F)
            q = np.clip((NL[:, 2]+.16*NL[:, 0]-.12*NL[:, 1]+rumore(V, .8, 3, 3)*.22-.66)*5, 0, 1); q = q*np.clip((L[:, 2]-.25)*3, 0, 1); q = (q*q*(3-2*q))[:, None]
            V = mix(V, L*np.array([1.02, 1.02, 1])+SU*.16, q); C = mix(C, rgb(.70, .72, .74)*(1+.04*rumore(V, 1.5, 3, 8))[:, None], np.clip(q*1.6, 0, 1))
        F = taglia_sotto(V, F, -.12); O.append(maglia_bl('masso', V, F, C, m))
    return O

NEVI = {'roccia_neve_01': [((0, 0), (5.0, 4.0, 3.4)), ((2.6, -1.5), (1.5, 1.2, .9))], 'roccia_neve_02': [((-.8, .4), (3.4, 2.8, 2.4)), ((1.5, -.6), (2.4, 2.0, 1.7)), ((-.2, -1.8), (1.2, 1.0, .8))],
        'roccia_neve_03': [((0, 0), (7.2, 5.2, 4.4)), ((3.4, -2.2), (2.2, 1.8, 1.4)), ((-3.2, -2.2), (1.5, 1.2, .9))], 'roccia_neve_04': [((0, 0), (2.6, 2.1, 1.6)), ((-1.6, -.8), (1.2, 1.0, .8)), ((1.3, -1.2), (.9, .8, .6))]}

SCOGLI = {'scoglio_01': dict(L=8, l=6, n=5, h=2.6), 'scoglio_02': dict(L=13, l=8, n=9, h=3.6, erba=1), 'scoglio_03': dict(L=6.5, l=4.4, n=4, h=1.7), 'scoglio_04': dict(s='b', L=14, l=8.5, n=13, h=4.4, erba=1), 'scoglio_05': dict(L=11, l=5, n=8, h=2.2)}

def fai_scoglio(nome):
    rng = caso(nome); p = SCOGLI[nome]; rng = caso(nome+p.get('s', '')); O = []; T = Maglia(); m = mat_colore(.62, .45, 3.5, .15, .4); dir0 = rng.uniform(0, 3.14); ca, sa = math.cos(dir0), math.sin(dir0)
    pezzi = [(0, 0, 1.02, .20), (.25, -.1, .80, .34), (0, 0, .58, 1.)]+[(math.cos(i*ORO)*.62*rng.uniform(.65, 1.05), math.sin(i*ORO)*.62*rng.uniform(.65, 1.05), rng.uniform(.26, .46), rng.uniform(.35, .75)) for i in range(p['n'])]
    for i in range(p['n']+3): a = rng.uniform(0, 6.28); pezzi.append((math.cos(a)*.98, math.sin(a)*.98, rng.uniform(.09, .17), .28))
    for u, v, g, h in pezzi:
        x, y = u*p['L']/2, v*p['l']/2; x, y = x*ca-y*sa, x*sa+y*ca; g1 = g*p['L']; g2 = g*(p['l']*.55+p['L']*.45)
        V, F, k = masso(rng, (x, y, -.15), (g1, g2, p['h']*h*1.7), 110 if g > .5 else 60, 22 if g > .5 else 16, 8 if g > .7 else 14, .095, .42, dir0+rng.normal(0, .5), .30 if g > .7 else .12)
        C, N = colore_roccia(V, F, k, rng, dict(c=rgb(.170, .158, .132), ch=rgb(.315, .295, .245), sc=rgb(.060, .057, .054)))
        z = V[:, 2]+rumore(V, .5, 3, 4)*.28; b = np.clip((z-.40)/(.35+.22*p['h']), 0, 1)[:, None]; al = np.clip(1-np.abs(z-.70)/.35, 0, 1)[:, None]
        C = mix(C*rgb(.24, .235, .22), C, b**1.3); C = mix(C, rgb(.095, .092, .040), al*.55)                      # base bagnata e fascia d'alghe
        gu = np.clip((rumore(V, 1.3, 4, 12)+N[:, 2]*.5+V[:, 2]/p['h']*.5-1.05)*4, 0, 1)[:, None]; C = mix(C, rgb(.44, .425, .375), gu*.5)
        if p.get('erba') and g > .3: e = np.clip((rumore(V, .55, 3, 21)+N[:, 2]*.8+V[:, 2]/p['h']*.9-1.42)*3.5, 0, 1)*np.clip((z-.7)*2, 0, 1); C = mix(C, rgb(.120, .150, .048), e[:, None]*.9)
        F = taglia_sotto(V, F, -.10); O.append(maglia_bl('scoglio', V, F, C, m))
        if p.get('erba') and g > .3:
            j = np.where((e > .75) & (z > .9))[0]
            if len(j): ciuffi(T, rng, V[rng.choice(j, min(len(j), int(g*150)))], .55, 11)
    return O+([T.oggetto('erba', mat_foglia())] if T.v else [])

# ---------------------------------------------------------------- legni
def tubo_legno(M, rng, P, r0, r1, c1, c2, lati=14, spacca=0.):
    """Tronco nodoso con venature; spacca>0 finisce a schegge."""
    P = np.asarray(P, float); S = 40; t = np.linspace(0, 1, S); u = np.linspace(0, 1, len(P))
    from scipy.interpolate import PchipInterpolator
    A = PchipInterpolator(u, P, axis=0)(t); T = nrm(np.gradient(A, axis=0)); a = np.array([1., 0, 0]) if abs(T[0][0]) < .8 else np.array([0, 1., 0])
    X = nrm(np.cross(T, a)); Y = np.cross(T, X); w = np.linspace(0, 6.2832, lati, endpoint=False); s = rng.uniform(0, 20)
    r = (r0+(r1-r0)*t)[:, None]*(1+.13*np.sin(3*w+s)[None]+.09*np.sin(t*23+s)[:, None]*np.cos(w+s)[None]+rng.normal(0, .035, (S, lati)))
    O = X[:, None]*np.cos(w)[None, :, None]+Y[:, None]*np.sin(w)[None, :, None]; Q = A[:, None]+O*r[..., None]
    if spacca: g = np.clip((t-.86)/.14, 0, 1)[:, None]; Q = Q+T[:, None]*(g*rng.uniform(-.2, 1.1, lati)[None]*spacca)[..., None]-O*(g*r*.45)[..., None]
    v = np.clip(.5+.5*np.sin(w*5+s)[None]*.6+rng.normal(0, .22, (1, lati))+rng.normal(0, .10, (S, lati)), 0, 1)[..., None]
    M.griglia(Q[None], mix(c1, c2, v)[None], O[None], chiusa=True); return A

def ramifica(M, rng, p, d, L, r, liv, c1, c2, giu=.0):
    q = [p]; e = d
    for _ in range(4): e = nrm(e+rng.normal(0, .20, 3)-SU*giu); q.append(q[-1]+e*L/4)
    A = tubo_legno(M, rng, q, r, r*(.45 if liv else .25), c1, c2, 7)
    if liv:
        for k in range(int(rng.integers(2, 4))):
            i = int(rng.integers(14, 38)); ramifica(M, rng, A[i], nrm(e+rng.normal(0, .75, 3)), L*rng.uniform(.4, .62), r*.5, liv-1, c1, c2, giu)

TRONCHI = {'tronco_01': (7.5, .34, 25, 1), 'tronco_02': (5.2, .27, 118, 0), 'tronco_03': (9.5, .42, 160, 1)}
def fai_tronco(nome):
    M = Maglia(); rng = caso(nome); L, r, g, ceppo = TRONCHI[nome]; a = math.radians(g); d = np.array([math.cos(a), math.sin(a), 0]); n = np.array([-d[1], d[0], 0]); c1, c2 = rgb(.215, .190, .155), rgb(.480, .440, .370)
    b = rng.uniform(-.35, .35); P = [d*(u-.5)*L+n*b*math.sin(u*3.14)*1.4+SU*(r*.8) for u in (0, .3, .65, 1)]
    A = tubo_legno(M, rng, P, r*1.15, r*.62, c1, c2, 16, .5)
    if ceppo:                                         # zolla di radici a un capo
        for i in range(11): w = i*.62+rng.normal(0, .2); ramifica(M, rng, A[1]-d*.1, nrm(-d*rng.uniform(.15, .8)+n*math.cos(w)+SU*abs(math.sin(w))*.8), rng.uniform(.8, 1.6), r*.36, 1, c1, c2, .10)
    for i in range(4): j = int(rng.integers(14, 36)); ramifica(M, rng, A[j], nrm(d*.6+n*rng.choice([-1, 1])*.9+SU*rng.uniform(.0, .5)), rng.uniform(.7, 1.9), r*.33, int(i < 2), c1, c2, .08)
    for i in range(3): w = rng.uniform(0, 3.14); q = np.array([rng.normal(0, L*.20), rng.normal(0, .55), .06]); e = np.array([math.cos(w), math.sin(w), 0]); tubo_legno(M, rng, [q, q+e*.5, q+e*rng.uniform(.8, 1.4)], .07, .04, c1, c2, 6)
    return [M.oggetto('legno', mat_colore(.9, .15, 7., .18))]

SECCHI = {'albero_secco_01': (6.5, .38, -35, .42), 'albero_secco_02': (4.6, .46, 110, .22), 'albero_secco_03': (7.5, .34, 215, .55)}
def fai_secco(nome):
    M = Maglia(); rng = caso(nome); H, r, g, inc = SECCHI[nome]; a = math.radians(g); d = np.array([math.cos(a), math.sin(a), 0]); c1, c2 = rgb(.060, .055, .052), rgb(.255, .225, .190)
    P = [np.zeros(3), d*H*inc*.2+SU*H*.35, d*H*inc*.6+SU*H*.72, d*H*inc+SU*H]
    A = tubo_legno(M, rng, P, r*1.25, r*.66, c1, c2, 16, .95)
    for i in range(9): w = i*.7+rng.normal(0, .15); ramifica(M, rng, SU*.22, nrm(np.array([math.cos(w), math.sin(w), -.10])), rng.uniform(.7, 1.25), r*.45, 0, c1, c2*.8, .10)   # radici
    for i in range(6): j = int(rng.integers(12, 34)); w = a+i*2.4+rng.normal(0, .3); ramifica(M, rng, A[j], nrm(np.array([math.cos(w), math.sin(w), rng.uniform(.25, .8)])), H*rng.uniform(.24, .44), r*.36, 2, c1, c2, .02)
    w = a+math.radians(rng.uniform(60, 130)); e = np.array([math.cos(w), math.sin(w), 0]); q = e*rng.uniform(.8, 1.3)+SU*r*.7      # cima spezzata a terra
    B = tubo_legno(M, rng, [q, q+e*H*.25, q+e*H*.52+rng.normal(0, .3, 3)*np.array([1, 1, 0])], r*.72, r*.34, c1, c2, 12, .5)
    for i in range(5): j = int(rng.integers(12, 38)); v = w+rng.choice([-1, 1])*rng.uniform(.5, 1.1); ramifica(M, rng, B[j], nrm(np.array([math.cos(v), math.sin(v), rng.uniform(0, .4)])), H*rng.uniform(.16, .28), r*.26, 1, c1, c2, .10)
    for i in range(16): w = rng.uniform(0, 6.28); q = np.array([rng.normal(0, 1.3), rng.normal(0, 1.3), .05]); e = np.array([math.cos(w), math.sin(w), 0])*rng.uniform(.2, .6); M.tubo(np.array([q, q+e]), [.05, .03], np.tile(c2*rng.uniform(.8, 1.7), (2, 1)), 4)   # schegge
    return [M.oggetto('legno', mat_colore(.92, .12, 6., .22))]

# ---------------------------------------------------------------- tessere ripetibili 128 x 128 m
LATO = 128.; MARG = 6.                                 # lato della tessera e margine di resa (metri)

def copia(objs, x, y, z=0., gira=0., scala=1.):
    """Copie leggere (stessa maglia) ripetute oltre i bordi: la tessera si ripete perfettamente."""
    import bpy
    for ix in (-1, 0, 1):
        for iy in (-1, 0, 1):
            X, Y = x+ix*LATO, y+iy*LATO
            if not (-LATO/2-42 < X < LATO/2+28 and -LATO/2-28 < Y < LATO/2+48): continue     # margine per le ombre portate
            for o in objs:
                c = bpy.data.objects.new(o.name, o.data); c.location = (X, Y, z); c.rotation_euler = (0, 0, gira); c.scale = (scala,)*3; bpy.context.scene.collection.objects.link(c)

def cuci(B, m):
    """Toglie il margine m fondendolo sul lato opposto: niente giunta, nemmeno nel rumore."""
    B = B.astype(float); n = B.shape[0]-2*m; a = (np.arange(m)/m)[:, None, None]
    if B.ndim == 2: B = B[..., None]
    for _ in range(2):
        T = B[m:m+n].copy(); T[:m] = B[m:2*m]*a+B[m+n:]*(1-a); B = T.transpose(1, 0, 2)
    return B.squeeze()

def rendi_tessera(nome, hmax, campioni, sfuma=.8, luce=1.):
    """Rende colore e altezza (Z 0..hmax metri -> 0..255) della scena corrente."""
    import bpy, comune
    os.makedirs(USCITA, exist_ok=True); s = bpy.context.scene; W = LATO+2*MARG; m = int(MARG*8); t = f'{BASE}/tmp_natura/'
    os.makedirs(t, exist_ok=True); s.render.film_transparent = False
    comune._render(t+nome+'_c.png', 0, 0, W, W, 8, campioni)
    C = cuci(np.asarray(Image.open(t+nome+'_c.png').convert('RGB')), m)*luce; Image.fromarray(np.clip(C+.5, 0, 255).astype('uint8')).save(f'{USCITA}/{nome}.png')
    mt = bpy.data.materials.new('quota'); mt.use_nodes = True; N = mt.node_tree.nodes; L = mt.node_tree.links; N.clear()
    g = N.new('ShaderNodeNewGeometry'); x = N.new('ShaderNodeSeparateXYZ'); d = N.new('ShaderNodeMath'); d.operation = 'DIVIDE'; d.inputs[1].default_value = hmax; e = N.new('ShaderNodeEmission'); o = N.new('ShaderNodeOutputMaterial')
    L.new(g.outputs['Position'], x.inputs[0]); L.new(x.outputs[2], d.inputs[0]); L.new(d.outputs[0], e.inputs[0]); L.new(e.outputs[0], o.inputs[0])
    bpy.context.view_layer.material_override = mt; s.view_settings.view_transform = 'Raw'; s.cycles.use_denoising = False; s.cycles.max_bounces = 0; s.render.image_settings.color_depth = '16'
    comune._render(t+nome+'_h.png', 0, 0, W, W, 8, 24)
    b = bpy.data.images.load(t+nome+'_h.png'); b.colorspace_settings.name = 'Non-Color'; w, h = b.size; H = np.zeros(w*h*4, 'f'); b.pixels.foreach_get(H)
    from scipy.ndimage import gaussian_filter, grey_closing
    H = gaussian_filter(grey_closing(H.reshape(h, w, 4)[::-1, :, 0]*255, 7), sfuma)
    H = cuci(H, m); Image.fromarray(np.clip(H+.5, 0, 255).astype('uint8')).save(f'{USCITA}/{nome}_h.png')
    json.dump(dict(nome=nome, w=LATO*2, h=LATO*2, alt=round(hmax*2, 1), tessera=True), open(f'{USCITA}/{nome}.json', 'w'))
    print('TESSERA', nome, 'quota 0-255 =', 0, '-', hmax, 'm; effettivi', H.min()/255*hmax, H.max()/255*hmax, flush=True)

def sparsi(rng, B, n, raggi, stretta, prove=6000):
    """Aggiunge a B fino a n cerchi (x, y, r, tipo) con distanza toroidale minima stretta*(r1+r2)."""
    k = 0
    for _ in range(prove):
        if k >= n: break
        t = int(rng.integers(len(raggi))); r = raggi[t]; x, y = rng.uniform(-LATO/2, LATO/2, 2)
        if B:
            A = np.array([b[:3] for b in B]); d = np.abs(A[:, :2]-(x, y)); d = np.minimum(d, LATO-d)
            if (np.hypot(d[:, 0], d[:, 1]) < stretta*(A[:, 2]+r)).any(): continue
        B.append((x, y, r, t)); k += 1; yield x, y, t

def fai_giungla(nome):
    import bpy
    rng = caso(nome); fo, co = mat_foglia(), mat_colore(); via = bpy.data.collections.new('modelli')
    def modello(n, f):
        M, Q = Maglia(), Maglia(); f(M, Q); o = [M.oggetto(n, fo)]
        if Q.v: o.append(Q.oggetto(n+'_l', co))
        for x in o: bpy.context.scene.collection.objects.unlink(x)
        return o
    V = list(ALBERI.values())
    def albero(i, R, H, **k):
        p = {**V[i % 8], **k}; p.update(R=R, H=H, rami=False); p.pop('buchi', 0); p['passo'] = p.get('passo', .32)*V[i % 8]['R']/R*(.6+.4*R/V[i % 8]['R'])
        return modello(f'c{i}_{R}', lambda M, Q: chioma(M, Q, rng, **p))
    alti = [(9.0, albero(4, 9.0, 27)), (8.2, albero(3, 8.2, 25)), (7.6, albero(7, 7.6, 24))]
    medi = [(R, albero(i, R, H)) for i, R, H in ((0, 6.2, 19), (1, 7.0, 18), (2, 5.4, 17), (4, 6.8, 20), (5, 5.6, 17.5), (6, 6.0, 18.5), (7, 6.4, 19.5), (0, 5.0, 16.5), (3, 5.8, 20))]
    bassi = [(R, albero(i, R, H)) for i, R, H in ((0, 3.8, 14), (2, 3.4, 13), (5, 3.6, 13.5), (7, 3.9, 14.5), (1, 3.5, 12.5))]
    palme = [(3.5, modello(n, lambda M, Q, n=n: palma(M, Q, rng, **{**PALME[n], 'h': h, 'inc': .5, 'L': 4.6}))) for n, h in (('palma_01', 19), ('palma_03', 18), ('palma_08', 20))]
    sotto = [(2.4, albero(i, 2.4, h)) for i, h in ((2, 7.5), (0, 8.5), (5, 7))]
    B = []; conta = []
    for gruppo, n, stretta in ((alti, 7, 1.6), (palme, 11, .95), (medi, 90, .80), (bassi, 200, .74), (sotto, 400, .62)):
        k = 0
        for x, y, t in sparsi(rng, B, n, [r for r, _ in gruppo], stretta):
            copia(gruppo[t][1], x, y, rng.uniform(-1.2, 1.0), rng.uniform(0, 6.28), rng.uniform(.93, 1.08)); k += 1
        conta.append(k)
    print('chiome', conta, flush=True)
    G = Maglia(); g = np.linspace(-150, 150, 2); X, Y = np.meshgrid(g, g, indexing='ij'); G.griglia(np.stack([X, Y, X*0+2.5], -1)[None], rgb(.018, .030, .012), np.array([0, 0, 1.])); G.oggetto('sottobosco', co)
    rendi_tessera(nome, 27., min(CAMP, 40), luce=1.14)

# ---------------------------------------------------------------- coralli
CORALLI = [rgb(.300, .225, .095), rgb(.185, .190, .075), rgb(.275, .195, .140), rgb(.200, .168, .145), rgb(.140, .178, .085), rgb(.370, .320, .200)]   # ocra, oliva, rosato, malva, verde, crema

def cor_massiccio(rng, dim, col, n=44):
    """Corallo a cupola, gibboso (porites, corallo cervello)."""
    V, F, k = masso(rng, (0, 0, 0), dim, n, 26, 5, .11, .34); g = np.clip(.5+rumore(V, 3.2/max(dim[0], 1)+1.2, 3, 5), 0, 1)[:, None]; z = np.clip(V[:, 2:3]/dim[2]*1.6, 0, 1)
    return V, taglia_sotto(V, F, -.05), col*(.45+.75*z)*(.68+.62*g)*np.clip(k[:, None]*.9+.4, .4, 1.2)

def cor_ramoso(M, rng, c, r, col, h=.5):
    """Cespo di rametti con punte chiare (acropora)."""
    k = int(60*r*r+14); q = r*np.sqrt(rng.random(k)); f = rng.uniform(0, 6.28, k); u = q/r; P = np.stack([q*np.cos(f), q*np.sin(f), h*(1-u**2*.8)], -1)
    N = nrm(np.stack([np.cos(f)*u*.9, np.sin(f)*u*.9, 1-.4*u], -1)); K = 5
    for j in range(K):
        d = nrm(N+rng.normal(0, .42, N.shape)); l = rng.uniform(.13, .28, (k, 1)); w = nrm(np.cross(d, nrm(rng.normal(0, 1, d.shape))))*.035; b = rng.uniform(.8, 1.2, (k, 1))
        M.strisce(c+np.stack([P-d*.1, P+d*l*.6, P+d*l], 1), np.stack([w, w*1.1, w*.6], 1), np.stack([col*.40*b, col*1.0*b, mix(col, rgb(.60, .54, .42), .55)*b], 1), N*.8)
    t = np.linspace(0, 6.2832, 14, endpoint=False); s = np.linspace(0.02, 1, 5)[:, None]; e = s*r*(1+.08*np.sin(3*t+c[0]))
    M.griglia((c+np.stack([e*np.cos(t), e*np.sin(t), h*(1-s**2*.9)*np.ones_like(t)*.86], -1))[None], col*.32, np.array([0, 0, 1.]), chiusa=True)

def cor_tavola(M, rng, c, r, col, h=.5):
    """Corallo a tavola: disco irregolare a raggi con orlo chiaro, sollevato sul suo gambo."""
    t = np.linspace(0, 6.2832, 40, endpoint=False); s = np.linspace(.03, 1, 9)[:, None]; o = r*(1+.09*np.sin(2*t+rng.uniform(0, 6))+.06*np.sin(5*t+rng.uniform(0, 6))+rng.normal(0, .025, 40)); e = s*o
    z = h+.10*r*s**2+.025*np.sin(t*20)*s+rng.normal(0, .012, (9, 40)); C = mix(col*.45, col*.95, s)[:, None]*(1+.16*np.sin(t*20)[None]*s+rng.normal(0, .16, (9, 40)))[..., None]
    C = np.where((s > .93)[..., None], mix(C, rgb(.52, .47, .35), .55), C)
    P = c+np.stack([e*np.cos(t), e*np.sin(t), z], -1); M.griglia(P[None], C[None], nrm(np.stack([-.25*s*np.cos(t), -.25*s*np.sin(t), np.ones((9, 40))], -1))[None]*.8, chiusa=True)
    M.tubo(np.array([c-SU*.2, c+SU*h]), [r*.22, r*.3], np.tile(col*.4, (2, 1)), 8)

TESTE = {'testa_corallo_01': (5.0, 4.2, 1.7, 26), 'testa_corallo_02': (8.6, 6.6, 2.3, 60), 'testa_corallo_03': (4.2, 3.4, 1.4, 17), 'testa_corallo_04': (10.0, 6.0, 2.0, 66)}

def testa(rng, a, b, h, n, mat, mat2):
    """Testa di corallo: zoccolo di roccia corallina coperto di colonie. Ritorna gli oggetti."""
    V, F, k = masso(rng, (0, 0, 0), (a, b, h*1.5), 90, 30, 6, .13, .45, 0.); g = np.clip(.5+rumore(V, .7, 4, 3), 0, 1)[:, None]
    O = [maglia_bl('zoccolo', V, taglia_sotto(V, F, -.05), mix(rgb(.105, .098, .060), rgb(.250, .205, .125), g)*np.clip(k[:, None], .35, 1.1), mat)]; M = Maglia(); from scipy.spatial import cKDTree
    su = np.where(V[:, 2] > .12)[0]; A = cKDTree(V[su, :2]); pal = rng.permutation(6)[:4]; posti = []
    for i in range(n*3):
        if len(posti) >= n: break
        q = math.sqrt(rng.random())*1.04; f = rng.uniform(0, 6.28); x, y = q*math.cos(f)*a/2, q*math.sin(f)*b/2; r = rng.uniform(.28, .85)*(.8+.035*a)*(1.25-.5*q)
        if any((x-u)**2+(y-v)**2 < ((r+w)*.72)**2 for u, v, w in posti): continue
        posti.append((x, y, r)); d, j = A.query((x, y)); z = V[su[j], 2] if d < .25 else 0.; c = np.array([x, y, max(z-.08, 0)])
        col = CORALLI[pal[int((math.sin(x*.9+pal[0])+math.sin(y*1.1+pal[1])+2)*.99)]]*rng.uniform(.82, 1.2); tipo = rng.random()
        if tipo < .42: cor_ramoso(M, rng, c, r, col, .30+.3*r)
        elif tipo < .55: cor_tavola(M, rng, c, r*1.15, col, .28+.25*r)
        else: v, fa, co = cor_massiccio(rng, (r*2, r*1.8, r*1.5), col, 30); O.append(maglia_bl('cupola', v+c, fa, co, mat))
    return O+([M.oggetto('colonie', mat2)] if M.v else [])

def fai_testa(nome):
    rng = caso(nome); a, b, h, n = TESTE[nome]; return testa(rng, a, b, h, n, mat_colore(.9, .1, 7., .22, .3), mat_foglia(.08, .85, .1))

def campo(rng, n, l0, l1, b=1.):
    """Rumore 2D periodico n x n (tutta la tessera) con lunghezze d'onda fra l0 e l1 metri, media 0 e scarto 1."""
    k = np.fft.fftfreq(n, 1/n); K = np.hypot(*np.meshgrid(k, k, indexing='ij')); K[0, 0] = 1e9; q = LATO/K
    A = (q >= l0)*(q <= l1)*K**(-b); r = np.fft.ifft2(np.fft.fft2(rng.normal(0, 1, (n, n)))*A).real; return (r-r.mean())/r.std()

def fai_barriera(nome):
    import bpy
    from scipy.ndimage import map_coordinates, gaussian_filter
    rng = caso(nome); n = 640; px = LATO/n; I, J = np.meshgrid(np.arange(n), np.arange(n), indexing='ij')
    pieg = lambda c, f: map_coordinates(c, [I+w1*f/px, J+w2*f/px], order=1, mode='grid-wrap'); w1, w2 = campo(rng, n, 6, 40, 1.4), campo(rng, n, 6, 40, 1.4)
    lis = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); fine, medio, det = campo(rng, n, .5, 2.5, .6), campo(rng, n, 2, 9, 1.), campo(rng, n, .4, 1.2, 0.)
    masse, canali = pieg(campo(rng, n, 30, 90, 1.2), 1.6), pieg(campo(rng, n, 34, 80, 1.), 2.0)
    corpo = np.minimum((masse+.75)*.9, (np.abs(canali)-.20)*2.2)+medio*.20+fine*.07; R = lis(corpo, 0., .55); bordo = lis(corpo, -.55, .0)*(1-R)
    H = .30+.10*campo(rng, n, 10, 40, 1.2)+.035*np.sin(J*px*2.6+w1*2.2)*(1-R)+R*(1.25+.45*medio+.24*fine+.13*det)+bordo*.10*np.maximum(fine, 0); H = np.maximum(H, .05)
    cav = np.clip((H-gaussian_filter(H, 3.5, mode='wrap'))*1.7+.62, .25, 1.25)[..., None]; t1, t2, t3 = (campo(rng, n, 3, 16, .8) for _ in range(3)); L = lambda x, a, b: lis(x, a, b)[..., None]
    rif = mix(mix(CORALLI[1], CORALLI[0], L(t1, -.6, .8)), CORALLI[2]*.9, L(t2, .55, 1.4)); rif = mix(rif, CORALLI[4], L(t3, .5, 1.3)*.8); rif = mix(rif, CORALLI[5], L(det+t1*.5, .9, 1.8)*.7); rif = rif*(1+.14*det+.10*fine)[..., None]*cav*.82
    sab = mix(rgb(.560, .490, .355), rgb(.440, .385, .270), L(campo(rng, n, 4, 30, 1.), -1.2, 1.6))*(1+.035*det)[..., None]; sab = mix(sab, rgb(.270, .230, .140), (bordo*np.clip(.45+.5*fine, 0, 1))[..., None]*.8)
    C = mix(sab, rif, lis(R, .12, .55)[..., None]); m = int(14/px); q = np.arange(-m, n+m+1); ii = q % n; G = Maglia(); X, Y = np.meshgrid(q*px-LATO/2, q*px-LATO/2, indexing='ij')
    G.griglia(np.stack([X, Y, H[np.ix_(ii, ii)]], -1)[None], C[np.ix_(ii, ii)][None]); mt = mat_colore(.9, .1, 6., .16, .25); m2 = mat_foglia(.08, .85, .1); f = G.oggetto('fondo', mt)
    if f.data.polygons[0].normal.z < 0: f.data.flip_normals()
    def stacca(o):
        for x in o: bpy.context.scene.collection.objects.unlink(x)
        return o
    mod = []
    for i in range(30):
        c = CORALLI[i % 6]*rng.uniform(.85, 1.15); r = rng.uniform(.45, 1.15)
        if i % 3 == 0: v, fa, co = cor_massiccio(rng, (r*2, r*1.8, r*1.5), c); mod.append((r, stacca([maglia_bl('cupola', v, fa, co, mt)])))
        else: M = Maglia(); r = r*(.72 if i % 5 == 2 else 1); (cor_tavola if i % 5 == 2 else cor_ramoso)(M, rng, np.zeros(3), r, c, .25+.25*r); mod.append((r, stacca([M.oggetto('colonia', m2)])))
    teste = [(d/2, stacca(testa(rng, d, d*.85, 1.5+d*.1, int(d*4), mt, m2))) for d in (3.2, 4.5, 6.0)]
    quota = lambda x, y: (int((x+LATO/2)/px) % n, int((y+LATO/2)/px) % n); B = []; k = 0
    for x, y, t in sparsi(rng, B, 200, [r for r, _ in teste], 1.6, 900):
        i = quota(x, y)
        if corpo[i] < -.35 and k < 16: copia(teste[t][1], x, y, H[i]-.15, rng.uniform(0, 6.28), rng.uniform(.8, 1.1)); k += 1
        else: B.pop()
    c = 0; scelta = campo(rng, n, 8, 30, 1.)
    for _ in range(26000):
        if c >= 3000: break
        x, y = rng.uniform(-LATO/2, LATO/2, 2); i = quota(x, y)
        if rng.random() > R[i]*lis(scelta[i], -1.5, .7)+bordo[i]*.05: continue
        t = int((t1[i]*2.2+t2[i]*3.1+rng.normal(0, 1.6))*2) % 30; copia(mod[t][1], x, y, H[i]-.12, rng.uniform(0, 6.28), rng.uniform(.55, 1.2)); c += 1
    print('teste', k, 'colonie', c, 'scoglio', R.mean(), flush=True); rendi_tessera(nome, 5., min(CAMP, 40), sfuma=.6)

# ---------------------------------------------------------------- catalogo ed esecuzione
CATALOGO = {}
for _n in PALME: CATALOGO[_n] = fai_palma
for _n in ALBERI: CATALOGO[_n] = fai_albero
CATALOGO['chioma_giungla'] = fai_giungla; CATALOGO['barriera'] = fai_barriera
for _d, _f in ((CESPUGLI, fai_cespuglio), (PANDANI, fai_pandano), (ROCCE, fai_roccia), (SCOGLI, fai_scoglio), (MANGROVIE, fai_mangrovia), (KUNAI, fai_kunai), (TRONCHI, fai_tronco), (SECCHI, fai_secco), (NEVI, fai_roccia), (TESTE, fai_testa)):
    for _n in _d: CATALOGO[_n] = _f

def foglio(nomi, dest, scala=3, largo=1900):
    """Foglio di contatto: ogni oggetto con la sua ombra su sabbia (sopra) e su verde (sotto)."""
    os.makedirs(os.path.dirname(dest), exist_ok=True); F = [((206, 186, 142), 0), ((74, 96, 52), 1)]; righe = []; r = []; w = 0
    for n in nomi:
        p = f'{USCITA}/{n}.png'
        if not os.path.exists(f'{USCITA}/{n}_ombra.png'): continue
        i = Image.open(p).convert('RGBA'); s = Image.open(f'{USCITA}/{n}_ombra.png').convert('L'); s = s.resize((s.width*2, s.height*2), Image.BILINEAR)
        if w+i.width*scala+12 > largo and r: righe.append(r); r = []; w = 0
        r.append((n, i, s)); w += i.width*scala+12
    if r: righe.append(r)
    out = []
    for f, _ in F:
        for r in righe:
            h = max(max(i.height, (i.height+z.height)//2) for _, i, z in r)+14; T = Image.new('RGB', (largo//scala, h), f); x = 2; X = []
            for n, i, s in r: X.append(x); x += i.width+4
            for (n, i, s), x in zip(r, X):
                m = s.point(lambda v: int(v*.55)); T.paste(Image.new('RGB', s.size, (22, 28, 48)), (x+(i.width-s.width)//2, 10+(i.height-s.height)//2), m)
            for (n, i, s), x in zip(r, X): T.paste(i, (x, 10), i)
            out.append(T)
    W = largo//scala; H = sum(t.height for t in out); O = Image.new('RGB', (W, H)); y = 0
    for t in out: O.paste(t, (0, y)); y += t.height
    O.resize((W*scala, H*scala), Image.NEAREST if scala < 4 else Image.BICUBIC).save(dest); print(dest, O.size)

def tutti(): return list(CATALOGO)

def main(arg):
    if arg and arg[0] == 'foglio':
        sel = [n for n in tutti() if len(arg) == 1 or any(n.startswith(a) for a in arg[1:])]
        foglio(sel, f'{USCITA}/_foglio.png' if len(arg) == 1 else f'{BASE}/tmp_natura/foglio.png'); return
    import comune, time
    for n in [n for n in tutti() if not arg or any(n.startswith(a) for a in arg)]:
        t = time.time(); f = CATALOGO[n]; comune.scena_vuota(); o = f(n)
        if o: comune.rendi(o, n, USCITA, CAMP)
        print(n, round(time.time()-t, 1), 's', flush=True)

if __name__ == '__main__': main(sys.argv[1:])
