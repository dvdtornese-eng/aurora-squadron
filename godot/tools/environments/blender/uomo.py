"""Oggetti costruiti dall'uomo per Aurora Squadron 2D (teatro del Pacifico, 1942). Solo scenografia.

Uso:  python3 uomo.py                 rigenera tutto
      python3 uomo.py quonset_01 ...  rigenera solo gli oggetti indicati (senza suffisso di rotazione)
      python3 uomo.py --gruppo 1      solo le consegne (1) o (2)
      python3 uomo.py --prova NOME    solo la prima rotazione, in out/uomo/_prove
      python3 uomo.py --foglio        ricompone _foglio.png dai PNG presenti
Riferimento di costruzione: metri, r000 = fronte verso +y (alto dello schermo). Le rotazioni sono in senso orario.
"""
import sys, os, math, random, time, json, glob
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils import Vector, Matrix, noise as mnoise
import comune
from comune import scena_vuota, rendi

# L'ombra portata si rende senza riduzione del rumore: il filtro lasciava una cornice grigia sul bordo dell'immagine.
_resa = comune._render
def _resa_ombra_pulita(percorso, cx, cy, wm, hm, px_m, campioni):
    ombra = percorso.endswith('_ombra.png'); c = bpy.context.scene.cycles; c.use_denoising = not ombra
    _resa(percorso, cx, cy, wm, hm, px_m, 64 if ombra else campioni); c.use_denoising = True
comune._render = _resa_ombra_pulita

BASE = os.environ.get('SCENARI', os.path.expanduser('~/scenari'))
USCITA = f'{BASE}/out/uomo'
PI = math.pi
V = Vector
Z = V((0, 0, 1))

# ------------------------------------------------------------------ colori
def tinta(h, f=1.0):
    """'#rrggbb' come si vedra' su una superficie orizzontale al sole -> albedo lineare."""
    h = h.lstrip('#'); c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    lin = [(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4) for x in c]
    return tuple(min(.95, f * a / b) for a, b in zip(lin, (1.11, 1.20, 1.35))) + (1.0,)

# ------------------------------------------------------------------ materiali a nodi
class Nodi:
    """Scorciatoie per scrivere materiali a nodi in poche righe."""
    def __init__(s, nome):
        s.m = bpy.data.materials.new(nome); s.m.use_nodes = True; s.t = s.m.node_tree
        s.t.nodes.clear(); s.out = s.t.nodes.new('ShaderNodeOutputMaterial')
        s.uv = s.n('ShaderNodeTexCoord').outputs['UV']                       # metri sulla superficie
        a = s.n('ShaderNodeAttribute'); a.attribute_name = 'P0'; s.pos = a.outputs['Vector']   # metri nel riferimento r000
        g = s.n('ShaderNodeNewGeometry'); s.isola = g.outputs['Random Per Island']; s.norm = g.outputs['Normal']; s.mondo = g.outputs['Position']
        d = s.n('ShaderNodeSeparateXYZ', s.uv); s.u, s.v = d.outputs[0], d.outputs[1]
        d = s.n('ShaderNodeSeparateXYZ', s.pos); s.x, s.y, s.z = d.outputs
        l = s.n('ShaderNodeUVMap'); l.uv_map = 'foglio'; d = s.n('ShaderNodeSeparateXYZ', l.outputs[0]); s.fu, s.fv = d.outputs[0], d.outputs[1]   # 0..1 nel foglio di lamiera
    def n(s, tipo, *ingressi, **prop):
        k = s.t.nodes.new(tipo)
        for a, b in prop.items(): setattr(k, a, b)
        for i, v in enumerate(ingressi): s.metti(k.inputs[i], v)
        return k
    def metti(s, presa, v):
        if v is None: return
        if isinstance(v, bpy.types.NodeSocket): s.t.links.new(v, presa)
        else: presa.default_value = v
    def op(s, o, a, b=None, c=None, taglia=False):
        k = s.n('ShaderNodeMath', a, b, c, operation=o); k.use_clamp = taglia; return k.outputs[0]
    def mix(s, f, a, b, modo='MIX'):
        k = s.t.nodes.new('ShaderNodeMix'); k.data_type = 'RGBA'; k.blend_type = modo; k.clamp_factor = True
        s.metti(k.inputs[0], f); s.metti(k.inputs[6], a); s.metti(k.inputs[7], b); return k.outputs[2]
    def vec(s, x, y, z=0.0): return s.n('ShaderNodeCombineXYZ', x, y, z).outputs[0]
    def scala(s, v, k): return s.n('ShaderNodeMapping', v, None, None, k).outputs[0]
    def rumore(s, v, scala=1.0, det=4.0, rug=.6, dist=0.0):
        k = s.t.nodes.new('ShaderNodeTexNoise'); s.metti(k.inputs['Vector'], v)
        k.inputs['Scale'].default_value = scala; k.inputs['Detail'].default_value = det
        k.inputs['Roughness'].default_value = rug; k.inputs['Distortion'].default_value = dist
        return k.outputs[0]
    def soglia(s, v, a, b):
        """0 sotto a, 1 sopra b (anche con a>b), con passaggio morbido."""
        k = s.t.nodes.new('ShaderNodeMapRange'); k.interpolation_type = 'SMOOTHSTEP'
        if a > b: return s.op('SUBTRACT', 1.0, s.soglia(v, b, a))
        s.metti(k.inputs[0], v); k.inputs[1].default_value = a; k.inputs[2].default_value = b; return k.outputs[0]
    def rampa(s, f, punti):
        k = s.t.nodes.new('ShaderNodeValToRGB'); s.metti(k.inputs[0], f); r = k.color_ramp
        while len(r.elements) < len(punti): r.elements.new(.5)
        for e, (p, c) in zip(r.elements, punti): e.position = p; e.color = c
        return k.outputs[0]
    def grigio(s, v): return s.n('ShaderNodeCombineColor', v, v, v).outputs[0]
    def moltiplica(s, col, fatt, forza=1.0): return s.mix(forza, col, s.grigio(fatt), 'MULTIPLY')
    def fra(s, v, a, b):
        """rimappa 0..1 in a..b"""
        return s.op('MULTIPLY_ADD', v, b - a, a)
    def righe(s, coord, passo, largh):
        """1 sulla riga ogni 'passo' metri, larga 'largh' metri"""
        r = s.op('PINGPONG', coord, passo / 2); return s.soglia(r, largh, largh * .4)
    def cella(s, x, y): return s.n('ShaderNodeTexWhiteNoise', s.vec(s.op('FLOOR', x), s.op('FLOOR', y), 0.0)).outputs[0]
    def fine(s, col, rug=.8, metal=0.0, rilievo=None, forza=.4, dist=.05, alfa=None, emiss=None):
        b = s.t.nodes.new('ShaderNodeBsdfPrincipled'); s.metti(b.inputs['Base Color'], col)
        s.metti(b.inputs['Roughness'], rug); s.metti(b.inputs['Metallic'], metal); b.inputs['Specular IOR Level'].default_value = .3
        if rilievo is not None:
            k = s.t.nodes.new('ShaderNodeBump'); k.inputs['Strength'].default_value = forza; k.inputs['Distance'].default_value = dist
            s.metti(k.inputs['Height'], rilievo); s.metti(b.inputs['Normal'], k.outputs[0])
        if alfa is not None: s.metti(b.inputs['Alpha'], alfa)
        s.t.links.new(b.outputs[0], s.out.inputs[0]); s.bsdf = b; return s.m

# profondita' oltre cui un relitto sparisce sott'acqua (None = asciutto); la usano i materiali 'immergibili'
IMMERSIONE = dict(attiva=False, fondo=3.0, acqua=tinta('#3f7f86'))
def acqua(k, col):
    """Colore e alfa della parte sommersa: vira al verde-azzurro e svanisce con la profondita'."""
    if not IMMERSIONE['attiva']: return col, None
    zm = k.n('ShaderNodeSeparateXYZ', k.mondo).outputs[2]
    zm = k.op('ADD', zm, k.fra(k.rumore(k.pos, .6, 3), -.35, .35))
    bagn = k.soglia(zm, .9, .1); col = k.mix(k.op('MULTIPLY', bagn, .45), col, k.mix(1.0, col, (.45, .5, .5, 1), 'MULTIPLY'))
    p = k.soglia(zm, 0.05, -IMMERSIONE['fondo'] * .8); col = k.mix(k.op('MULTIPLY_ADD', p, .75, 0.0), col, IMMERSIONE['acqua'])
    schiuma = k.op('MULTIPLY', k.soglia(k.op('ABSOLUTE', zm), .16, .02), k.soglia(k.rumore(k.pos, 1.4, 4), .42, .6))
    col = k.mix(k.op('MULTIPLY', schiuma, .55), col, tinta('#dfe9e6'))
    return col, k.soglia(zm, -IMMERSIONE['fondo'], .1)

def lamiera(nome, base, chiaro, scuro, rugg=.25, col_rugg='#84705f', metal=.25, macchie=None, colature=.3):
    """Lamiera: ogni foglio (isola) ha un tono suo, colature lungo la falda (v), ruggine smorzata ai bordi."""
    k = Nodi(nome); c = k.mix(k.soglia(k.isola, 0, 1), tinta(scuro), tinta(chiaro)); c = k.mix(.55, c, tinta(base))
    if macchie:      # mimetica sbiadita a grandi chiazze
        r = k.rumore(k.pos, .13, 2.5, .5, .6); c = k.mix(k.op('MULTIPLY', k.soglia(r, .5, .56), .8), c, tinta(macchie[0]))
        r = k.rumore(k.n('ShaderNodeMapping', k.pos, (31, 7, 0)).outputs[0], .16, 2.5, .5, .5); c = k.mix(k.op('MULTIPLY', k.soglia(r, .55, .6), .75), c, tinta(macchie[1]))
    col = k.rumore(k.vec(k.op('MULTIPLY', k.u, 2.6), k.op('MULTIPLY', k.v, .22), k.op('MULTIPLY', k.isola, 9.0)), 1, 5, .65)
    c = k.moltiplica(c, k.fra(k.soglia(col, .35, .7), 1 - colature, 1.12))
    sp = k.rumore(k.pos, .35, 5, .65); c = k.moltiplica(c, k.fra(k.soglia(sp, .3, .7), .72, 1.10))
    # giunzioni: ombra sotto la sovrapposizione, sporco e ruggine sul bordo basso del foglio
    c = k.moltiplica(c, k.fra(k.soglia(k.fv, .16, .02), 1.0, .72)); c = k.moltiplica(c, k.fra(k.soglia(k.fu, .07, .02), 1.0, .78))
    r = k.rumore(k.pos, 1.5, 7, .7, .4); lim = .80 - .32 * rugg; bordo = k.soglia(k.fv, .72, 1.0)
    m = k.op('MULTIPLY', k.soglia(k.op('ADD', k.op('MULTIPLY_ADD', k.soglia(col, .55, .75), .10, r), k.op('MULTIPLY', bordo, .10)), lim, lim + .10), .7)
    c = k.mix(m, c, k.mix(k.rumore(k.pos, 4, 3), tinta(col_rugg), tinta(col_rugg, .6)))
    c, a = acqua(k, c)
    return k.fine(c, k.fra(m, .42, .85), k.op('MULTIPLY', k.op('SUBTRACT', 1.0, m), metal), r, .25, .04, a)

def vernice(nome, base, rugg=.2, var=.15, metal=.1, col_rugg='#84705f', ruv=.55):
    """Metallo verniciato liscio (serbatoi, fusti, scafi): tono per pezzo, scoloriture, sporco."""
    k = Nodi(nome); c = k.moltiplica(tinta(base), k.fra(k.isola, 1 - var, 1 + var))
    sp = k.rumore(k.pos, .8, 6, .65); c = k.moltiplica(c, k.fra(k.soglia(sp, .3, .7), .8, 1.1))
    f = k.rumore(k.vec(k.op('MULTIPLY', k.u, 3.0), k.op('MULTIPLY', k.v, .35)), 1, 4); c = k.moltiplica(c, k.fra(k.soglia(f, .35, .65), .88, 1.06))
    r = k.rumore(k.pos, 2.1, 7, .72, .3); lim = .80 - .32 * rugg; m = k.op('MULTIPLY', k.soglia(r, lim, lim + .09), .8)
    c = k.mix(m, c, tinta(col_rugg)); c, a = acqua(k, c)
    c = k.moltiplica(c, k.fra(k.op('MAXIMUM', k.soglia(k.op('PINGPONG', k.fu, .5), .05, .02), k.soglia(k.op('PINGPONG', k.fv, .5), .07, .02)), 1.0, .62))   # saldature
    return k.fine(c, ruv, metal, r, .15, .03, a)

def tela(nome, base, chiaro, scuro, rattoppi=0.0):
    k = Nodi(nome); p = k.rumore(k.pos, .55, 5, .6, .5); c = k.mix(k.soglia(p, .3, .7), tinta(scuro), tinta(base))
    f = k.rumore(k.scala(k.pos, (1, 1, .4)), 1.7, 6, .65, .8); c = k.mix(k.op('MULTIPLY', k.soglia(f, .5, .75), .6), c, tinta(chiaro))
    c = k.moltiplica(c, k.fra(k.isola, .93, 1.06))
    m = k.rumore(k.pos, 1.1, 4); c = k.moltiplica(c, k.fra(k.soglia(m, .62, .5), .82, 1.0))
    c = k.moltiplica(c, k.op('SUBTRACT', 1.0, k.op('MULTIPLY', k.righe(k.u, 1.5, .07), .28)))      # cuciture
    piega = k.op('ADD', k.rumore(k.pos, 1.0, 4, .55, 1.2), k.op('MULTIPLY', f, .4))
    return k.fine(c, .92, 0, piega, .55, .28)

def legno(nome, base, chiaro, scuro, vernice_col=None, consumo=.3, unto=.0):
    """Un pezzo di legno per isola: tono proprio e venatura lungo v."""
    k = Nodi(nome); c = k.rampa(k.isola, [(0, tinta(scuro)), (.45, tinta(base)), (1, tinta(chiaro))])
    g = k.rumore(k.vec(k.op('MULTIPLY', k.u, 9.0), k.op('MULTIPLY', k.v, .9), k.op('MULTIPLY', k.isola, 50.0)), 1, 5, .65)
    c = k.moltiplica(c, k.fra(k.soglia(g, .3, .7), .74, 1.14))
    if vernice_col:
        s = k.rumore(k.pos, 1.8, 7, .7); w = k.soglia(k.op('MULTIPLY_ADD', g, .3, s), .55 + consumo * .5 - .2, .75 + consumo * .5 - .2)
        c = k.mix(k.op('SUBTRACT', 1.0, k.op('MULTIPLY', w, .75)), c, k.moltiplica(tinta(vernice_col), k.fra(k.isola, .9, 1.06)))
    d = k.rumore(k.pos, .5, 5); c = k.moltiplica(c, k.fra(k.soglia(d, .3, .68), .78, 1.06))
    if unto: c = k.moltiplica(c, k.fra(k.soglia(k.rumore(k.pos, .9, 4), .62, .7), 1.0, 1 - unto))
    c, a = acqua(k, c); return k.fine(c, .85, 0, g, .35, .04, a)

def paglia(nome, base, chiaro, scuro, muschio=.25):
    k = Nodi(nome); c = k.rampa(k.isola, [(0, tinta(scuro)), (.4, tinta(base)), (.85, tinta(chiaro)), (1, tinta(chiaro, 1.15))])
    g = k.rumore(k.pos, .45, 4); c = k.moltiplica(c, k.fra(k.soglia(g, .3, .7), .74, 1.10))
    m = k.rumore(k.pos, .7, 5, .65); c = k.mix(k.op('MULTIPLY', k.soglia(m, .56, .68), muschio), c, tinta('#6d7350'))
    c = k.moltiplica(c, k.fra(k.soglia(k.v, 0.0, .5), .72, 1.0))     # la radice di ogni ciuffo e' piu' scura
    return k.fine(c, .95)

def cemento(nome, base='#a5a194', chiaro='#b9b5a7', scuro='#7d7b71', muschio=.3, gett=2.0):
    k = Nodi(nome); p = k.rumore(k.pos, .5, 6, .62); c = k.mix(k.soglia(p, .3, .7), tinta(scuro), tinta(base))
    c = k.mix(k.op('MULTIPLY', k.soglia(k.rumore(k.pos, 1.3, 6, .7), .5, .7), .7), c, tinta(chiaro))
    c = k.moltiplica(c, k.op('SUBTRACT', 1.0, k.op('MULTIPLY', k.op('MAXIMUM', k.righe(k.u, gett, .07), k.righe(k.v, gett, .07)), .3)))
    v = k.t.nodes.new('ShaderNodeTexVoronoi'); v.feature = 'DISTANCE_TO_EDGE'; v.inputs['Scale'].default_value = .42
    k.metti(v.inputs['Vector'], k.n('ShaderNodeVectorMath', k.pos, k.n('ShaderNodeVectorMath', k.n('ShaderNodeTexNoise', k.pos).outputs[1], (.7,)*3, operation='MULTIPLY').outputs[0], operation='ADD').outputs[0])
    cr = k.op('MULTIPLY', k.soglia(v.outputs[0], .022, .004), k.soglia(p, .48, .6)); c = k.moltiplica(c, k.op('SUBTRACT', 1.0, k.op('MULTIPLY', cr, .45)))
    m = k.rumore(k.pos, .8, 6, .7); c = k.mix(k.op('MULTIPLY', k.soglia(m, .56, .7), muschio), c, tinta('#6c7250'))
    return k.fine(c, .92, 0, p, .3, .06)

def semplice(nome, h, rug=.8, metal=0.0, var=.1):
    k = Nodi(nome); c = k.moltiplica(tinta(h), k.fra(k.isola, 1 - var, 1 + var)); c = k.moltiplica(c, k.fra(k.rumore(k.pos, 2.0, 4), .75, 1.25))
    c, a = acqua(k, c); return k.fine(c, rug, metal, alfa=a)

def terreno(nome, cols, foto=None, alfa=None, scala_foto=.09):
    """Terra/erba/sabbia: chiazze di colori (dal piu' scuro) piu' grana, volendo con una foto aerea CC0 per la grana."""
    k = Nodi(nome); r = k.rumore(k.pos, .5, 7, .68, .4); n = len(cols)
    c = k.rampa(r, [(.32 + .36 * i / (n - 1), tinta(h)) for i, h in enumerate(cols)])
    if foto:
        im = bpy.data.images.load(foto, check_existing=True); t = k.t.nodes.new('ShaderNodeTexImage'); t.image = im
        k.metti(t.inputs[0], k.scala(k.pos, (scala_foto,)*3)); g = k.n('ShaderNodeRGBToBW', t.outputs[0]).outputs[0]
        c = k.moltiplica(c, k.fra(k.soglia(g, .08, .5), .55, 1.35))
    g = k.rumore(k.pos, 3.2, 5, .7); c = k.moltiplica(c, k.fra(k.soglia(g, .3, .7), .8, 1.15))
    a = alfa(k) if alfa else None
    return k.fine(c, .97, 0, k.op('ADD', g, r), .5, .18, a)

def vetro(nome='vetro'):
    k = Nodi(nome); c = k.mix(k.isola, tinta('#5d7479'), tinta('#8fa3a2')); c = k.moltiplica(c, k.fra(k.rumore(k.pos, 1.5, 4), .8, 1.2)); return k.fine(c, .18, .1)

TEX = f'{BASE}/ph/tex_'
MATERIALI = dict(
    lam_chiara=lambda n: lamiera(n, '#a9ada5', '#babdb4', '#8e948f', .25),
    lam_chiara2=lambda n: lamiera(n, '#9a9f99', '#afb2aa', '#7f8682', .5, colature=.4),
    lam_verde=lambda n: lamiera(n, '#727c6b', '#838c79', '#5f6959', .25, metal=.12),
    lam_verde2=lambda n: lamiera(n, '#7f8778', '#969c8a', '#646d60', .55, metal=.12, colature=.4),
    lam_mim=lambda n: lamiera(n, '#747d6c', '#848c79', '#636c5d', .28, metal=.10, macchie=('#565f50', '#8f927c')),
    lam_nuda=lambda n: lamiera(n, '#a5a698', '#b5b5a6', '#8f9084', .5, metal=.1),
    lam_rugg=lambda n: lamiera(n, '#8b877c', '#9b968a', '#737068', .8, '#7a6f61', colature=.45),
    colmo_ch=lambda n: vernice(n, '#c2c5be', .25), colmo_ve=lambda n: vernice(n, '#808975', .3),
    metallo=lambda n: vernice(n, '#8f9694', .3), metallo_sc=lambda n: vernice(n, '#5c6261', .3), nero=lambda n: semplice(n, '#23262a', .9),
    ver_grigio=lambda n: vernice(n, '#a9adaa', .2), ver_chiaro=lambda n: vernice(n, '#bfc1ba', .22), ver_verde=lambda n: vernice(n, '#69735c', .25), ver_oliva=lambda n: vernice(n, '#6e7257', .3),
    ver_bianco=lambda n: vernice(n, '#d3d2c8', .15), ver_sabbia=lambda n: vernice(n, '#a99f80', .3), ver_blu=lambda n: vernice(n, '#61727c', .25),
    vetro=vetro, buio=lambda n: semplice(n, '#1c2024', 1.0),
    tela_oliva=lambda n: tela(n, '#6f7153', '#888a69', '#575b43'), tela_sabbia=lambda n: tela(n, '#b5a880', '#cabf9b', '#938867'),
    tela_verde=lambda n: tela(n, '#66705a', '#7e876e', '#4f5847'), tela_grigia=lambda n: tela(n, '#98988a', '#b0afa0', '#7a7b70'),
    legno=lambda n: legno(n, '#8d8475', '#a89e8c', '#6d665b'), legno_ch=lambda n: legno(n, '#aa9d84', '#c0b499', '#8a7f6a'), legno_sc=lambda n: legno(n, '#6a6358', '#7f776a', '#514c45'),
    legno_bianco=lambda n: legno(n, '#8d8475', '#a89e8c', '#6d665b', '#d2d1c6', .45), legno_verde=lambda n: legno(n, '#8d8475', '#a89e8c', '#6d665b', '#6f7a66', .35),
    legno_grigio=lambda n: legno(n, '#8d8475', '#a89e8c', '#6d665b', '#9a9f9b', .3), assi_molo=lambda n: legno(n, '#91897b', '#aca391', '#716b61', unto=.25),
    corda=lambda n: semplice(n, '#b3a88b'), palo=lambda n: legno(n, '#7c7466', '#938a7a', '#5d574e'), testa_palo=lambda n: semplice(n, '#aba08b', var=.2),
    paglia_a=lambda n: paglia(n, '#a2977a', '#bfb291', '#7b7360'), paglia_b=lambda n: paglia(n, '#8f8a78', '#a9a28c', '#6b675b', .4), paglia_c=lambda n: paglia(n, '#ab9b72', '#c8b98d', '#837757', .15),
    bambu=lambda n: legno(n, '#a69a77', '#bdb18c', '#857b60'),
    cemento=lambda n: cemento(n), cemento_ch=lambda n: cemento(n, '#b3ae9f', '#c3beb0', '#908c80', .1, 3.0),
)
def aggiungi_materiale(nome, f): MATERIALI[nome] = f

# ------------------------------------------------------------------ geometria
class Kit:
    """Accumula geometria per materiale (metri, riferimento r000) e la trasforma in oggetti Blender gia' ruotati."""
    def __init__(s, seme): s.g = {}; s.r = random.Random(seme); s.M = Matrix.Identity(4); s.pila = []; s.senza_ombra = set(); s.mappa = {}
    # trasformazioni annidate:  with k.a(Matrix): ...
    def a(s, *m):
        T = Matrix.Identity(4)
        for x in m: T = T @ x
        s.prossima = T; return s
    def __enter__(s): s.pila.append(s.M); s.M = s.M @ s.prossima; return s
    def __exit__(s, *e): s.M = s.pila.pop()
    def metti(s, mat, vert, facce, uv, liscio=False, foglio=None):
        """vert: punti; facce: indici; uv: per vertice (lista) o per angolo di faccia (lista di liste)"""
        if not isinstance(mat, str): mat = s.r.choices([m for m, _ in mat], [p for _, p in mat])[0]
        mat = s.mappa.get(mat, mat); g = s.g.setdefault(mat, dict(v=[], f=[], uv=[], s=[], fg=[])); b = len(g['v']); M = s.M
        g['v'] += [M @ V(p) for p in vert]; pf = uv and isinstance(uv[0], list)
        for i, f in enumerate(facce):
            g['f'].append([b + j for j in f]); g['uv'] += uv[i] if pf else [uv[j] for j in f]; g['s'].append(liscio); g['fg'] += [foglio[j] for j in f] if foglio else [(.5, .5)]*len(f)
    def box(s, mat, c, d, rz=0.0, M=None, rast=0.0):
        """Parallelepipedo di centro c e misure d; 'rast' restringe la faccia superiore."""
        c = V(c); hx, hy, hz = d[0]/2, d[1]/2, d[2]/2; R = Matrix.Rotation(rz, 3, 'Z') if M is None else M
        P = [V((x*hx - (x*rast if z > 0 else 0), y*hy - (y*rast if z > 0 else 0), z*hz)) for z in (-1, 1) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        F = [(4, 5, 6, 7), (0, 3, 2, 1), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        ox, oy = s.r.random()*50, s.r.random()*50; uv = []
        for f in F:
            p = [P[i] for i in f]; e1, e2 = p[1]-p[0], p[3]-p[0]
            if e1.length > e2.length: e1, e2 = e2, e1             # v = lato lungo
            e1, e2 = e1.normalized(), e2.normalized(); uv.append([(ox + (q-p[0]).dot(e1), oy + (q-p[0]).dot(e2)) for q in p])
        s.metti(mat, [c + R @ p for p in P], F, uv)
    def trave(s, mat, a, b, w=.15, h=None, su=Z):
        """Trave a sezione rettangolare da a a b"""
        a, b = V(a), V(b); d = b - a; L = d.length; y = d.normalized(); x = y.cross(su)
        x = V((1, 0, 0)) if x.length < 1e-4 else x.normalized(); z = x.cross(y)
        s.box(mat, (a+b)/2, (w, L, h or w), M=Matrix((x, y, z)).transposed())
    def cil(s, mat, a, b, r, r2=None, n=14, tappi=True, mat_tappo=None, liscio=True):
        a, b = V(a), V(b); r2 = r if r2 is None else r2; d = b-a; L = d.length; w = d.normalized(); u = w.orthogonal().normalized(); t = w.cross(u); ov = s.r.random()*30
        P, U = [], []
        for i in range(n+1):
            t0 = 2*PI*i/n; q = u*math.cos(t0) + t*math.sin(t0); P += [a+q*r, b+q*r2]; U += [(ov+t0*max(r, r2), ov), (ov+t0*max(r, r2), ov+L)]
        s.metti(mat, P, [(2*i, 2*i+2, 2*i+3, 2*i+1) for i in range(n)], U, liscio)
        if tappi:
            for c, rr, sg in ((a, r, -1), (b, r2, 1)):
                if rr < .01: continue
                Q = [c + (u*math.cos(2*PI*i/n*sg) + t*math.sin(2*PI*i/n*sg))*rr for i in range(n)]
                s.metti(mat_tappo or mat, Q, [tuple(range(n))], [(ov+rr*math.cos(2*PI*i/n), ov+rr*math.sin(2*PI*i/n)) for i in range(n)])
    def tubo(s, mat, punti, r=.05, n=6):
        for a, b in zip(punti, punti[1:]): s.cil(mat, a, b, r, n=n, tappi=False)
    def corda(s, mat, a, b, r=.03, freccia=.1, n=6):
        a, b = V(a), V(b); s.tubo(mat, [a.lerp(b, i/n) - Z*freccia*4*(i/n)*(1-i/n) for i in range(n+1)], r, 5)
    def sup(s, mat, f, nu, nv, lu=1.0, lv=1.0, liscio=True):
        """Superficie parametrica f(u,v), u e v in 0..1; uv in metri"""
        ou, ov = s.r.randrange(20)*1.5, s.r.random()*30
        P = [V(f(i/nu, j/nv)) for j in range(nv+1) for i in range(nu+1)]; U = [(ou+i/nu*lu, ov+j/nv*lv) for j in range(nv+1) for i in range(nu+1)]
        s.metti(mat, P, [(j*(nu+1)+i, j*(nu+1)+i+1, (j+1)*(nu+1)+i+1, (j+1)*(nu+1)+i) for j in range(nv) for i in range(nu)], U, liscio)
    def prisma(s, mat, sagoma, z0, z1, rast=0.0, mat_lato=None):
        """Sagoma (x,y) antioraria estrusa da z0 a z1, con smusso 'rast' verso il centro"""
        n = len(sagoma); cx = sum(p[0] for p in sagoma)/n; cy = sum(p[1] for p in sagoma)/n
        def dentro(p): d = V((p[0]-cx, p[1]-cy)); L = d.length or 1; return (p[0]-d.x/L*rast, p[1]-d.y/L*rast)
        su = [dentro(p) for p in sagoma]; s.metti(mat, [(x, y, z1) for x, y in su], [tuple(range(n))], [tuple(p) for p in su])
        l = 0
        for i in range(n):
            a, b, c, d = sagoma[i], sagoma[(i+1) % n], su[(i+1) % n], su[i]; e = math.dist(a, b)
            s.metti(mat_lato or mat, [(*a, z0), (*b, z0), (*c, z1), (*d, z1)], [(0, 1, 2, 3)], [(l, 0), (l+e, 0), (l+e, z1-z0), (l, z1-z0)]); l += e
    def fogli(s, mat, f, Lu, Lv, passo=.42, onde=3, file=2, amp=.05, sudd=1, disord=1.0, salta=0.0):
        """Copertura di lamiera ondulata: f(u,v)->(punto,normale) in metri, u lungo il colmo, v verso la gronda.
        Ogni foglio e' un'isola a se', con sovrapposizioni e piccoli disallineamenti."""
        nf = max(1, round(Lu/(passo*onde))); lu = Lu/nf; lv = Lv/file; R = s.r; ns = onde*4
        for j in range(file):
            for i in range(nf):
                if salta and R.random() < salta: continue
                alza = R.uniform(0, .035)*disord; sg = R.uniform(-.05, .05)*disord; P, U, G = [], [], []; est = R.uniform(-.02, .06)*disord if j == file-1 else .12
                for b in range(sudd+1):
                    t = b/sudd; v = lv*j + (lv+est)*t
                    for a in range(ns+1):
                        u = lu*i + (lu+.04)*a/ns + sg*t; p, nr = f(min(max(u, 0), Lu), v); o = amp*math.cos(2*PI*onde*a/ns) + alza + .05*t + (file-j)*.012
                        P.append(V(p) + V(nr)*o); U.append((u, v)); G.append((a/ns, t))
                s.metti(mat, P, [(b*(ns+1)+a, b*(ns+1)+a+1, (b+1)*(ns+1)+a+1, (b+1)*(ns+1)+a) for b in range(sudd) for a in range(ns)], U, True, G)
    def oggetti(s, gradi=0):
        R = Matrix.Rotation(-math.radians(gradi), 4, 'Z'); out = []
        for nome, g in s.g.items():
            me = bpy.data.meshes.new(nome); me.from_pydata([tuple(R @ p) for p in g['v']], [], g['f'])
            l = me.uv_layers.new(name='metri'); l.data.foreach_set('uv', np.asarray(g['uv'], np.float32).ravel())
            l = me.uv_layers.new(name='foglio'); l.data.foreach_set('uv', np.asarray(g['fg'], np.float32).ravel())
            me.polygons.foreach_set('use_smooth', g['s']); at = me.attributes.new('P0', 'FLOAT_VECTOR', 'POINT')
            at.data.foreach_set('vector', np.asarray([tuple(p) for p in g['v']], np.float32).ravel()); me.update()
            m = bpy.data.materials.get(nome) or MATERIALI[nome](nome); me.materials.append(m)
            o = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(o); out.append(o)
            if nome in s.senza_ombra: o.visible_shadow = False
        return out

# ------------------------------------------------------------------ pezzi ricorrenti
def falda(p0, eu, ev):
    """Piano per Kit.fogli: origine al colmo, eu lungo il colmo, ev in discesa"""
    p0, eu, ev = V(p0), V(eu).normalized(), V(ev).normalized(); n = eu.cross(ev); n = n if n.z > 0 else -n
    return lambda u, v: (p0 + eu*u + ev*v, n)
def due_falde(k, mat, w, y0, y1, zg, zc, xc=0.0, file=2, colmo='colmo_ch', gronda='metallo', passo=.42, salta=0.0, listello='legno', disord=1.0):
    """Tetto a due falde con colmo lungo y; w = larghezza comprese le gronde, zg/zc quote di gronda e colmo"""
    h = w/2; L = math.hypot(h, zc-zg); ly = y1-y0
    for sg in (-1, 1):
        k.sup('buio', lambda u, v: (xc+sg*h*v, y0+.05+(ly-.1)*u, zc-(zc-zg)*v-.1), 1, 1)
        k.fogli(mat, falda((xc, y0, zc), (0, 1, 0), (sg*h, 0, zg-zc)), ly, L, passo, 3, file, salta=salta, disord=disord)
        if gronda: k.cil(gronda, (xc+sg*(h+.10), y0, zg-.08), (xc+sg*(h+.10), y1, zg-.08), .10, n=8)
        for y in (y0, y1): k.trave(listello, (xc, y, zc+.02), (xc+sg*h, y, zg+.02), .14, .22)
    n = max(2, round(ly/2.4))
    for i in range(n): k.box(colmo, (xc, y0+ly*(i+.5)/n, zc+.07), (.52, ly/n+.05, .10), rast=.08)
def camino(k, x, y, z, h=1.2, r=.17):
    k.box('metallo_sc', (x, y, z), (.8, .8, .16)); k.cil('metallo', (x, y, z-.3), (x, y, z+h), r, n=10); k.cil('metallo_sc', (x, y, z+h+.08), (x, y, z+h+.3), r*2.0, .04, n=10)
def aeratore(k, x, y, z, r=.42, mat='metallo'):
    """Aspiratore tondo da colmo"""
    k.cil(mat, (x, y, z-.3), (x, y, z+.35), r*.62, n=12); k.cil(mat, (x, y, z+.35), (x, y, z+.5), r*1.15, r*1.1, n=14); k.cil(mat, (x, y, z+.5), (x, y, z+.75), r*1.1, .06, n=14)
def fusto(k, x, y, z=0, mat='ver_oliva', r=.36, h=.95, coricato=None):
    """Fusto da 200 litri, in piedi o coricato (angolo z)"""
    if coricato is None: a, b = V((x, y, z)), V((x, y, z+h))
    else: d = V((math.cos(coricato), math.sin(coricato), 0))*h/2; a, b = V((x, y, z+r))-d, V((x, y, z+r))+d
    k.cil(mat, a, b, r, n=16); w = (b-a).normalized()
    for t in (.01, .34, .66, .99): c = a.lerp(b, t); k.cil(mat, c-w*.035, c+w*.035, r+.035, n=16, tappi=t > .9 or t < .1)
    if coricato is None:
        k.cil(mat, b-w*.0, b+w*.012, r*.86, n=16, mat_tappo='metallo_sc' if k.r.random() < .12 else mat); q = k.r.uniform(0, 6)
        k.cil('metallo_sc', b+V((math.cos(q), math.sin(q), 0))*r*.55, b+V((math.cos(q), math.sin(q), .07))*r*.55+w*.05, .07, n=8)
def cassa(k, x, y, z, d, rz=0.0, mat='legno_ch', col='legno'):
    """Cassa di legno: tavole sul coperchio e listelli di rinforzo"""
    with k.a(Matrix.Translation((x, y, z)), Matrix.Rotation(rz, 4, 'Z')):
        w, l, h = d; k.box(mat, (0, 0, h/2), (w-.06, l-.06, h-.04)); n = max(3, round(w/.24))
        for i in range(n): k.box(mat, (-w/2+w*(i+.5)/n, 0, h-.01), (w/n-.03, l, .05))
        for sy in (-1, 1): k.box(col, (0, sy*(l/2-.14), h+.03), (w, .14, .06))
        if l > 1.4: k.box(col, (0, 0, h+.03), (w, .14, .06))
def sacchi(k, percorso, strati=2, mat='sacco', L=.82, W=.46, H=.24, chiuso=False, sfalsa=0.0, file=1):
    """Muretto di sacchi di sabbia lungo una spezzata/curva (x,y)"""
    P = [V((*p, 0)) for p in percorso]
    if chiuso: P.append(P[0].copy())
    cum = [0.0]
    for a, b in zip(P, P[1:]): cum.append(cum[-1] + (b-a).length)
    def su(t):
        t = min(max(t, 0), cum[-1]); i = max(0, min(len(P)-2, next((j for j in range(len(P)-1) if cum[j+1] >= t), len(P)-2)))
        q = (t-cum[i])/max(1e-6, cum[i+1]-cum[i]); return P[i].lerp(P[i+1], q), (P[i+1]-P[i]).normalized()
    n = max(1, round(cum[-1]/(L*.93))); passo = cum[-1]/n
    for s in range(strati):
        ff = max(1, file-s) if file > 1 else 1
        for f in range(ff):
            m = n if chiuso or (s+f) % 2 == 0 else n-1
            for i in range(m):
                p, d = su((i+.5+(.5 if (s+f) % 2 else 0))*passo % cum[-1] if chiuso else (i+.5+(.5 if (s+f) % 2 else 0))*passo)
                lato = V((-d.y, d.x, 0)); q = p + lato*((f-(ff-1)/2)*W*.92 + k.r.uniform(-.04, .04)); sacco(k, q.x, q.y, .02+s*H*.86+k.r.uniform(-.02, .02), math.atan2(d.y, d.x)+k.r.uniform(-.09, .09), L, W, H, mat)
def sacco(k, x, y, z, rz, L=.82, W=.46, H=.24, mat='sacco'):
    c, si = math.cos(rz), math.sin(rz); g = k.r.uniform(.94, 1.06); nu, nv = 10, 5; P, U = [], []; fl = k.r.uniform(-.03, .03)
    for j in range(nv+1):
        b = PI*(j/nv-.5)
        for i in range(nu+1):
            a = 2*PI*i/nu; e = lambda t, p: math.copysign(abs(t)**p, t)
            lx = e(math.cos(b), .7)*e(math.cos(a), .55)*L/2*g; ly = e(math.cos(b), .7)*e(math.sin(a), .7)*W/2; lz = e(math.sin(b), .8)*H/2*(1-.35*abs(lx/(L/2))**3) + fl*lx
            P.append((x+c*lx-si*ly, y+si*lx+c*ly, z+H/2+lz)); U.append((lx, ly))
    k.metti(mat, P, [(j*(nu+1)+i, j*(nu+1)+i+1, (j+1)*(nu+1)+i+1, (j+1)*(nu+1)+i) for j in range(nv) for i in range(nu)], U, True)
def tela_sacco(n):
    k = Nodi(n); c = k.rampa(k.isola, [(0, tinta('#8b8166')), (.5, tinta('#a99d7e')), (1, tinta('#bfb394'))]); c = k.moltiplica(c, k.fra(k.rumore(k.pos, 1.0, 5), .7, 1.25))
    c = k.mix(k.op('MULTIPLY', k.soglia(k.rumore(k.pos, .7, 5), .55, .68), .3), c, tinta('#6f7455')); return k.fine(c, .95, 0, k.rumore(k.pos, 5, 3), .3, .03)
MATERIALI['sacco'] = tela_sacco
def passerella(k, x0, y0, x1, y1, w=1.0, z=.12, mat='legno', passo=.3):
    """Camminamento di assi trasversali"""
    a, b = V((x0, y0, z)), V((x1, y1, z)); L = (b-a).length; d = (b-a).normalized(); n = round(L/passo); rz = math.atan2(d.y, d.x)
    for sg in (-1, 1): s = V((-d.y, d.x, 0))*sg*w*.33; k.trave('legno_sc', a+s-Z*.08, b+s-Z*.08, .1)
    for i in range(n): k.box(mat, a.lerp(b, (i+.5)/n), (L/n-.05, w*k.r.uniform(.93, 1.05), .05), rz+k.r.uniform(-.04, .04))
def scala_pioli(k, a, b, w=.5, mat='metallo', n=None, r=.045, lato=None):
    a, b = V(a), V(b); d = b-a; s = V(lato) if lato else d.cross(Z).normalized(); n = n or round(d.length/.4)
    for sg in (-1, 1): k.cil(mat, a+s*sg*w/2, b+s*sg*w/2, r, n=6)
    for i in range(1, n): p = a.lerp(b, i/n); k.cil(mat, p-s*w/2, p+s*w/2, r*.8, n=6)
def gradini(k, x, y, w, n, dz, passo=.35, verso=1, mat='legno'):
    """Scaletta che scende verso +y (verso=1) o -y"""
    for i in range(n): k.box(mat, (x, y+verso*passo*(i+.5), dz*(n-i)-dz*.3), (w, passo-.05, .1)); k.box('legno_sc', (x, y+verso*passo*(i+.5), dz*(n-i)/2-.1), (w*.9, passo*.6, dz*(n-i)-.1))

OGGETTI = {}
R4, R8, Q4, R2, SENZA = (0, 45, 90, 135), tuple(range(0, 360, 45)), (0, 90, 180, 270), (0, 90), (None,)
def oggetto(nome, rot, gruppo=1, **opz):
    def reg(f): OGGETTI[nome] = dict(f=f, rot=rot, gruppo=gruppo, **opz); return f
    return reg

# ================================================================== (1) EDIFICI
def arco(k, mat, w, h, y0, y1, z0=0.0, file=3, passo=.42, sbieco=None, disord=1.0):
    """Volta di lamiera a mezza ellisse con costole trasversali; sbieco = arretramento del colmo sull'ultimo tratto"""
    La = PI*(w/2+h)/4; Ly = y1-y0
    for sg in (-1, 1):
        def f(u, v, s=sg):
            t = min(v/La, 1.02)*PI/2; y = y0+u
            if sbieco: y = y0 + u/Ly*(Ly*(1-math.cos(t)*sbieco))
            return V((s*w/2*math.sin(t), y, z0+h*math.cos(t))), V((s*math.sin(t)/(w/2), 0, math.cos(t)/h)).normalized()
        k.fogli(mat, f, Ly, La, passo, 3, file, .05, 5, disord)
        k.sup('buio', lambda u, v: f(u*Ly, v*La)[0]*1.0 - V((0, 0, .12)), 6, 12)
def cordonatura(k, w, h, ys, z0=0.0, mat='metallo', r=.06, su=.07):
    for y in ys: k.tubo(mat, [V(((w/2+su)*math.cos(PI*i/20), y, z0+(h+su)*math.sin(PI*i/20))) for i in range(21)], r, 6)
def abbaino(k, sg, y, w, h, largo=1.5, z=1.75, fuori=.35, mat='lam_chiara'):
    """Finestra sporgente dalla volta: tettino piano inclinato, spallette e vetro"""
    xe = w/2*math.sqrt(max(0, 1-(z/h)**2)); zt = min(h*.97, z+.45); xi = w/2*math.sqrt(max(0, 1-(zt/h)**2))-.15
    k.fogli(mat, falda((sg*xi, y-largo/2-.12, zt+.10), (0, 1, 0), (sg*(xe+fuori-xi), 0, z-zt-.02)), largo+.24, math.hypot(xe+fuori-xi, .4), .3, 3, 1, .03)
    k.box('vetro', (sg*(xe+fuori-.12), y, z-.4), (.06, largo-.1, .8)); k.box('legno_bianco', (sg*(xe+fuori-.04), y, z-.82), (.22, largo+.1, .1))
    for s2 in (-1, 1): k.box('legno_bianco', (sg*(xe+fuori/2-.2), y+s2*largo/2, z-.35), (fuori+.5, .08, .8))
def lucernari(k, f, Lu, posti, mat='vetro'):
    """Lastre traslucide appoggiate sulla copertura f(u,v): posti = (u,v,du,dv)"""
    for u, v, du, dv in posti:
        P = []; U = []
        for b in range(5):
            for a in (0, 1): p, n = f(u+(a-.5)*du, v+(b/4-.5)*dv); P.append(p+n*.10); U.append((a*du, b/4*dv))
        k.metti(mat, P, [(2*b, 2*b+1, 2*b+3, 2*b+2) for b in range(4)], U, True)
        for (a0, b0), (a1, b1) in (((0, 0), (1, 0)), ((0, 1), (1, 1)), ((0, 0), (0, 1)), ((1, 0), (1, 1)), ((.5, 0), (.5, 1))):
            q = [f(u+(a0+(a1-a0)*t/3-.5)*du, v+(b0+(b1-b0)*t/3-.5)*dv) for t in range(4)]; k.tubo('metallo_sc', [p+n*.12 for p, n in q], .045, 5)

@oggetto('quonset_01', R4)
def quonset_01(k):
    w, h, y0, y1 = 6, 3.0, -7.4, 7.4
    for sg in (-1, 1): k.box('cemento', (sg*3.1, 0, .12), (.45, 15, .24))
    arco(k, [('lam_chiara', 9), ('lam_chiara2', 1.6), ('lam_nuda', 1)], w, h, y0, y1, file=3); cordonatura(k, w, h, (y0, y1), mat='legno_bianco', r=.08)
    for y in (y0+.35, y1-.35): k.metti('legno_verde', [(3*math.cos(PI*i/16), y, 3*math.sin(PI*i/16)) for i in range(17)], [tuple(range(17))], [(math.cos(PI*i/16)*3, math.sin(PI*i/16)*3) for i in range(17)])
    k.box('colmo_ch', (0, 0, 3.10), (.5, 14.7, .07)); aeratore(k, 0, 3.4, 3.1); aeratore(k, 0, -3.4, 3.1); camino(k, 1.35, 5.6, 2.62, 1.0)
    for sg in (-1, 1):
        for y in (-4.6, 0, 4.6): abbaino(k, sg, y, w, h)
    # ingresso con tettuccio e pedana; bidone dell'acqua
    k.fogli('lam_verde', falda((-1.1, 7.35, 2.45), (1, 0, 0), (0, 1.1, -.25)), 2.2, 1.1, .3, 3, 1, .03); passerella(k, 0, 7.5, 0, 9.0, 1.6, .16)
    for sg in (-1, 1): k.trave('legno', (sg*1.0, 8.35, 0), (sg*1.0, 8.35, 2.2), .1)
    fusto(k, 2.0, 7.85, 0, 'ver_oliva'); cassa(k, -2.0, 7.9, 0, (.9, .7, .6), .2); cassa(k, 1.7, -7.95, 0, (1.1, .8, .7), -.1, 'legno_verde')

@oggetto('quonset_02', R4)
def quonset_02(k):
    w, h, y0, y1 = 12, 5.4, -14.8, 14.8
    for sg in (-1, 1): k.box('cemento', (sg*6.1, 0, .15), (.6, 30, .3))
    arco(k, [('lam_verde', 9), ('lam_verde2', 1.8), ('lam_nuda', .5)], w, h, y0, y1, file=5, passo=.45); cordonatura(k, w, h, (y0, y1), mat='legno_bianco', r=.1)
    cordonatura(k, w, h, (-7.4, 0, 7.4), mat='colmo_ve', r=.07, su=.05)
    for y in (y0+.5, y1-.5): k.metti('lam_verde2', [(6*math.cos(PI*i/20), y, h*math.sin(PI*i/20)) for i in range(21)], [tuple(range(21))], [(math.cos(PI*i/20)*6, math.sin(PI*i/20)*3) for i in range(21)])
    k.box('colmo_ve', (0, 0, h+.09), (.7, 29.4, .10))
    for y in (-11, -3.7, 3.7, 11): aeratore(k, 0, y, h+.1, .6)
    La = PI*(w/2+h)/4
    for sg in (-1, 1):
        f = lambda u, v, s=sg: (V((s*w/2*math.sin(v/La*PI/2), y0+u, h*math.cos(v/La*PI/2))), V((s*math.sin(v/La*PI/2)/(w/2), 0, math.cos(v/La*PI/2)/h)).normalized())
        lucernari(k, f, 29.6, [(u, 2.6, 1.3, 2.2) for u in (3.7, 11.1, 18.5, 25.9)])
        for y in (-11, 0, 11): abbaino(k, sg, y, w, h, 2.2, 2.3, .5, 'lam_verde')
    camino(k, -2.4, -13, 4.85, 1.3, .2)
    k.fogli('lam_chiara', falda((-2.2, 14.7, 3.9), (1, 0, 0), (0, 1.5, -.35)), 4.4, 1.55, .4, 3, 1, .04)
    k.box('cemento_ch', (0, 16.3, .06), (6, 3.4, .12), rast=.05)
    for sg in (-1, 1): k.trave('legno', (sg*2.1, 16.1, 0), (sg*2.1, 16.1, 3.5), .13); fusto(k, sg*4.2, 15.6, 0, 'ver_oliva')
    fusto(k, 5.0, 15.4, 0, 'ver_grigio'); cassa(k, -5.1, 15.7, 0, (1.2, .9, .8), .15); cassa(k, -3.6, 16.6, 0, (1.1, 1.1, .7), .6, 'legno')
    # gruppo elettrogeno con tettoia sul fianco
    k.box('ver_verde', (7.3, -10.5, .7), (1.1, 2.4, 1.2)); k.cil('metallo_sc', (7.3, -9.8, 1.3), (7.3, -9.8, 2.0), .12); k.box('metallo_sc', (7.3, -11.1, 1.34), (.8, .8, .08)); k.tubo('metallo_sc', [(6.8, -10.5, .9), (6.0, -10.5, 1.3)], .07)

@oggetto('hangar_01', R8)
def hangar_01(k):
    w, h, y0, y1, bocca = 32.6, 10.5, -18.8, 17.6, 4.6; lam = [('lam_mim', 14), ('lam_verde2', .7), ('lam_nuda', .25)]
    # platea: scura e in ombra dentro la bocca, chiara fuori
    k.prisma('platea_hangar', [(-15.9, 9), (15.9, 9), (16.6, 21), (-16.6, 21)], 0, .10)
    arco(k, lam, w, h, y0, y1-bocca, file=7, passo=.55); arco(k, lam, w, h, y1-bocca, y1, file=7, passo=.55, sbieco=.86)
    # costoloni esterni, contrafforti di cemento
    ys = [y0+(y1-bocca-y0)*i/6 for i in range(7)]; cordonatura(k, w, h, ys, mat='colmo_ve', r=.13, su=.06)
    k.tubo('colmo_ve', [V(((w/2+.1)*math.cos(PI*i/28), y1-bocca*.86*math.sin(PI*i/28)+.02, (h+.12)*math.sin(PI*i/28))) for i in range(29)], .22, 8)
    for sg in (-1, 1):
        k.box('cemento', (sg*16.5, -.6, .25), (.8, 36.4, .5))
        for y in ys: k.box('cemento_ch', (sg*16.65, y, .6), (1.1, 1.3, 1.2), rast=.18)
    # camminamento di colmo con aspiratori
    k.box('colmo_ve', (0, -2.9, h+.14), (1.5, 31.4, .14)); passerella(k, .0, -18.2, 0, 12.4, .8, h+.34, 'legno', .5)
    for y in (-15.5, -9.7, -3.9, 1.9, 7.7): aeratore(k, -1.6, y, h-.02, .8, 'colmo_ve')
    La = PI*(w/2+h)/4
    for sg in (-1, 1):
        f = lambda u, v, s=sg: (V((s*w/2*math.sin(v/La*PI/2), y0+u, h*math.cos(v/La*PI/2))), V((s*math.sin(v/La*PI/2)/(w/2), 0, math.cos(v/La*PI/2)/h)).normalized())
        lucernari(k, f, 31.8, [(u, v, 1.5, 2.8) for u in (5.3, 10.6, 15.9, 21.2, 26.5) for v in (7.4,)])
    # testata posteriore, ante scorrevoli aperte ai lati della bocca, binario
    k.metti('lam_verde', [(w/2*math.cos(PI*i/24), y0+.4, h*math.sin(PI*i/24)) for i in range(25)], [tuple(range(25))], [(math.cos(PI*i/24)*16, math.sin(PI*i/24)*10) for i in range(25)])
    for sg in (-1, 1):
        for j in range(3): k.box('lam_verde2' if j == 1 else 'lam_verde', (sg*(13.4+j*.9), 18.1+j*.42, 3.6), (4.6, .24, 7.2))
        k.box('metallo_sc', (sg*14.6, 18.5, 7.35), (6.6, 1.5, .22))
    for y in (18.1, 18.5, 18.9): k.box('metallo_sc', (0, y, .12), (32.6, .1, .06))
    for x, y, m in ((-14.6, 20.2, 'ver_oliva'), (-13.8, 20.3, 'ver_grigio'), (-14.2, 19.6, 'ver_oliva')): fusto(k, x, y, .1, m)
    cassa(k, 13.6, 20.1, .1, (1.5, 1.1, .9), .1); cassa(k, 15.1, 20.0, .1, (1.1, 1.0, .8), -.2, 'legno_verde')
def platea_hangar(n):
    k = Nodi(n); p = k.rumore(k.pos, .4, 6, .65); c = k.mix(k.soglia(p, .3, .7), tinta('#8f8b7f'), tinta('#b0ab9c'))
    c = k.moltiplica(c, k.op('SUBTRACT', 1.0, k.op('MULTIPLY', k.op('MAXIMUM', k.righe(k.x, 4.0, .12), k.righe(k.y, 4.0, .12)), .35)))
    c = k.mix(k.op('MULTIPLY', k.soglia(k.rumore(k.pos, .55, 5), .57, .7), .55), c, tinta('#55534c'))
    ombra = k.soglia(k.op('MULTIPLY_ADD', k.op('ABSOLUTE', k.x), .06, k.y), 14.0, 19.2); return k.fine(k.moltiplica(c, k.fra(ombra, .045, 1.0)), .9)
MATERIALI['platea_hangar'] = platea_hangar

@oggetto('hangar_02', R4)
def hangar_02(k):
    w, zg, zc = 24, 5.4, 8.8; lam = [('lam_chiara', 10), ('lam_chiara2', 2), ('lam_rugg', .25), ('lam_nuda', .8)]
    k.box('cemento_ch', (0, .8, .06), (23.6, 32.4, .12), rast=.05)
    due_falde(k, lam, w, -15, 15, zg, zc, file=5, passo=.5)
    k.box('legno_verde', (0, 14.4, 2.6), (22.8, .2, 5.2)); k.box('legno_verde', (0, -14.4, 2.6), (22.8, .2, 5.2))
    # lanternino di colmo rialzato
    for sg in (-1, 1):
        k.box('vetro', (sg*1.15, 0, zc+.25), (.08, 21, .7)); k.fogli('lam_chiara', falda((0, -11, zc+1.0), (0, 1, 0), (sg*1.75, 0, -.5)), 22, 1.8, .5, 3, 1, .04)
        for y in np.linspace(-10.5, 10.5, 8): k.trave('legno_bianco', (sg*1.2, y, zc-.3), (sg*1.2, y, zc+.62), .12)
    k.box('colmo_ch', (0, 0, zc+1.05), (.45, 22.2, .1)); L = math.hypot(12, zc-zg)
    for sg in (-1, 1):
        f = falda((0, -15, zc), (0, 1, 0), (sg*12, 0, zg-zc)); lucernari(k, f, 30, [(u, 7.3, 1.5, 2.6) for u in (3.6, 9.4, 15.2, 21, 26.6)])
        for y in (-14.6, -5, 5, 14.6): k.cil('metallo', (sg*12.15, y, 0), (sg*12.15, y, zg-.1), .1, n=8)
    camino(k, 6.2, -11.8, zc-6.2*.283, 1.6, .24); aeratore(k, -6, 9.5, zc-6*.283, .6); aeratore(k, -6, -9.5, zc-6*.283, .6)
    # pensilina del portone, tettoia laterale con materiali
    k.fogli('lam_verde', falda((-4.5, 14.9, 4.9), (1, 0, 0), (0, 2.3, -.5)), 9, 2.3, .45, 3, 1, .04)
    for x in (-4.3, 0, 4.3): k.trave('legno', (x, 17.0, 0), (x, 17.0, 4.4), .16)
    k.fogli([('lam_verde', 5), ('lam_verde2', 2)], falda((12.0, -9, 3.6), (0, 1, 0), (3.0, 0, -.7)), 11, 3.05, .45, 3, 2, .04)
    for y in np.linspace(-8.7, 1.7, 5): k.trave('legno', (14.8, y, 0), (14.8, y, 2.85), .14)
    for i, (x, y, m) in enumerate(((13.0, 3.0, 'ver_oliva'), (13.8, 2.9, 'ver_oliva'), (13.4, 3.7, 'ver_grigio'), (13.0, 4.5, 'ver_oliva'))): fusto(k, x, y, 0, m)
    cassa(k, 13.3, 6.2, 0, (1.4, 1.8, 1.0), .08); cassa(k, 13.4, 6.4, 1.0, (.9, 1.0, .6), .4, 'legno_verde'); cassa(k, -8, 16.6, .1, (1.6, 1.2, .9), -.12); cassa(k, -9.6, 16.5, .1, (1.1, 1.1, .8), .3, 'legno')

def baracca(k, w, l, zg, zc, lam, colmo, sporto=.55, file=2, porta=1, imposte=3, camini=(), veranda=0.0, mat_tab='legno_grigio'):
    """Baracca di legno a due falde: imposte ribaltate sui fianchi, portico, scaletta"""
    W, Lt = w+2*sporto, l+2*sporto*.8; k.box(mat_tab, (0, 0, zg/2), (w, l, zg)); due_falde(k, lam, W, -Lt/2, Lt/2, zg, zc, file=file, colmo=colmo)
    m = (zc-zg)/(W/2)
    for x, y in camini: camino(k, x, y, zc-abs(x)*m, 1.1)
    for sg in (-1, 1):             # imposte aperte: sporgono oltre la gronda, piu' in basso
        for i in range(imposte):
            y = -l/2+l*(i+.5)/imposte; a = V((sg*(w/2+.02), y, zg-.55)); b = a+V((sg*1.15, 0, -.35))
            n = 5
            for j in range(n): k.box(mat_tab, a.lerp(b, .5)+V((0, (j+.5-n/2)*.4, 0)), (1.2, .36, .06), M=Matrix.Rotation(sg*.295, 3, 'Y'))
            for s2 in (-1, 1): k.trave('legno_sc', (sg*(w/2+.05), y+s2*.85, 1.1), b+V((0, s2*.85, 0)), .07)

@oggetto('baracca_01', R4)
def baracca_01(k):
    baracca(k, 6, 17, 2.7, 4.3, [('lam_chiara', 9), ('lam_chiara2', 2.4), ('lam_rugg', .3), ('lam_verde2', .4)], 'colmo_ch', camini=((1.3, 5.2), (-1.3, -5.0)), imposte=4)
    aeratore(k, 0, 0, 4.35, .45)
    k.fogli('lam_verde', falda((-1.7, 9.0, 2.65), (1, 0, 0), (0, 2.0, -.45)), 3.4, 2.0, .38, 3, 1, .04)
    for x in (-1.55, 1.55): k.trave('legno_bianco', (x, 10.8, 0), (x, 10.8, 2.2), .13)
    k.box('legno', (0, 9.9, .3), (3.2, 2.0, .1)); gradini(k, 0, 10.9, 1.8, 2, .16); passerella(k, 0, 11.6, 0, 12.8, 1.2, .08)
    k.cil('legno', (2.6, 9.5, 0), (2.6, 9.5, 1.1), .5, n=14); k.cil('buio', (2.6, 9.5, 1.1), (2.6, 9.5, 1.11), .42, n=14); cassa(k, -2.7, 9.5, 0, (.9, .9, .7), .1)
    gradini(k, 0, -9.0, 1.4, 2, .16, verso=-1)

@oggetto('baracca_02', R4)
def baracca_02(k):
    lam = [('lam_verde', 9), ('lam_verde2', 2.2), ('lam_nuda', .4)]; w, l, zg, zc, g = 8, 12, 2.9, 4.9, .55; W, L = w/2+g, l/2+g; yc = L-W*.95
    k.box('legno_verde', (0, 0, zg/2), (w, l, zg)); Lf = math.hypot(W, zc-zg)
    # tetto a padiglione: due falde lunghe tagliate a trapezio e due testate triangolari
    for sg in (-1, 1):
        def f(u, v, s=sg): t = v/Lf; a = yc+(L-yc)*t; return V((s*W*t, (u/(2*L)*2-1)*a, zc-(zc-zg)*t)), V((s*(zc-zg), 0, W)).normalized()
        k.fogli(lam, f, 2*L, Lf, .42, 3, 2); Lt = math.hypot(L-yc, zc-zg)
        def h(u, v, s=sg): t = v/Lt; return V(((u/(2*W)*2-1)*W*t, s*(yc+(L-yc)*t), zc-(zc-zg)*t)), V((0, s*(zc-zg), L-yc)).normalized()
        k.fogli(lam, h, 2*W, Lt, .42, 3, 2)
        for s2 in (-1, 1): k.trave('colmo_ve', (0, sg*yc, zc+.06), (s2*W, sg*L, zg+.08), .36, .12); k.cil('metallo', (sg*(W+.1), s2*0-L, zg-.06), (sg*(W+.1), L, zg-.06), .1, n=8)
        k.cil('metallo', (-W, sg*(L+.1), zg-.06), (W, sg*(L+.1), zg-.06), .1, n=8)
    k.box('colmo_ve', (0, 0, zc+.08), (.5, 2*yc+.3, .12)); camino(k, -1.8, 2.2, zc-1.8*.44, 1.2); aeratore(k, 0, -.8, zc+.1, .5)
    # veranda sul lato destro, piu' bassa: riceve l'ombra della gronda
    k.fogli([('lam_chiara', 6), ('lam_chiara2', 2)], falda((4.35, -4.6, 2.5), (0, 1, 0), (2.5, 0, -.45)), 9.2, 2.55, .42, 3, 1); k.box('legno', (5.6, 0, .25), (2.9, 9.6, .1))
    for y in np.linspace(-4.4, 4.4, 5): k.trave('legno_bianco', (6.75, y, 0), (6.75, y, 2.1), .13)
    for i in range(2): k.box('legno', (7.35+i*.35, 0, .17-i*.1), (.32, 1.8, .08))
    k.cil('ver_verde', (-3.0, 7.3, 0), (-3.0, 7.3, 1.7), .75, n=18); k.cil('metallo_sc', (-3.0, 7.3, 1.7), (-3.0, 7.3, 1.8), .25, n=10); cassa(k, 2.4, 7.2, 0, (1.3, .9, .8), .1); cassa(k, 3.6, 7.3, 0, (.8, .8, .6), -.3, 'legno'); gradini(k, 0, 6.05, 1.6, 2, .18)

@oggetto('baracca_03', R4)
def baracca_03(k):
    baracca(k, 5.4, 7.6, 2.4, 3.8, [('lam_verde2', 6), ('lam_verde', 4), ('lam_chiara2', 1.0), ('lam_rugg', .5)], 'colmo_ve', camini=((-1.2, -2.3),), imposte=2, mat_tab='legno', file=2)
    k.box('legno', (0, 4.95, .25), (5.0, 1.7, .1)); k.fogli([('lam_chiara2', 1), ('lam_verde2', 1)], falda((-2.6, 4.2, 2.3), (1, 0, 0), (0, 1.5, -.3)), 5.2, 1.5, .4, 3, 1)
    for x in (-2.4, 0, 2.4): k.trave('legno', (x, 5.6, 0), (x, 5.6, 2.0), .12)
    gradini(k, .9, 5.8, 1.3, 2, .14); cassa(k, -3.5, 3.4, 0, (.8, 1.2, .7), .1); fusto(k, 3.5, -3.2, 0, 'ver_grigio'); fusto(k, 3.55, -2.4, 0, 'ver_oliva'); k.sup('tela_oliva', lambda u, v: (2.95+1.15*u, 1.2+2.3*v, 1.0*(1-u**2)*(.85+.15*math.sin(v*9))), 6, 10, 1.3, 2.3)

# ================================================================== (1) TENDE
def rn(x, y, z=0.0, s=1.0): return mnoise.noise(V((x*s, y*s, z+7.3)))
def tirante(k, a, b): k.tubo('corda', [a, b], .035, 5); k.cil('legno_sc', V(b)-Z*.1, V(b)+V((0, 0, .28)), .06, n=6)
def telo_tetto(k, mat, a, b, r, zg, zc, cad=.16, punte=2, pali=0, seme=0.0):
    """Tetto di tenda: rettangolo 2a x 2b in gronda, colmo lungo 2r su y; la tela cade fra i punti tirati e fa grinze"""
    def lato(P0, P1, C0, C1, np_, lu):
        P0, P1, C0, C1 = map(V, (P0, P1, C0, C1)); lv = ((P0+P1)/2-(C0+C1)/2).length
        def f(u, v):
            e = P0.lerp(P1, u); c = C0.lerp(C1, u); p = c.lerp(e, v); sm = abs(math.sin(PI*u*np_))
            p = p - (e-c).normalized()*V((1, 1, 0)).length*0 ; dentro = V((-e.x, -e.y, 0)).normalized()
            p += dentro*cad*1.1*sm*v**2; p.z -= cad*sm*(.35+.65*v)*math.sin(PI*min(v, .8)*.62) + .10*math.sin(PI*v)
            if pali: p.z -= .22*abs(math.sin(PI*pali*u))*(1-v)**1.5
            p.z += .10*rn(p.x, p.y, seme, 1.3)*min(1, v*4) + .05*rn(p.x, p.y, seme, 3.1); return p
        k.sup(mat, f, max(10, int(lu*5)), max(10, int(lv*5)), lu, lv)
    c0, c1 = (0, -r, zc), (0, r, zc)
    lato((a, -b, zg), (a, b, zg), c0, c1, punte, 2*b); lato((-a, b, zg), (-a, -b, zg), c1, c0, punte, 2*b)
    q = max(1, round(punte*a/b)); lato((a, b, zg), (-a, b, zg), c1, c1, q, 2*a); lato((-a, -b, zg), (a, -b, zg), c0, c0, q, 2*a)
    for sx in (-1, 1):
        for sy in (-1, 1): k.tubo(mat, [V((0, sy*r, zc+.03)).lerp(V((sx*a, sy*b, zg+.05)), t)-Z*.08*math.sin(PI*t) for t in np.linspace(0, 1, 7)], .055, 5)
    k.prisma(mat, [(-a+.25, -b+.25), (a-.25, -b+.25), (a-.25, b-.25), (-a+.25, b-.25)], 0, zg-.12)

@oggetto('tenda_01', (0, 45))
def tenda_01(k):
    telo_tetto(k, 'tela_oliva', 2.5, 2.5, .02, 1.5, 3.5, punte=1); k.cil('tela_sabbia', (0, 0, 3.42), (0, 0, 3.62), .42, .16, n=10); k.cil('legno', (0, 0, 3.4), (0, 0, 3.95), .07, n=6)
    for sx in (-1, 1):
        for sy in (-1, 1): tirante(k, (sx*2.45, sy*2.45, 1.5), (sx*3.5, sy*3.5, 0))
        tirante(k, (sx*2.4, 0, 1.45), (sx*3.7, .1, 0)); tirante(k, (sx*.9, -2.45, 1.45), (sx*1.0, -3.7, 0)); tirante(k, (sx*.95, 4.0, 1.85), (sx*1.7, 4.9, 0)); k.cil('legno', (sx*.95, 3.95, 0), (sx*.95, 3.95, 1.95), .06, n=6)
    k.sup('tela_oliva', lambda u, v: ((u-.5)*2*(1.0+.12*(1-v)), 2.35+1.65*v, 1.72+.16*v-.16*math.sin(PI*v)-.10*math.sin(PI*u)*v+.05*rn(u*3, v*3)), 10, 10, 2.1, 1.7); passerella(k, 0, 3.0, 0, 5.0, 1.1, .08)
    cassa(k, -2.0, 3.3, 0, (.9, .7, .5), .2, 'legno_verde')

@oggetto('tenda_02', (0, 45))
def tenda_02(k):
    telo_tetto(k, 'tela_sabbia', 2.5, 2.7, 1.1, 1.5, 3.2, punte=2, seme=5.0)
    k.sup('tela_oliva', lambda u, v: (.25+1.1*u+.1*v, -1.4+1.0*v-.12*u, 3.33-(.25+1.1*u)*.64+.05), 4, 4, 1.1, 1.0)     # rattoppo
    for sx in (-1, 1):
        for y in (-2.6, 0, 2.6): tirante(k, (sx*2.45, y, 1.5), (sx*3.7, y*1.12, 0))
        tirante(k, (sx*.9, -2.65, 1.5), (sx*1.1, -3.9, 0)); tirante(k, (sx*1.45, 4.6, 1.9), (sx*2.2, 5.4, 0)); k.cil('legno', (sx*1.45, 4.55, 0), (sx*1.45, 4.55, 2.0), .06, n=6)
    k.sup('tela_sabbia', lambda u, v: ((u-.5)*2*1.5, 2.45+2.15*v, 1.75+.14*v-.2*math.sin(PI*v)-.12*math.sin(PI*u)*v+.05*rn(u*4, v*4, 3)), 12, 12, 3, 2.2)
    k.box('legno', (.9, 5.1, .42), (1.0, .6, .06), .1); fusto(k, -1.9, 4.4, 0, 'ver_oliva', .3, .8); cassa(k, 3.0, 1.4, 0, (.7, .9, .5), .1)

@oggetto('tenda_grande_01', R4)
def tenda_grande_01(k):
    telo_tetto(k, 'tela_verde', 3, 8, 6.4, 1.8, 3.7, .2, punte=6, pali=4)
    for y in (-6.4, -3.2, 0, 3.2, 6.4): k.cil('legno', (0, y, 3.5), (0, y, 4.05), .07, n=6); k.cil('tela_grigia', (0, y, 3.62), (0, y, 3.78), .3, .12, n=8)
    for i in range(7):
        y = -8+16*i/6
        for sx in (-1, 1): tirante(k, (sx*2.95, y, 1.8), (sx*(4.3+k.r.uniform(-.1, .1)), y*1.03, 0))
    for sy in (-1, 1):
        for x in (-1.6, 1.6): tirante(k, (x, sy*7.9, 1.8), (x*1.15, sy*9.3, 0))
    k.sup('tela_verde', lambda u, v: ((u-.5)*2.6, 7.7+1.9*v, 2.05+.1*v-.18*math.sin(PI*v)-.1*math.sin(PI*u)*v), 10, 10, 2.6, 1.9)
    for x in (-1.25, 1.25): k.cil('legno', (x, 9.55, 0), (x, 9.55, 2.2), .06, n=6)
    k.sup('tela_sabbia', lambda u, v: (-.3-1.5*u, -3.6+1.7*v, 3.70-(.3+1.5*u)*.62-.05*math.sin(PI*v)), 6, 6, 1.5, 1.7); camino(k, 1.3, -5.2, 2.95, .9, .13)
    cassa(k, -3.4, 6.2, 0, (.8, 1.1, .6), .1); cassa(k, -3.5, 4.9, 0, (.8, .9, .5), -.2, 'legno_verde'); fusto(k, 3.5, -6.7, 0, 'ver_oliva', .32, .85)

# ================================================================== (1) SERBATOI, TORRI
def tetto_conico(k, mat, r, z0, z1, anelli, spicchi):
    """Tetto a piastre saldate: ogni piastra e' un'isola con le giunzioni scure ai bordi"""
    for j in range(anelli):
        ra, rb = r*j/anelli, r*(j+1)/anelli; n = max(6, round(spicchi*(j+1)/anelli)); f0 = k.r.random()*6
        for i in range(n):
            P, U, G = [], [], []; alza = k.r.uniform(0, .015)
            for b in range(3):
                for a in range(5):
                    t = f0+2*PI*(i+a/4)/n; q = ra+(rb-ra)*b/2; P.append((q*math.cos(t), q*math.sin(t), z1-(z1-z0)*q/r+alza)); U.append((t*q, q)); G.append((a/4 if j else .5, b/2 if j or b else .5))
            k.metti(mat, P, [(b*5+a, (b+1)*5+a, (b+1)*5+a+1, b*5+a+1) for b in range(2) for a in range(4)], U, True, G)
def ringhiera(k, punti, h=1.0, mat='metallo', r=.045, montanti=True, chiusa=False):
    P = [V(p) for p in punti]; P = P+[P[0]] if chiusa else P
    for q in (h, h*.5): k.tubo(mat, [p+Z*q for p in P], r, 5)
    if montanti:
        for p in P: k.cil(mat, p, p+Z*h, r, n=5, tappi=False)
def cerchio(r, z, n, a0=0.0, a1=2*PI, chiuso=False): return [V((r*math.cos(a0+(a1-a0)*i/n), r*math.sin(a0+(a1-a0)*i/n), z)) for i in range(n+(0 if chiuso else 1))]

@oggetto('serbatoio_01', SENZA)
def serbatoio_01(k):
    r, h = 6.0, 6.6; k.cil('cemento', (0, 0, 0), (0, 0, .25), 6.6, n=48); k.cil('ver_grigio', (0, 0, 0), (0, 0, h), r, n=64, tappi=False); tetto_conico(k, 'ver_chiaro', r+.12, h, h+1.0, 3, 16)
    k.tubo('ver_grigio', cerchio(r+.12, h+.02, 64), .10, 6)
    for z in (1.6, 3.3, 5.0): k.tubo('metallo', cerchio(r+.03, z, 64), .05, 5)
    # scala a chiocciola sul fianco (lato al sole) e ballatoio
    a0, a1, n = math.radians(245), math.radians(140), 26
    for i in range(n):
        t = a0+(a1-a0)*i/n; z = .3+(h-.2)*i/n; c = V((math.cos(t), math.sin(t), 0)); k.box('metallo', c*(r+.62)+Z*z, (.95, .34, .07), t)
    for q in (.5, 1.0): k.tubo('ver_chiaro', [V(((r+1.08)*math.cos(a0+(a1-a0)*i/n), (r+1.08)*math.sin(a0+(a1-a0)*i/n), .3+(h-.2)*i/n+q)) for i in range(n+1)], .05, 5)
    c = V((math.cos(a1), math.sin(a1), 0)); k.box('metallo', c*(r+.45)+Z*(h+.05), (1.3, 1.4, .08), a1)
    ringhiera(k, cerchio(r-.1, h+.03, 36, chiuso=True), 1.0, 'ver_chiaro', .045, chiusa=True)
    m = V((math.cos(a1), math.sin(a1), 0)); a = m*(r-.4); passo = [a.lerp(m*.7, i/11) for i in range(12)]
    for p in passo: k.box('metallo', p+Z*(h+1.0-(p.length/r)+.10), (.36, .8, .07), a1)
    s = V((-m.y, m.x, 0))*.45
    for sg in (-1, 1): k.tubo('ver_chiaro', [p+s*sg+Z*(h+1.9-(p.length/r)) for p in passo[::3]+[passo[-1]]], .045, 5)
    k.cil('metallo', (0, 0, h+.9), (0, 0, h+1.3), .55, n=18); k.cil('metallo_sc', (0, 0, h+1.3), (0, 0, h+1.42), .68, n=18)
    for x, y, q in ((2.6, -2.2, .42), (-2.9, -2.6, .34), (3.4, 2.0, .28)): z = h+1-math.hypot(x, y)/r; k.cil('ver_grigio', (x, y, z-.1), (x, y, z+.28), q, n=14); k.cil('metallo_sc', (x, y, z+.28), (x, y, z+.34), q*1.25, n=14)
    k.tubo('metallo', [(5.6, -2.4, .6), (8.0, -3.4, .6), (8.6, -3.4, .1)], .16, 8); k.cil('metallo_sc', (7.1, -3.03, .5), (7.1, -3.03, 1.2), .1, n=8); k.cil('ver_verde', (7.1, -3.03, 1.2), (7.1, -3.03, 1.26), .34, n=12)

@oggetto('serbatoio_02', SENZA)
def serbatoio_02(k):
    r, h = 3.5, 5.0; k.cil('cemento', (0, 0, 0), (0, 0, .25), 3.95, n=36); k.cil('ver_verde', (0, 0, 0), (0, 0, h), r, n=48, tappi=False); tetto_conico(k, 'ver_verde', r+.1, h, h+.75, 2, 10)
    k.tubo('ver_verde', cerchio(r+.1, h+.02, 48), .09, 6); ringhiera(k, cerchio(r-.15, h+.05, 7, 1.9, 3.9), .95, 'metallo', .045)
    a = math.radians(160); c = V((math.cos(a), math.sin(a), 0)); scala_pioli(k, c*(r+.45), c*(r+.3)+Z*(h+.9), .6, 'metallo', lato=(-c.y, c.x, 0)); k.cil('metallo', (0, 0, h+.6), (0, 0, h+1.0), .4, n=14); k.cil('metallo_sc', (0, 0, h+1.0), (0, 0, h+1.1), .52, n=14)
    for x, y, q in ((1.5, -1.3, .3), (-.9, -2.2, .24)): z = h+.75-math.hypot(x, y)/r*.75; k.cil('ver_oliva', (x, y, z-.1), (x, y, z+.3), q, n=12)
    k.tubo('metallo', [(2.9, 2.0, .5), (4.6, 3.1, .5)], .13, 8); k.box('ver_oliva', (4.7, 3.2, .45), (.8, .7, .9), .6); k.cil('ver_grigio', (4.1, 2.77, .5), (4.1, 2.77, 1.0), .22, n=10)

@oggetto('torre_01', R2)
def torre_01(k):
    zp = 8.4; b, t = 2.95, 2.0
    for sx in (-1, 1):
        for sy in (-1, 1): k.trave('palo', (sx*b, sy*b, 0), (sx*t, sy*t, zp), .34); k.box('cemento', (sx*b, sy*b, .15), (.7, .7, .3))
    q = lambda z: b+(t-b)*z/zp
    for z0, z1 in ((.3, 3.0), (3.0, 5.7), (5.7, 8.2)):
        a, c = q(z0), q(z1)
        for sx in (-1, 1):
            k.trave('legno', (sx*a, -a, z0), (sx*c, c, z1), .18); k.trave('legno', (sx*a, a, z0), (sx*c, -c, z1), .18); k.trave('legno', (-a, sx*a, z0), (c, sx*c, z1), .18); k.trave('legno', (a, sx*a, z0), (-c, sx*c, z1), .18)
            k.trave('legno', (sx*c, -c, z1), (sx*c, c, z1), .2); k.trave('legno', (-c, sx*c, z1), (c, sx*c, z1), .2)
    # piattaforma con parapetto, cabina arretrata e tettoia
    n = 18
    for i in range(n): k.box('legno', (-2.7+5.4*(i+.5)/n, 0, zp+.1), (5.4/n-.04, 5.4, .09))
    P = [(-2.65, -2.65), (0, -2.65), (2.65, -2.65), (2.65, 0), (2.65, 2.65), (0, 2.65), (-2.65, 2.65), (-2.65, 0)]
    for a, c in zip(P, P[1:]+P[:1]): k.trave('legno_bianco', (*a, zp+1.15), (*c, zp+1.15), .15, .09); k.trave('legno_bianco', (*a, zp+.65), (*c, zp+.65), .07, .12); k.trave('legno_bianco', (*a, zp), (*a, zp+1.15), .12)
    k.box('vetro', (0, 0, zp+1.3), (3.0, 3.0, 2.4)); g, zg, zc = 2.05, zp+2.7, zp+3.65; L = math.hypot(g, zc-zg)
    for i in range(4):
        with k.a(Matrix.Rotation(i*PI/2, 4, 'Z')):
            def f(u, v): t_ = max(v/L, .02); return V((g*t_, (u/(2*g)*2-1)*g*t_, zc-(zc-zg)*t_)), V((zc-zg, 0, g)).normalized()
            k.fogli([('lam_verde', 5), ('lam_verde2', 1)], f, 2*g, L, .4, 3, 1); k.trave('colmo_ve', (0, 0, zc+.05), (g, g, zg+.08), .24, .1)
    k.cil('metallo', (0, 0, zc), (0, 0, zc+.35), .28, n=10); k.cil('metallo', (1.3, -1.3, zg+.2), (1.3, -1.3, zc+2.6), .05, n=6); k.box('metallo_sc', (2.35, 2.35, zp+1.35), (.5, .5, .4), .8); k.cil('ver_chiaro', (2.35, 2.35, zp+1.5), (2.52, 2.55, zp+1.62), .26, n=12)
    # scala a rampe sul lato in basso
    for i in range(22):
        t_ = i/22; k.box('legno', (-2.7+5.2*(t_*2 % 1 if t_ < .5 else 1-(t_*2 % 1)), -3.35 if t_ < .5 else -2.95, .3+zp*t_), (.3, .75, .07))
    k.trave('legno_bianco', (-2.7, -3.75, 1.2), (2.5, -3.75, zp*.5+1.2), .09); k.trave('legno', (2.6, -3.7, 0), (2.6, -3.7, 5.2), .14); k.box('legno', (2.75, -3.15, zp*.5+.2), (.7, 1.2, .08))
    for x, y in ((-1.4, 1.2), (.2, 1.6), (1.5, .3)): cassa(k, x*.8, y*.9, 0, (.8, .7, .5), x)

@oggetto('cisterna_01', SENZA)
def cisterna_01(k):
    r, z0, z1 = 1.95, 5.2, 8.0; b, t = 2.45, 1.45
    for sx in (-1, 1):
        for sy in (-1, 1): k.trave('palo', (sx*b, sy*b, 0), (sx*t, sy*t, z0), .26); k.box('cemento', (sx*b, sy*b, .12), (.65, .65, .24))
    for z, w in ((0.4, 2.6), (2.6, 5.0)):
        a, c = b+(t-b)*z/z0, b+(t-b)*w/z0
        for sx in (-1, 1):
            for s2 in (-1, 1): k.trave('legno', (sx*a, -s2*a, z), (sx*c, s2*c, w), .13); k.trave('legno', (-s2*a, sx*a, z), (s2*c, sx*c, w), .13)
            k.trave('legno', (sx*c, -c, w), (sx*c, c, w), .16); k.trave('legno', (-c, sx*c, w), (c, sx*c, w), .16)
    for i in range(12): k.box('legno', (-2.15+4.3*(i+.5)/12, 0, z0+.1), (.31, 4.3*math.sqrt(max(.2, 1-((i+.5)/6-1)**2*.75)), .1))
    k.cil('legno_verde', (0, 0, z0+.15), (0, 0, z1), r, n=28, tappi=False)
    for z in (z0+.6, z0+1.5, z0+2.4): k.tubo('metallo_sc', cerchio(r+.04, z, 28), .05, 5)
    tetto_conico(k, 'ver_chiaro', r+.2, z1, z1+.75, 2, 10); k.cil('metallo', (0, 0, z1+.65), (0, 0, z1+1.0), .22, n=10); k.box('metallo', (-.75, .8, z1+.45), (.6, .6, .12), .8)
    scala_pioli(k, (-2.6, .3, 0), (-2.2, .3, z1+.3), .5, 'metallo', lato=(0, 1, 0)); k.tubo('metallo', [(.9, -1.2, z0+.2), (.9, -1.2, .4), (3.1, -2.6, .4)], .11, 8); k.box('cemento', (3.2, -2.7, .2), (.9, .9, .4), .5); fusto(k, 3.0, 1.5, 0, 'ver_oliva', .32)

# ================================================================== (1) CAPANNE E PALAFITTE
def ciuffi(k, mat, f, n, L=.85, w=.12, alza=.10, storto=.16, lungo_v=1.0):
    """Paglia: n ciuffi (strisce piegate) sulla superficie f(u,v), u,v in 0..1, dalla gronda al colmo"""
    R = k.r
    for i in range(n):
        u, v = R.random(), R.random()*1.0; l = L*R.uniform(.7, 1.25); p0 = f(u, v-l/lungo_v*.5); d = f(u, v+.01)-f(u, v-.01); s = f(u+.004, v)-f(u-.004, v)
        if d.length < 1e-6 or s.length < 1e-6: continue
        d, s = d.normalized(), s.normalized(); nr = d.cross(s); nr = nr if nr.z > 0 else -nr; d = (d+s*R.gauss(0, storto)).normalized(); s = nr.cross(d); ww = w*R.uniform(.6, 1.3)
        h0, h1 = R.uniform(.0, .03), alza*R.uniform(.4, 1.4); tw = nr*R.uniform(-.05, .05)
        A = p0+nr*h0; B = p0+d*l*.6+nr*(h0+h1*.8); C = p0+d*l+nr*(h0+h1*.55)-Z*.05
        k.metti(mat, [A-s*ww*.5-tw, A+s*ww*.5+tw, B-s*ww*.5-tw, B+s*ww*.5+tw, C-s*ww*.18, C+s*ww*.18], [(0, 1, 3, 2), (2, 3, 5, 4)], [(0, 0), (ww, 0), (0, l*.6), (ww, l*.6), (0, l), (ww, l)])
def tetto_paglia(k, mat, a, b, r, zg, zc, denso=26, curva=.12, legature=True):
    """Tetto di paglia rettangolare 2a x 2b con colmo 2r (r=b: due falde aperte ai capi; r<b: anche le testate)"""
    def fianco(P0, P1, C0, C1):
        P0, P1, C0, C1 = map(V, (P0, P1, C0, C1))
        def f(u, v):
            v = max(v, 0.0); e = P0.lerp(P1, u); c = C0.lerp(C1, u); p = c.lerp(e, v); p.z += curva*math.sin(PI*min(v, 1))+.06*rn(p.x, p.y, 0, .9)-.10*(abs(2*u-1)**3)*0; return p
        ar = ((P0-P1).length+(C0-C1).length)/2*((P0+P1)/2-(C0+C1)/2).length; lv = ((P0+P1)/2-(C0+C1)/2).length
        k.sup('paglia_base', lambda u, v: f(u, v*.97)-Z*.06, 8, 6, 5, 4); ciuffi(k, mat, f, int(ar*denso), 1.0, .11, .09, .08, lv)
        # corsi sfalsati: file di ciuffi piu' lunghi che fanno gradino
        for j in range(1, int(lv/.62)+1):
            q = min(1.0, j*.62/lv); n = int(((C0-C1).length*(1-q)+(P0-P1).length*q)/.10)
            ciuffi(k, mat, lambda u, v, q=q: f(u, q+(v-.5)*.10), n, .6, .12, .16, .07, lv*10)
    c0, c1 = (0, -r, zc), (0, r, zc)
    fianco((a, -b, zg), (a, b, zg), c0, c1); fianco((-a, b, zg), (-a, -b, zg), c1, c0)
    if b-r > .3: fianco((a, b, zg), (-a, b, zg), c1, c1); fianco((-a, -b, zg), (a, -b, zg), c0, c0)
    # colmo: fascio di paglia legato con pertiche incrociate
    def col(u, v): t = (v-.5)*1.5; return V((.55*math.sin(t*1.3), -r+2*r*u, zc+.16-.30*abs(t)**1.6))
    k.sup('paglia_base', lambda u, v: col(u, v)-Z*.05, 6, 6, 5, 1); 
    for sg in (0, 1): ciuffi(k, 'paglia_c' if mat == 'paglia_a' else 'paglia_a', (lambda u, v: col(u, .5+.42*v)) if sg else (lambda u, v: col(u, .5-.42*v)), int(r*60), .5, .12, .08, .2, .8)
    if legature:
        n = max(3, round(2*r/1.15)); m = (zc-zg)/a
        for i in range(n):
            y = -r+.35+(2*r-.7)*i/(n-1)
            for sg in (-1, 1): k.cil('legno_sc', (sg*.3, y+sg*.2, zc+.62), (-sg*.95, y-sg*.2, zc-.95*m+.42), .075, n=6)
        for sg in (-1, 1): k.cil('legno_sc', (sg*.72, -r-.1, zc-.72*m+.40), (sg*.72, r+.1, zc-.72*m+.40), .065, n=6)
MATERIALI['cenere'] = lambda n: semplice(n, '#77736a', var=.3)
MATERIALI['paglia_base'] = lambda n: semplice(n, '#6d6552')

def pavimento_canne(k, x0, x1, y0, y1, z, passo=.16, mat='bambu'):
    n = round((x1-x0)/passo)
    for i in range(n): k.cil(mat, (x0+(x1-x0)*(i+.5)/n, y0+k.r.uniform(-.12, .08), z), (x0+(x1-x0)*(i+.5)/n, y1+k.r.uniform(-.08, .12), z), passo*.46, n=6)
@oggetto('capanna_01', R4)
def capanna_01(k):
    tetto_paglia(k, 'paglia_a', 2.75, 4.3, 4.3, 1.9, 4.0); k.box('legno_sc', (0, 0, .95), (4.2, 7.6, 1.9)); pavimento_canne(k, -1.6, 1.6, 3.6, 5.6, .5)
    for sx in (-1, 1): k.cil('palo', (sx*1.65, 5.35, 0), (sx*1.65, 5.35, 1.0), .11, n=8, mat_tappo='testa_palo'); k.cil('palo', (0, sx*4.45, 0), (0, sx*4.45, 4.3), .11, n=8)
    scala_pioli(k, (.7, 6.4, 0), (.7, 5.6, .6), .7, 'bambu', 3, .07, lato=(1, 0, 0)); k.cil('paglia_c', (-1.1, 4.9, .55), (-1.1, 4.9, .95), .34, .42, n=12, mat_tappo='legno_sc'); k.cil('testa_palo', (2.9, 5.0, 0), (2.9, 5.0, .5), .3, n=10)
@oggetto('capanna_02', R4)
def capanna_02(k):
    tetto_paglia(k, 'paglia_b', 3.3, 6.0, 4.0, 1.9, 4.5, 24); k.box('legno_sc', (0, 0, .95), (5.0, 10.4, 1.9)); pavimento_canne(k, 2.6, 4.3, -2.4, 2.4, .6)
    for y in (-2.3, 0, 2.3): k.cil('palo', (4.3, y, 0), (4.3, y, 1.15), .11, n=8, mat_tappo='testa_palo')
    k.trave('bambu', (4.3, -2.4, 1.1), (4.3, 2.4, 1.1), .09); scala_pioli(k, (5.2, 0, 0), (4.4, 0, .7), .8, 'bambu', 3, .07, lato=(0, 1, 0)); k.box('legno', (3.55, -1.3, .9), (.8, 1.4, .08), .2)
    k.cil('paglia_c', (3.4, 1.4, .65), (3.4, 1.4, 1.1), .32, .4, n=12, mat_tappo='legno_sc'); 
    for i in range(7): k.cil('palo', (-3.2+.0*i, -6.9+.16*(i % 3), .12+.14*(i//3)), (-1.6, -6.95+.16*(i % 3), .12+.14*(i//3)), .08, n=6, mat_tappo='testa_palo')
def tetto_tondo(k, mat, r, zg, zc, bombe=.35, denso=30):
    def f(u, v): v = max(0, v); t = 2*PI*u; q = r*v*(1+.03*rn(3*math.cos(t), 3*math.sin(t))); return V((q*math.cos(t), q*math.sin(t), zc-(zc-zg)*v+bombe*math.sin(PI*min(1, v))+.05*rn(q*math.cos(t), q*math.sin(t), 0, 1.0)))
    k.sup('paglia_base', lambda u, v: f(u, v*.97)-Z*.07, 32, 8, 6, 3); Lv = math.hypot(r, zc-zg)
    n = int(Lv/.55)
    for j in range(1, n+1): q = j/n; ciuffi(k, mat, lambda u, v, q=q: f(u, q-.55/Lv*(1-v)), int(2*PI*r*q*.55*denso), .85, .12, .10, .13, .55); ciuffi(k, mat, lambda u, v, q=q: f(u, q+(v-.5)*.05), int(2*PI*r*q/.10), .55, .13, .18, .10, Lv*20)
    k.cil('paglia_c', (0, 0, zc-.15), (0, 0, zc+.45), .42, .2, n=12); k.tubo('corda', cerchio(.38, zc+.1, 12), .07, 5); k.cil('bambu', (0, 0, zc+.3), (0, 0, zc+.95), .06, n=6)
    for i in range(10): t = 2*PI*i/10+.2; k.cil('bambu', f(t/2/PI, .30)+Z*.22, f(t/2/PI+.05, .52)+Z*.24, .045, n=5)
    k.tubo('corda', [f(i/30, .40)+Z*.26 for i in range(31)], .055, 5)
@oggetto('capanna_03', SENZA)
def capanna_03(k):
    tetto_tondo(k, 'paglia_c', 3.0, 1.8, 4.3); k.cil('legno_sc', (0, 0, 0), (0, 0, 1.9), 2.4, n=24); pavimento_canne(k, -.8, .8, 2.5, 3.9, .25)
    for i in range(14): t = PI*(.62+i*.09); k.cil('palo', (3.7*math.cos(t), 3.7*math.sin(t), 0), (3.72*math.cos(t), 3.72*math.sin(t), .9+k.r.uniform(-.1, .1)), .09, n=6, mat_tappo='testa_palo')
@oggetto('capanna_04', SENZA)
def capanna_04(k):
    tetto_tondo(k, 'paglia_b', 2.95, 1.7, 3.7, .5); k.cil('legno_sc', (0, 0, 0), (0, 0, 1.8), 2.3, n=24)
    # tettoia d'ingresso e focolare spento
    def f(u, v): return V(((u-.5)*2.4*(1+.15*v), -2.0-1.9*v, 2.25-.55*v+.12*math.cos((u-.5)*PI)))
    k.sup('paglia_base', lambda u, v: f(u, v*.95)-Z*.06, 6, 5, 2, 2); ciuffi(k, 'paglia_b', f, 260, .7, .12, .1, .14, 1.9)
    for x in (-1.2, 1.2): k.cil('palo', (x, -3.75, 0), (x, -3.75, 1.7), .08, n=6)
    for i in range(9): t = 2*PI*i/9; k.box('testa_palo', (3.1+.42*math.cos(t), -3.0+.42*math.sin(t), .1), (.26, .2, .2), t)
    k.cil('cenere', (3.1, -3.0, 0), (3.1, -3.0, .05), .34, n=12)

def tavolato_y(k, mat, x0, x1, y0, y1, z, passo=.3, disord=.03, salta=0.0, sotto='legno_sc'):
    """Assi trasversali (lungo x) una dopo l'altra lungo y"""
    n = round((y1-y0)/passo)
    for i in range(n):
        if 0 < i < n-1 and k.r.random() < salta: continue
        o = disord if 0 < i < n-1 else 0
        k.box(mat, ((x0+x1)/2+k.r.uniform(-1, 1)*o*2, y0+(y1-y0)*(i+.5)/n, z+k.r.uniform(-.5, .5)*o), ((x1-x0)*(1+k.r.uniform(-.5, .8)*o), (y1-y0)/n-.055, .07), k.r.uniform(-1, 1)*o*.35)
def palificata(k, x, y, z, r=.17, z0=-1.2): k.cil('palo', (x, y, z0), (x+k.r.uniform(-.05, .05), y+k.r.uniform(-.05, .05), z), r*1.05, r*.92, n=10, mat_tappo='testa_palo')
def passerella_acqua(k, y0, y1, w, z, ringh=True):
    tavolato_y(k, 'legno', -w/2, w/2, y0, y1, z, .3, .06, .03)
    for sg in (-1, 1):
        k.trave('legno_sc', (sg*w*.36, y0, z-.12), (sg*w*.36, y1, z-.12), .13); n = max(2, round((y1-y0)/2.6))
        for i in range(n+1): palificata(k, sg*(w/2+.08), y0+.2+(y1-y0-.4)*i/n, z+(.75 if ringh and sg > 0 else .12), .11)
        if ringh and sg > 0: k.trave('bambu', (sg*(w/2+.08), y0+.1, z+.7), (sg*(w/2+.08), y1-.1, z+.7), .08)
@oggetto('palafitta_01', R4)
def palafitta_01(k):
    dy, z = -4.6, 1.7
    with k.a(Matrix.Translation((0, dy, 0))):
        tavolato_y(k, 'legno', -3.5, 3.5, -4.4, 4.6, z, .32, .04, .0)
        for x in (-3.3, 0, 3.3):
            for y in (-4.2, -1.3, 1.6, 4.4): palificata(k, x*1.04, y*1.02, z+(.9 if abs(x) > 1 and y > 1 else .1), .16)
        for x in (-3, 3): k.trave('legno_sc', (x, -4.5, z-.15), (x, 4.7, z-.15), .18)
        with k.a(Matrix.Translation((0, -.9, z))): tetto_paglia(k, 'paglia_a', 2.8, 3.6, 3.6, 1.8, 3.8); k.box('legno_sc', (0, 0, .9), (4.4, 6.4, 1.8))
        for sg in (-1, 1): k.trave('bambu', (sg*3.42, 1.6, z+.85), (sg*3.42, 4.5, z+.85), .08); k.trave('bambu', (sg*3.42, 4.45, z+.85), (sg*1.0, 4.45, z+.85), .08)
        k.cil('paglia_c', (-2.6, 3.7, z), (-2.6, 3.7, z+.5), .34, .42, n=12, mat_tappo='legno_sc'); k.cil('paglia_c', (-1.8, 4.0, z), (-1.8, 4.0, z+.35), .26, .32, n=10, mat_tappo='legno_sc'); k.box('legno_ch', (2.4, 3.6, z+.3), (.8, 1.1, .5), .2)
    passerella_acqua(k, .0, 9.0, 1.4, z)
@oggetto('palafitta_02', R4)
def palafitta_02(k):
    z = 1.6
    with k.a(Matrix.Translation((0, -4.0, 0))):
        tavolato_y(k, 'legno', -4.0, 4.0, -3.8, 3.8, z, .32, .04)
        for x in (-3.8, -1.3, 1.3, 3.8):
            for y in (-3.7, 0, 3.7): palificata(k, x*1.03, y*1.02, z+(.1 if abs(x) < 2 else .8), .16)
        with k.a(Matrix.Translation((-1.0, -.4, z))): k.box('legno', (0, 0, 1), (4.6, 5.2, 2.0)); due_falde(k, [('lam_chiara2', 5), ('lam_verde2', 1.2), ('lam_rugg', .9), ('lam_nuda', 1.5)], 5.6, -3.2, 3.2, 2.0, 3.1, file=2, colmo='colmo_ch', gronda=None, disord=2.0); k.box('testa_palo', (-1.2, 1.4, 2.95), (.4, .4, .25)); k.box('legno_sc', (1.0, -1.2, 2.95), (.12, 1.6, .1), .3)
        # rete stesa ad asciugare, nasse
        k.sup('rete', lambda u, v: (2.2+1.6*u, -3.2+3.4*v, z+.9-.35*math.sin(PI*v)-.2*math.sin(PI*u)), 6, 8, 1.6, 3.4)
        for x in (2.2, 3.8): k.trave('bambu', (x, -3.3, z+.92), (x, .3, z+.92), .08)
        for x, y in ((2.6, 2.3), (3.3, 1.6)): k.cil('bambu', (x, y, z+.05), (x, y, z+.5), .42, .3, n=10, mat_tappo='legno_sc')
        cassa(k, -.2, 3.1, z+.04, (.9, .7, .5), .1)
    passerella_acqua(k, -.2, 7.8, 1.3, z, False)
def rete(n):
    k = Nodi(n); c = k.moltiplica(tinta('#7f7a64'), k.fra(k.rumore(k.pos, 2, 4), .6, 1.4)); a = k.op('MAXIMUM', k.righe(k.u, .28, .055), k.righe(k.v, .28, .055)); return k.fine(c, .9, alfa=k.op('MULTIPLY_ADD', a, .5, .45))
MATERIALI['rete'] = rete
# ================================================================== (1) MOLI
def bitta(k, x, y, z):
    k.cil('metallo_sc', (x, y, z), (x, y, z+.10), .36, n=12)
    for s in (-.0,): k.cil('metallo_sc', (x, y, z+.1), (x, y, z+.55), .19, n=10); k.cil('metallo', (x, y, z+.55), (x, y, z+.72), .30, .26, n=12)
def rotolo_corda(k, x, y, z, r=.5, giri=3):
    for i in range(giri): k.tubo('corda', cerchio(r-i*.13, z+.05+.03*i, 14), .075, 5); 
    # sposta il rotolo nel punto giusto (i cerchi nascono sull'origine)
def in_punto(k, x, y, z=0.0, rz=0.0): return k.a(Matrix.Translation((x, y, z)), Matrix.Rotation(rz, 4, 'Z'))
@oggetto('molo_tratto', R2)
def molo_tratto(k):
    z = 2.0; tavolato_y(k, 'assi_molo', -2.9, 2.9, -8, 8, z, .4, .035)
    for x in (-2.2, 0, 2.2): k.box('legno_sc', (x, 0, z-.2), (.28, 16.3, .3))
    for sg in (-1, 1):
        for i in range(4): k.box('legno', (sg*2.78, -6+4*i, z+.17), (.26, 3.86, .24))       # cordolo a pezzi, con giunti a passo 4 m
        for y in (-6, -2, 2, 6): palificata(k, sg*3.05, y, z+.55, .21, -2.5); k.box('metallo_sc', (sg*2.98, y, z+.12), (.4, .5, .05))
    # rattoppi e chiodature
    for x, y, w in ((-1.2, 3.8, 1.9), (1.1, -4.6, 1.6)): k.box('legno_ch', (x, y, z+.07), (w, .38, .06), .03)
    for x in (-2.2, 2.2): k.box('legno_sc', (x*.62, 0, z+.045), (.10, 16.3, .03))
@oggetto('molo_testa', Q4)
def molo_testa(k):
    z = 2.0; tavolato_y(k, 'assi_molo', -7.9, 0, -5, 5, z, .4, .03); tavolato_y(k, 'assi_molo', 0, 7.9, -5, 5, z, .4, .03); k.box('legno_sc', (0, 0, z+.045), (.14, 9.9, .04))
    for y in (-4, 0, 4): k.box('legno_sc', (0, y, z-.2), (15.8, .28, .3))
    for x in (-6, -2, 2, 6): k.box('legno', (x, 4.8, z+.17), (3.86, .28, .24))
    for sg in (-1, 1):
        for y in (-3, 0.4, 3.6): k.box('legno', (sg*7.78, y, z+.17), (.28, 3.2 if y < 3 else 2.2, .24))
        k.box('legno', (sg*5.5, -4.8, z+.17), (4.4, .28, .24))
        for y in (-4.6, -1.4, 1.6, 4.7): palificata(k, sg*8.02, y, z+.6, .23, -2.5)
    for x in (-5, -1.7, 1.7, 5): palificata(k, x, 5.1, z+.6, .23, -2.5)
    for x, y in ((-6.9, 4.0), (6.9, 4.0), (0, 4.1), (-6.9, -3.6), (6.9, -3.6)): bitta(k, x, y, z+.04)
    with in_punto(k, -5.6, 3.4, z+.05): rotolo_corda(k, 0, 0, 0, .55)
    with in_punto(k, 5.5, 3.6, z+.05): rotolo_corda(k, 0, 0, 0, .45, 2)
    for x, y, q, d, r, m in ((-6.0, .6, 0, (1.7, 1.2, 1.0), .05, 'legno_ch'), (-6.1, -.8, 0, (1.3, 1.2, .9), -.12, 'legno_verde'), (-4.6, .5, 0, (1.1, 1.3, .8), .2, 'legno_ch'), (-6.0, .5, 1.0, (1.0, .8, .6), .35, 'legno'), (4.9, -2.4, 0, (1.5, 1.1, .9), -.1, 'legno_verde'), (3.5, -2.6, 0, (1.0, 1.0, .7), .25, 'legno_ch')): cassa(k, x, y, z+.04+q, d, r, m)
    for x, y, m in ((6.4, .5, 'ver_oliva'), (6.4, 1.35, 'ver_grigio'), (5.6, .9, 'ver_oliva'), (5.65, 1.8, 'ver_oliva'), (6.5, 2.2, 'ver_oliva')): fusto(k, x, y, z+.04, m)
    # paranco di legno per lo scarico
    k.box('legno_sc', (1.9, 3.3, z+.15), (1.3, 1.3, .22)); k.cil('palo', (1.9, 3.3, z), (1.9, 3.3, z+3.2), .16, n=10); k.trave('legno_ch', (1.9, 3.3, z+1.6), (3.9, 6.6, z+3.6), .2); k.tubo('corda', [(1.9, 3.3, z+3.2), (3.9, 6.6, z+3.6)], .05); k.cil('metallo_sc', (3.85, 6.5, z+3.0), (3.85, 6.5, z+3.4), .16, n=8)
    scala_pioli(k, (8.35, -2.4, -.5), (8.15, -2.4, z+.5), .6, 'legno', 5, .07, lato=(0, 1, 0)); k.sup('rete', lambda u, v: (-2.6+1.9*u+.3*math.sin(v*5), 1.6+1.7*v, z+.10+.22*math.sin(PI*u)*math.sin(PI*v)+.08*rn(u*4, v*4)), 9, 9, 1.9, 1.7)
@oggetto('pontile_01', R2)
def pontile_01(k):
    z = 1.3; tavolato_y(k, 'legno', -1.35, 1.35, -8, 8, z, .36, .08, .05)
    for x in (-.95, .95): k.box('legno_sc', (x, 0, z-.14), (.2, 16, .2))
    for y in np.linspace(-7.4, 7.4, 6):
        for sg in (-1, 1): palificata(k, sg*1.5, float(y), z+k.r.uniform(.3, .75), .16)
    k.box('legno_ch', (.3, -2.9, z+.07), (1.9, .32, .05), .06); scala_pioli(k, (1.75, 4.5, -.4), (1.6, 4.5, z+.4), .5, 'legno', 4, .06, lato=(0, 1, 0)); k.tubo('corda', [(-1.5, 4.4, z+.3), (-1.3, 4.0, z+.1), (-.9, 4.1, z+.08), (-.8, 4.5, z+.08), (-1.1, 4.6, z+.08)], .05); k.cil('paglia_c', (.7, 6.6, z+.05), (.7, 6.6, z+.45), .3, .38, n=12, mat_tappo='legno_sc')

# ================================================================== (1) BARCHE
def scafo(k, L, b, zb, zf, est, int_=None, z_int=None, ny=28, sp=.06, svaso=.7):
    """Scafo aperto: b(s) semilarghezza, zb(s) bordo, s in -1..1 (1 = prua); fuori est, dentro int_"""
    for sg in (-1, 1):
        def fuori(u, v): s = 2*u-1; return V((sg*b(s)*(1-(1-svaso)*v**1.6), s*L/2*(1-.06*v), zb(s)+(zf-zb(s))*v))
        k.sup(est, fuori, ny, 5, L, 1.2)
        if int_:
            def dentro(u, v): s = 2*u-1; w = max(0, b(s)-sp); zi = (z_int if z_int is not None else zf+.12); return V((sg*w*(1-(1-svaso)*.6*v), s*(L/2-sp*2), zb(s)-.02+(zi-zb(s))*v))
            k.sup(int_, dentro, ny, 4, L, 1.0)
            fz = (z_int if z_int is not None else zf+.12)+.01; q = 1-(1-svaso)*.6                     # fondo dello scafo
            k.sup(int_, lambda u, v, s_=sg: V((s_*max(0, b(2*u-1)-sp)*q*v*1.02, (2*u-1)*(L/2-sp*2), fz)), ny, 1, L, .5)
def ponte(k, mat, L, b, s0, s1, z, passo=.24, rientro=.05):
    """Fasciame di coperta: strisce lungo y tagliate sulla sagoma b(s)"""
    B = max(b(s0+(s1-s0)*i/40) for i in range(41))-rientro; n = max(2, round(2*B/passo)); m = max(8, round((s1-s0)*L/2/.4))
    for i in range(n):
        x0, x1 = -B+2*B*i/n+.012, -B+2*B*(i+1)/n-.012; P, U = [], []
        for j in range(m+1):
            s = s0+(s1-s0)*j/m; w = max(0, b(s)-rientro); zz = z(s) if callable(z) else z
            for x in (x0, x1): P.append((min(max(x, -w), w), s*L/2, zz)); U.append((x, s*L/2))
        k.metti(mat, P, [(2*j, 2*j+1, 2*j+3, 2*j+2) for j in range(m)], U)
def bordo(k, mat, L, b, zb, r=.07, ny=36, s0=-1, s1=1, fuori=0.0):
    for sg in (-1, 1): k.tubo(mat, [V((sg*(b(s0+(s1-s0)*i/ny)+fuori), (s0+(s1-s0)*i/ny)*L/2, zb(s0+(s1-s0)*i/ny))) for i in range(ny+1)], r, 6)
@oggetto('barca_01', R8)
def barca_01(k):
    L = 9.0; b = lambda s: .50*max(0, 1-abs(s)**2.6)**.8; zb = lambda s: .52+.38*abs(s)**3
    with k.a(Matrix.Translation((-.9, 0, 0))):
        scafo(k, L, b, zb, -.15, 'legno_ch', 'legno_sc', .12); bordo(k, 'legno_ch', L, b, zb, .075)
        ponte(k, 'legno', L, b, .72, .97, lambda s: zb(s)+.02, .2, .02); ponte(k, 'legno', L, b, -.97, -.76, lambda s: zb(s)+.02, .2, .02)
        for y in (-2.4, -.9, 2.2): k.box('legno_ch', (0, y, .50), (.98, .28, .06))
        for y in (-1.6, .1, 1.7): k.cil('bambu', (-.75, y, .66), (2.75, y+.08, .62), .075, n=8); k.trave('legno_sc', (2.7, y+.08, .62), (2.7, y+.08, .18), .10); k.tubo('corda', [(-.45, y-.1, .72), (.45, y+.1, .72)], .06)
        k.cil('legno_ch', (2.7, -3.0, .12), (2.7, 2.6, .12), .17, .17, n=10); k.cil('legno_ch', (2.7, 2.6, .12), (2.7, 3.5, .28), .17, .03, n=10); k.cil('legno_ch', (2.7, -3.0, .12), (2.7, -3.6, .22), .17, .03, n=10)
        for i in range(6): k.cil('bambu', (.62+.16*i, -1.75, .76), (.62+.16*i, 1.85, .74), .06, n=6)
        k.trave('legno_ch', (.05, -.5, .62), (.35, 1.6, .70), .06); k.box('legno_ch', (.42, 1.95, .70), (.22, .7, .04), -.14); k.cil('paglia_c', (0, 1.1, .2), (0, 1.1, .56), .26, .32, n=12, mat_tappo='legno_sc'); k.sup('rete', lambda u, v: (-.38+.76*u, -4.0+.9*v+1.4, .42+.14*math.sin(PI*u)*math.sin(PI*v)), 5, 6, .8, .9)
@oggetto('barca_02', R8)
def barca_02(k):
    L = 12.0; b = lambda s: 1.62*(1-max(0, s-.05)**2.5*1.12)*(1-.10*max(0, -s)**2) if s < .955 else max(0, 1.62*(1-.90**2.5*1.12)*(1-s)/.045); zb = lambda s: 1.05+.42*max(0, s)**2
    scafo(k, L, b, zb, -.3, 'ver_bianco', svaso=.8); k.metti('ver_bianco', [(-b(-1), -6, 1.05), (b(-1), -6, 1.05), (b(-1)*.85, -5.8, -.3), (-b(-1)*.85, -5.8, -.3)], [(0, 1, 2, 3)], [(0, 0), (3, 0), (3, 1), (0, 1)])
    bordo(k, 'ver_verde', L, b, lambda s: zb(s)-.10, .085, fuori=.03); bordo(k, 'legno_ch', L, b, lambda s: zb(s)+.03, .07); k.trave('legno_ch', (-b(-1), -6, 1.08), (b(-1), -6, 1.08), .14)
    ponte(k, 'assi_barca', L, b, .10, .99, lambda s: zb(s)-.05, .22); ponte(k, 'legno', L, lambda s: b(s)-.12, -.985, .12, .45, .26)
    for sg in (-1, 1):       # corridoi e panche del pozzetto
        k.box('assi_barca', (sg*1.38, -2.6, .98), (.34, 6.4, .06)); k.box('legno_ch', (sg*1.05, -4.0, .80), (.42, 2.6, .07))
    k.box('legno_ch', (0, -5.55, .85), (2.6, .5, .07)); k.box('legno_ch', (0, -2.9, .85), (1.15, 1.5, .75)); k.box('legno', (0, -2.9, 1.24), (.95, 1.25, .05)); k.cil('metallo_sc', (.62, -2.4, .9), (.62, -2.4, 1.9), .08, n=8)
    # cabina e tuga
    k.prisma('ver_bianco', [(-1.12, -.9), (1.12, -.9), (1.12, 2.0), (.75, 2.45), (-.75, 2.45), (-1.12, 2.0)], .9, 2.55, .1); k.prisma('tetto_barca', [(-1.27, -1.25), (1.27, -1.25), (1.27, 2.05), (.82, 2.62), (-.82, 2.62), (-1.27, 2.05)], 2.55, 2.66, .06)
    k.prisma('ver_bianco', [(-.92, 2.4), (.92, 2.4), (.62, 4.0), (-.62, 4.0)], 1.0, 1.55, .10); k.box('vetro', (0, 3.05, 1.57), (.7, .7, .06)); k.box('legno_ch', (0, 3.05, 1.55), (.86, .86, .05))
    for x in (-.55, 0, .55): k.box('vetro', (x, 2.56, 2.2), (.42, .06, .45), M=Matrix.Rotation(-.7, 3, 'X'))
    k.cil('legno_ch', (0, -.2, 2.6), (0, -.2, 4.6), .06, n=6); k.trave('legno_ch', (-.6, -.2, 3.9), (.6, -.2, 3.9), .07); k.cil('ver_verde', (.7, .9, 2.66), (.7, .9, 2.95), .16, n=10); k.box('legno', (-.6, .5, 2.72), (.6, 1.6, .08), .05)
    with in_punto(k, 0, 4.75, 1.34): rotolo_corda(k, 0, 0, 0, .34, 2)
    k.tubo('ver_chiaro', [V((-.62+.34*math.cos(t), -.75, 2.72+.34*math.sin(t)*0)) + V((0, .34*math.sin(t), 0)) for t in np.linspace(0, 2*PI, 15)], .085, 6)
    for x, y in ((-.42, 5.0), (.42, 5.0), (-1.35, -5.3), (1.35, -5.3), (-1.42, 1.0), (1.42, 1.0)): k.box('metallo_sc', (x, y, zb(y/6)+.06), (.10, .34, .1))
    k.trave('metallo_sc', (0, 5.1, 1.42), (0, 5.95, 1.55), .09); k.box('metallo_sc', (0, 5.2, 1.44), (.5, .12, .08))
    for y in (-3.6, -.5, 2.2): k.cil('corda', (1.72, y, .4), (1.72, y, .95), .14, n=8)
MATERIALI['assi_barca'] = lambda n: legno(n, '#a89d86', '#bdb299', '#8b816e', unto=.15)
MATERIALI['tetto_barca'] = lambda n: tela(n, '#b9b8aa', '#c8c7ba', '#9c9c90')

def chiatta(k, mat='ver_chiatta', rampa=(4.4, .75, 6.1, -.15), pav='legno', completa=True, z0=0.0):
    """Mezzo da sbarco vuoto in legno e acciaio: vasca, murate, rampa di prua, ponticello di poppa"""
    b = lambda s: 1.72*(1-.16*max(0, -s-.55)**1.5*3) ; L = 11.0; H = 1.55
    k.prisma(mat, [(-1.72, 4.4), (-1.72, -3.6), (-1.45, -5.3), (1.45, -5.3), (1.72, -3.6), (1.72, 4.4)], -.35, .35)
    for i in range(12): k.box(pav, (-1.32+2.64*(i+.5)/12, 1.0, .40), (.205, 6.7, .07))                       # pagliolo
    for y in np.linspace(-2.0, 4.0, 8): k.box('metallo_sc', (0, float(y), .45), (2.6, .09, .05))
    for sg in (-1, 1):
        k.box(mat, (sg*1.62, .4, .85), (.18, 8.0, 1.4)); k.box('ver_chiatta2', (sg*1.55, .4, H+.02), (.44, 8.05, .09))            # murata e capo di banda
        for y in np.linspace(-3.2, 4.0, 9): k.box(mat, (sg*1.42, float(y), .95), (.22, .11, 1.1))
        for y in (-2.6, .4, 3.4): k.box('metallo_sc', (sg*1.57, y, H+.12), (.14, .5, .12))
        for y in (-1.6, 1.2): k.cil('gomma', (sg*1.74, y, .85), (sg*1.90, y, .85), .42, n=14); 
    if completa:
        k.box('ver_chiatta2', (0, -2.35, .95), (3.0, .16, 1.3)); k.prisma('ver_chiatta2', [(-1.62, -2.4), (-1.62, -3.6), (-1.38, -5.2), (1.38, -5.2), (1.62, -3.6), (1.62, -2.4)], 1.05, 1.32, .04)
        k.box(mat, (0, -3.55, 1.6), (1.35, 1.7, .55), rast=.06); k.box('metallo_sc', (-.32, -3.55, 1.89), (.45, 1.2, .05)); k.box('metallo_sc', (.32, -3.55, 1.89), (.45, 1.2, .05)); k.cil('metallo_sc', (.95, -4.2, 1.3), (.95, -4.2, 2.0), .1, n=8)
        k.box('buio', (1.1, -3.0, 1.34), (.75, .85, .03)); k.tubo('metallo_sc', [V((1.1+.24*math.cos(t), -2.72+.24*math.sin(t), 1.75)) for t in np.linspace(0, 2*PI, 11)], .05, 5); k.box('ver_chiatta2', (1.1, -2.42, 1.65), (.95, .1, .7))
        ringhiera(k, [(-1.3, -4.95, 1.32), (-.6, -5.12, 1.32), (.6, -5.12, 1.32), (1.3, -4.95, 1.32)], .55, 'metallo', .04)
        with in_punto(k, -1.1, -4.5, 1.33): rotolo_corda(k, 0, 0, 0, .33, 2)
        for x in (-1.35, 1.35): k.box('metallo_sc', (x, -4.75, 1.4), (.12, .42, .14))
    if rampa:
        y0, z0, y1, z1 = rampa; d = V((0, y1-y0, z1-z0)); n = V((0, -d.z, d.y)).normalized(); q = lambda t: V((0, y0, z0))+d*t
        k.trave(mat, q(0), q(1), 3.05, .12)
        for t in np.linspace(.08, .94, 7): k.trave('metallo_sc', q(t)+n*.09+V((-1.4, 0, 0)), q(t)+n*.09+V((1.4, 0, 0)), .10, .06, su=n)
        for sg in (-1, 1): k.trave('ver_chiatta2', q(0)+n*.1+V((sg*1.45, 0, 0)), q(1)+n*.1+V((sg*1.45, 0, 0)), .13, .14); k.corda('metallo_sc', (sg*1.6, 4.3, 1.55), q(.85)+V((sg*1.55, 0, .15)), .04, .06)
MATERIALI.update(ver_chiatta=lambda n: vernice(n, '#858877', .45), ver_chiatta2=lambda n: vernice(n, '#9b9d8a', .45), gomma=lambda n: semplice(n, '#3a3b3a', .95))
@oggetto('barca_03', R8)
def barca_03(k):
    chiatta(k); k.box('legno_ch', (-.9, -1.75, .6), (.8, .6, .35), .1); k.box('tela_oliva', (.8, -1.7, .55), (.9, .7, .25), -.15)
    k.sup('bagnato', lambda u, v: ((u-.5)*2.5, .6+3.6*v, .445), 2, 2, 2.5, 3.6)
def bagnato(n):
    k = Nodi(n); return k.fine(tinta('#4d5350'), .15, alfa=k.op('MULTIPLY', k.soglia(k.rumore(k.pos, .8, 4), .5, .62), .45))
MATERIALI['bagnato'] = bagnato

# ================================================================== (1) PIAZZOLE, TERRAPIENO, BUNKER
def campo(k, mat, f, x0, x1, y0, y1, passo=.25, maschera=None):
    """Terreno a griglia: z=f(x,y); maschera(x,y,z)->(erba, alfa) finisce nella UV 'foglio'"""
    nx, ny = round((x1-x0)/passo), round((y1-y0)/passo); P, G, idx = [], [], {}
    for j in range(ny+1):
        for i in range(nx+1):
            x, y = x0+(x1-x0)*i/nx, y0+(y1-y0)*j/ny; z = f(x, y); P.append((x, y, z)); G.append(maschera(x, y, z) if maschera else (0, 1))
    F = [(j*(nx+1)+i, j*(nx+1)+i+1, (j+1)*(nx+1)+i+1, (j+1)*(nx+1)+i) for j in range(ny) for i in range(nx) if max(G[a][1] for a in (j*(nx+1)+i, j*(nx+1)+i+1, (j+1)*(nx+1)+i+1, (j+1)*(nx+1)+i)) > .003]
    k.metti(mat, P, F, [(p[0], p[1]) for p in P], True, G)
def suolo(nome, terra, erba=('#626d43', '#7b8354', '#94956c'), foto='dirt_aerial_02', sasso='#a8a08c'):
    """Terra mossa ed erba secondo la maschera di 'campo'; alfa ai bordi con grana"""
    k = Nodi(nome); r = k.rumore(k.pos, .45, 7, .68, .5); c = k.rampa(r, [(.34+.3*i/(len(terra)-1), tinta(h)) for i, h in enumerate(terra)])
    im = bpy.data.images.load(f'{TEX}{foto}/Diffuse.jpg', check_existing=True); t = k.t.nodes.new('ShaderNodeTexImage'); t.image = im; k.metti(t.inputs[0], k.scala(k.pos, (.08,)*3))
    g = k.n('ShaderNodeRGBToBW', t.outputs[0]).outputs[0]; c = k.moltiplica(c, k.fra(k.soglia(g, .05, .45), .62, 1.3))
    s = k.rumore(k.pos, 2.6, 3, .55); c = k.mix(k.op('MULTIPLY', k.soglia(s, .63, .68), .7), c, tinta(sasso)); c = k.moltiplica(c, k.fra(k.soglia(k.rumore(k.pos, 1.7, 6, .7), .3, .7), .72, 1.18))
    e = k.rampa(k.rumore(k.pos, .7, 6, .7), [(.32, tinta(erba[0])), (.5, tinta(erba[1])), (.7, tinta(erba[2]))]); e = k.moltiplica(e, k.fra(k.soglia(k.rumore(k.pos, 3.5, 4, .7), .3, .7), .62, 1.25))
    m = k.soglia(k.op('MULTIPLY_ADD', k.op('SUBTRACT', k.rumore(k.pos, .9, 6, .7), .5), 1.5, k.fu), .42, .58); c = k.mix(m, c, e)
    a = k.soglia(k.op('MULTIPLY_ADD', k.op('SUBTRACT', k.rumore(k.pos, 1.3, 6, .72), .5), 1.1, k.fv), .18, .80); a = k.op('MULTIPLY', a, k.soglia(k.fv, .0, .12))
    return k.fine(c, .97, 0, k.op('ADD', r, k.op('MULTIPLY', s, .6)), .5, .2, a)
MATERIALI.update(suolo_terra=lambda n: suolo(n, ('#857a62', '#9f9377', '#b7ab8d', '#c6bb9e')), suolo_corallo=lambda n: suolo(n, ('#a0977e', '#b7ad92', '#c9c0a6')),
    erba=lambda n: (lambda k: k.fine(k.moltiplica(k.rampa(k.isola, [(0, tinta('#5f6b42')), (.5, tinta('#7b8553')), (.85, tinta('#979a6c')), (1, tinta('#aea97e'))]), k.fra(k.soglia(k.v, 0, .3), .6, 1.05)), .95))(Nodi(n)))
def ciuffi_erba(k, f, punti, h=.42, w=.10, lame=4, mat='erba'):
    for x, y in punti:
        z = f(x, y); a0 = k.r.random()*6.3; g = k.r.uniform(.6, 1.35)
        for i in range(lame):
            a = a0+i*6.283/lame+k.r.uniform(-.4, .4); d = V((math.cos(a), math.sin(a), 0)); s = V((-d.y, d.x, 0))*w*.5*g; b = V((x, y, z-.03)); m = b+d*h*.45*g+Z*h*.6*g; t = b+d*h*1.0*g+Z*h*.75*g
            k.metti(mat, [b-s, b+s, m-s*.8, m+s*.8, t], [(0, 1, 3, 2), (2, 3, 4)], [(0, 0), (w, 0), (0, h*.5), (w, h*.5), (0, h)])
def dist_segmenti(p, P):
    d = 1e9
    for a, b in zip(P, P[1:]):
        ab = (b[0]-a[0], b[1]-a[1]); t = max(0, min(1, ((p[0]-a[0])*ab[0]+(p[1]-a[1])*ab[1])/max(1e-9, ab[0]**2+ab[1]**2))); d = min(d, math.hypot(p[0]-a[0]-ab[0]*t, p[1]-a[1]-ab[1]*t))
    return d
def liscia(t): t = min(1, max(0, t)); return t*t*(3-2*t)
def arco_xy(cx, cy, r, a0, a1, n): return [(cx+r*math.cos(a0+(a1-a0)*i/n), cy+r*math.sin(a0+(a1-a0)*i/n)) for i in range(n+1)]

@oggetto('piazzola_01', Q4)
def piazzola_01(k):
    r = 3.35; a0, a1 = math.radians(-90+17), math.radians(270-17)           # varco verso il basso (dietro)
    f = lambda x, y: .02+.05*rn(x, y, 0, .8); m = lambda x, y, z: (0.0, 1.15-math.hypot(x, y+.25*(y < 0))/5.0 if math.hypot(x, y) < 5.6 else 0.0)
    campo(k, 'suolo_terra', f, -5, 5, -5.4, 5, .25, m); k.senza_ombra.add('suolo_terra')
    sacchi(k, arco_xy(0, 0, r, a0, a1, 48), 4, W=.50, file=2, L=.86)
    for sg in (-1, 1): sacchi(k, [(sg*1.05, -3.0), (sg*1.25, -4.3)], 2, L=.8)
    for a in (35, 90, 145): t = math.radians(a); k.box('legno', (2.25*math.cos(t), 2.25*math.sin(t), .1), (1.6, .8, .1), t+PI/2); [k.box('legno_ch', (2.25*math.cos(t)+q*math.cos(t+PI/2), 2.25*math.sin(t)+q*math.sin(t+PI/2), .17), (.34, .82, .05), t+PI/2) for q in (-.6, -.2, .2, .6)]
    passerella(k, 0, -3.4, 0, -4.9, 1.0, .08)
    for x, y, q in ((3.9, 2.0, .4), (-4.1, -.6, 1.2), (-3.5, 2.5, 2.2)): sacco(k, x, y, .02, q)
@oggetto('piazzola_02', Q4)
def piazzola_02(k):
    f = lambda x, y: .02+.05*rn(x, y, 3, .8); m = lambda x, y, z: (0.0, max(0, 1.12-math.hypot(x*1.05, y*.98)/4.6)); campo(k, 'suolo_terra', f, -4.6, 4.6, -4.8, 4.6, .25, m); k.senza_ombra.add('suolo_terra')
    P = [(-2.9, -3.2), (-2.9, .2)]+arco_xy(0, .2, 2.9, PI, 0, 22)[1:]+[(2.9, -3.2)]; sacchi(k, P, 4, W=.50, file=2, L=.86)
    # mensola interna di tavole, qualche sacco caduto, telo piegato
    for t in np.linspace(.3, PI-.3, 9): t = float(t); k.box('legno', (2.12*math.cos(t), .2+2.12*math.sin(t), .32), (.62, .5, .08), t+PI/2)
    k.box('tela_oliva', (-2.0, -2.3, .2), (.9, 1.2, .3), .1, rast=.1); cassa(k, 1.95, -2.2, 0, (.7, 1.0, .5), -.08, 'legno_verde'); sacco(k, 3.75, -2.5, .02, .5); sacco(k, -3.8, 1.9, .02, 2.3); sacco(k, 3.6, 1.7, .02, 1.0)

@oggetto('terrapieno_01', Q4)
def terrapieno_01(k):
    cx, r = 10.4, 5.2; asse = [(-cx, 9.6), (-cx, -4.0)]+arco_xy(-cx+r, -4.0, r, PI, 1.5*PI, 8)[1:]+arco_xy(cx-r, -4.0, r, 1.5*PI, 2*PI, 8)+[(cx, 9.6)]; H = 3.3
    den = lambda x, y: abs(x) < cx and y > -4-math.sqrt(max(0, 1-(max(0, abs(x)-cx+r)/r)**2))*r
    def f(x, y):
        d = dist_segmenti((x, y), asse); dentro = den(x, y); lb = 2.35 if dentro else 3.4; n = .35*rn(x, y, 0, .35)+.16*rn(x, y, 2, 1.1)
        h = H*liscia((lb+n*.9-d)/(lb-.75)); return max(.015, h*(1+.10*rn(x, y, 5, .5))+(.10*rn(x, y, 9, 1.6) if h > .1 else 0))
    def m(x, y, z):
        d = dist_segmenti((x, y), asse); dentro = den(x, y); a = max(liscia((3.95-d)/.8), .0)
        if dentro or (abs(x) < cx-1 and y > 5): a = max(a, .92*liscia((13.4-y)/3.5))
        e = (.62*liscia((z-.4)/1.2)*(1.0 if not dentro else .5)+.75*rn(x, y, 11, .33)-(.0 if d > .8 else .12)); return (max(0, min(1, e)) if z > .25 else 0.0, a)
    campo(k, 'suolo_terra', f, -14.4, 14.4, -13.4, 13.6, .25, m)
    pt = []
    while len(pt) < 1500:
        x, y = k.r.uniform(-14, 14), k.r.uniform(-13, 13.2); z = f(x, y)
        if z > .4 and k.r.random() < (m(x, y, z)[0]-.25)*1.6: pt.append((x, y))
    ciuffi_erba(k, f, pt, .40, .11)
    # parete interna di tronchi e tavole trattenuta da pali
    int_ = [(-cx+2.35, 9.4), (-cx+2.35, -4.0)]+arco_xy(-cx+r, -4.0, r-2.35, PI, 1.5*PI, 6)[1:]+arco_xy(cx-r, -4.0, r-2.35, 1.5*PI, 2*PI, 6)+[(cx-2.35, 9.4)]
    for z in (.25, .62, .99, 1.36):
        for a, b in zip(int_, int_[1:]):
            n = max(1, round(math.dist(a, b)/4.5))
            for i in range(n): p, q = V((*a, z)).lerp(V((*b, z)), i/n), V((*a, z)).lerp(V((*b, z)), (i+1)/n); k.cil('palo', p, q, .20, n=8, mat_tappo='testa_palo')
    for a, b in zip(int_, int_[1:]):
        n = max(1, round(math.dist(a, b)/2.4))
        for i in range(n): p = V((*a, 0)).lerp(V((*b, 0)), (i+.5)/n); c = V((0, 1, 0)); d = (V((-p.x*.4, 2-p.y*.4, 0))).normalized()*.32; k.cil('palo', p+d, p+d*.7+Z*(1.75+k.r.uniform(-.15, .2)), .15, n=8, mat_tappo='testa_palo')
    for sg in (-1, 1): sacchi(k, arco_xy(sg*cx, 9.6, 2.6, PI*(.12 if sg > 0 else .30), PI*(.70 if sg > 0 else .88), 10), 3)
    # solchi di ruote e assi sul fondo, vuoto
    for x in (-1.9, 1.9): k.sup('solco', lambda u, v, x=x: (x+(u-.5)*.75+.25*math.sin(v*4), -5.5+18.5*v, .04), 2, 24, 1, 1)
    for i in range(5): k.box('legno', (-6.9+.32*i, 6.4, .1), (.26, 2.8, .08), .06); 
def solco(n):
    k = Nodi(n); a = k.op('MULTIPLY', k.soglia(k.rumore(k.pos, .9, 5), .36, .6), k.op('MULTIPLY', k.soglia(k.op('PINGPONG', k.fu, .5), -.1, .5), .5)); y = k.op('MULTIPLY', k.soglia(k.y, 13.0, 9.0), k.soglia(k.y, -5.5, -2.0)); return k.fine(tinta('#776b54'), .95, alfa=k.op('MULTIPLY', a, y))
MATERIALI['solco'] = solco

@oggetto('bunker_01', Q4)
def bunker_01(k):
    H = 2.5
    def f(x, y):
        dx, dy = max(0, abs(x)-3.7), max(0, abs(y-.0)-4.4); d = math.hypot(dx, dy); q = 3.2+.5*rn(x, y, 0, .4); h = 2.1*liscia(1-d/q)*(1+.12*rn(x, y, 3, .6))+.12*rn(x, y, 7, 1.5)
        if y > 4.2: h *= 1-.93*liscia((3.4-abs(x))/1.2)*1          # davanti alle feritoie il terreno e' scavato
        if y < -4.0: h *= 1-.97*liscia((1.6-abs(x-1.6))/.7)          # trincea d'ingresso sul retro
        return max(.015, h)
    def m(x, y, z):
        dx, dy = max(0, abs(x)-3.7), max(0, abs(y)-4.4); d = math.hypot(dx, dy); return (max(0, min(1, .58*liscia((z-.2)/.8)+.75*rn(x, y, 11, .45))), liscia((3.7+.5*rn(x, y, 4, .5)-d)/1.1))
    campo(k, 'suolo_terra', f, -8, 8, -8.8, 8.8, .25, m)
    pt = []
    while len(pt) < 420:
        x, y = k.r.uniform(-7.4, 7.4), k.r.uniform(-8, 8); z = f(x, y)
        if (abs(x) > 4.05 or abs(y) > 5.05) and z > .3 and k.r.random() < (m(x, y, z)[0]-.2)*1.5: pt.append((x, y))
    ciuffi_erba(k, f, pt, .40, .11)
    s = lambda w, l, c: [(-w+c, -l), (w-c, -l), (w, -l+c), (w, l-c), (w-c, l), (-w+c, l), (-w, l-c), (-w, -l+c)]
    k.prisma('cemento', s(4.0, 5.0, .9), 0, 1.9); k.prisma('cemento', s(4.25, 5.25, 1.0), 1.9, 2.35, .12); k.prisma('cemento_ch', s(3.55, 4.55, .9), 2.35, 2.62, .16)
    k.box('cemento', (0, 5.35, 2.12), (6.0, .9, .34), rast=.08); k.box('buio', (0, 5.55, 1.2), (5.0, .3, .5)); k.box('cemento', (0, 5.9, .35), (6.2, .9, .7), rast=.1)
    # botola, prese d'aria, ferri che spuntano, macchie di terra e reti sul tetto
    k.box('cemento', (-1.4, -1.8, 2.72), (1.5, 1.5, .26), rast=.06); k.box('metallo', (-1.4, -1.8, 2.88), (1.05, 1.05, .08)); k.cil('metallo_sc', (-1.4, -1.45, 2.93), (-1.0, -1.45, 2.93), .05, n=6)
    for x, y in ((2.1, 1.6), (2.1, -2.4)): k.cil('metallo', (x, y, 2.55), (x, y, 3.1), .22, n=10); k.cil('metallo_sc', (x, y, 3.1), (x, y, 3.28), .38, .16, n=12)
    for x, y in ((-3.3, 4.3), (3.3, 4.3), (-3.3, -4.3), (3.3, -4.3)): k.tubo('metallo_sc', [(x-.2, y, 2.55), (x-.2, y, 2.85), (x+.2, y, 2.85), (x+.2, y, 2.55)], .05, 5)
    campo(k, 'suolo_tetto', lambda x, y: 2.63+.10*max(0, rn(x, y, 2, .5)), -3.3, 3.3, -4.3, 4.3, .25, lambda x, y, z: (.55+.6*rn(x, y, 5, .6), .30+1.1*rn(x, y, 8, .28)+.35*liscia((abs(x)-1.6)/1.7)))
    for sg in (0, 1): sacchi(k, [(0.0+sg*3.2, -5.4), (0.0+sg*3.2, -7.9)], 4)
    for i in range(4): k.box('legno', (1.6, -5.6-.5*i, .5-.13*i), (2.3, .46, .1))
    sacchi(k, [(-3.9, 5.5), (-3.4, 6.6), (-2.2, 7.2)], 3); sacchi(k, [(2.2, 7.2), (3.4, 6.6), (3.9, 5.5)], 3)
MATERIALI['suolo_tetto'] = lambda n: suolo(n, ('#7f7258', '#9b8c6d', '#b5a786'))
# ================================================================== (2) CASSE, FUSTI, ANTENNA, MANICA, PONTE, CHIESA
def telone(k, mat, a, b, h, seme=0.0, gobbe=.25, corde=2, falda_=.35, sup_=None):
    """Telo steso su una catasta 2a x 2b alta h (o altezza sup_(x,y)): cade ai lati con pieghe e si apre a terra"""
    alt = sup_ or (lambda x, y: h*(1+gobbe*rn(x, y, seme, .8)))
    def f(u, v):
        x, y = 2*u-1, 2*v-1; m = max(abs(x), abs(y)); t = max(0, (m-.74)/.26); ang = math.atan2(y*b, x*a); on = math.sin(ang*13+seme+1.5*math.sin(ang*3))*.5+.5*rn(math.cos(ang)*3, math.sin(ang)*3, seme, 1.5)
        q = min(1, m/.74) if m < .74 else 1; k0 = 1/max(m, 1e-6)*min(m, .74)/.74 if m > .74 else 1/.74
        X, Y = x*k0*a, y*k0*b; X *= 1+(falda_*t+.10*on*t)/a; Y *= 1+(falda_*t+.10*on*t)/b; z0 = alt(max(-a, min(a, X)), max(-b, min(b, Y)))
        return V((X, Y, .02+z0*(1-t**1.35)+.05*rn(X, Y, seme+4, 2.6)*(1-t)+.06*on*math.sin(PI*min(1, t))))
    k.sup(mat, f, int(a*16), int(b*16), 2*a+h, 2*b+h)
    for i in range(corde):
        v = .5+(i-(corde-1)/2)*.3; k.tubo('corda', [f(j/24, v)+Z*.05 for j in range(25)], .045, 5)
    if corde > 1: k.tubo('corda', [f(.5, j/24)+Z*.05 for j in range(25)], .045, 5)
@oggetto('casse_01', SENZA, 2)
def casse_01(k):
    for x, y, z, d, r, m in ((-1.5, .8, 0, (1.5, 1.1, .9), .04, 'legno_ch'), (-1.5, -.4, 0, (1.4, 1.1, .9), -.05, 'legno'), (-1.45, .3, .92, (1.2, .9, .7), .22, 'legno_ch'), (-1.5, -1.6, 0, (1.2, 1.0, .7), .1, 'legno_verde'), (-.2, -1.7, 0, (1.0, 1.0, .8), -.2, 'legno_ch'), (1.0, -1.9, 0, (.9, .7, .5), .5, 'legno')): cassa(k, x, y, z, d, r, m)
    with in_punto(k, .85, .35, 0, .06): telone(k, 'tela_oliva', 1.05, 1.3, 1.25, 2.0, corde=2)
    cassa(k, -2.9, 1.2, 0, (.8, .8, .6), .5, 'legno'); k.box('legno_ch', (-2.8, -.9, .06), (.3, 1.6, .06), .3); k.box('legno_ch', (-2.55, -1.0, .10), (.3, 1.5, .06), .1)
@oggetto('casse_02', SENZA, 2)
def casse_02(k):
    with in_punto(k, 0, .35, 0, -.03): telone(k, 'tela_verde', 2.3, 1.15, 1.5, 6.0, .18, 3, sup_=lambda x, y: 1.55 if x < -.6 else (1.05 if x < 1.0 else 1.4))
    for x, y, z, d, r, m in ((-2.2, -1.9, 0, (1.3, .9, .7), .05, 'legno_ch'), (-.8, -1.95, 0, (1.3, .9, .7), -.04, 'legno_verde'), (-1.5, -1.9, .72, (1.1, .8, .6), .12, 'legno_ch'), (.7, -2.0, 0, (1.0, 1.0, .8), .15, 'legno'), (3.3, .4, 0, (.9, 1.2, .8), -.08, 'legno_ch')): cassa(k, x, y, z, d, r, m)
    for i, (x, y) in enumerate(((2.0, -2.0), (2.6, -1.9), (2.3, -1.95), (2.5, -2.4))): sacco(k, x, y, .02+(.22 if i == 2 else 0), .2+i*.4)
@oggetto('casse_03', SENZA, 2)
def casse_03(k):
    for x, y, z, d, r, m in ((-.9, .7, 0, (1.3, 1.0, .8), .3, 'legno_verde'), (.6, .9, 0, (1.0, 1.0, .8), -.1, 'legno_ch'), (-.8, .6, .82, (.8, .7, .5), .7, 'legno_ch'), (1.2, -.4, 0, (.9, 1.2, .6), .15, 'legno')): cassa(k, x, y, z, d, r, m)
    with in_punto(k, -.6, -1.0, 0, -.25):         # cassa aperta con paglia d'imballo, coperchio a terra
        for sg in (-1, 1): k.box('legno_ch', (sg*.65, 0, .4), (.07, 1.0, .8)); k.box('legno_ch', (0, sg*.48, .4), (1.3, .07, .8))
        k.box('paglia_base', (0, 0, .3), (1.2, .9, .5)); ciuffi(k, 'paglia_c', lambda u, v: V(((u-.5)*1.1, (v-.5)*.8, .58)), 60, .3, .06, .1, 1.5, .8)
    for i in range(4): k.box('legno_ch', (.75+.27*i, -1.65+.09*i, .06), (.24, 1.1, .05), .33)
    k.box('tela_oliva', (2.1, .7, .18), (.8, 1.1, .3), .2, rast=.12); sacco(k, -2.0, -.3, .02, 1.3); sacco(k, -2.1, .3, .02, .9)

@oggetto('fusti_01', SENZA, 2)
def fusti_01(k):
    mm = ['ver_oliva']*6+['ver_verde']*3+['ver_grigio', 'ver_sabbia', 'ver_blu']
    for j in range(3):
        for i in range(5):
            if (i, j) in ((4, 0), (0, 2)): continue
            fusto(k, -1.7+i*.8+(j % 2)*.4+k.r.uniform(-.03, .03), (j-1)*.72+k.r.uniform(-.03, .03), 0, k.r.choice(mm))
    fusto(k, 2.5, -1.3, 0, 'ver_oliva', coricato=.6); fusto(k, -2.4, 1.35, 0, 'ver_sabbia', coricato=2.3); k.box('legno', (1.9, 1.55, .08), (.28, 1.7, .08), 1.2)
@oggetto('fusti_02', SENZA, 2)
def fusti_02(k):
    mm = ['ver_oliva']*5+['ver_verde']*3+['ver_grigio', 'ver_sabbia']
    for q in range(3):                             # catasta coricata a piramide, due file testa a testa
        for i in range(5-q):
            for s in (-1, 1): fusto(k, (i-(4-q)/2)*.80, s*.52, q*.68, k.r.choice(mm), coricato=PI/2+k.r.uniform(-.02, .02))
    for y in (-.75, .75): k.box('legno', (0, y, .05), (4.8, .2, .12)); [k.box('legno_ch', (sg*2.15, y, .15), (.25, .3, .25)) for sg in (-1, 1)]
    fusto(k, 2.9, -.7, 0, 'ver_oliva'); fusto(k, 2.8, .2, 0, 'ver_grigio')
@oggetto('fusti_03', SENZA, 2)
def fusti_03(k):
    k.box('legno_sc', (0, 0, .06), (2.7, 1.9, .06)); [k.box('legno', (-1.2+.4*i, 0, .14), (.34, 2.0, .06), k.r.uniform(-.02, .02)) for i in range(7)]
    for x, y, m in ((-.85, .45, 'ver_oliva'), (-.05, .5, 'ver_oliva'), (.8, .42, 'ver_sabbia'), (-.8, -.4, 'ver_verde'), (.05, -.38, 'ver_oliva')): fusto(k, x, y, .17, m)
    k.cil('metallo', (.05, -.38, 1.1), (.05, -.38, 1.75), .06, n=6); k.trave('metallo', (.05, -.38, 1.7), (.6, -.7, 1.8), .07); k.tubo('gomma', [(.05, -.3, 1.4), (.9, -.5, .8), (1.5, -1.0, .2), (2.1, -.8, .06), (2.4, -.2, .06), (2.0, .1, .06)], .06, 6)
    fusto(k, 1.7, 1.3, 0, 'ver_grigio', coricato=.3); fusto(k, -2.0, -.9, 0, 'ver_oliva', coricato=1.9); cassa(k, -2.0, .8, 0, (.8, .6, .5), .3)

@oggetto('antenna_01', SENZA, 2)
def antenna_01(k):
    H = 25.0; w = lambda z: 1.15-(1.15-.32)*z/H; C = [(-1, -1), (1, -1), (1, 1), (-1, 1)]; n = 12; k.box('cemento', (0, 0, .2), (3.0, 3.0, .4), rast=.08)
    for i in range(n):
        z0, z1 = H*i/n, H*(i+1)/n; a, c = w(z0), w(z1); m = 'ver_chiaro' if i % 4 < 2 else 'ver_grigio'
        for (x, y), (x2, y2) in zip(C, C[1:]+C[:1]):
            k.cil(m, (x*a, y*a, z0), (x*c, y*c, z1), .10, n=6); k.cil(m, (x*a, y*a, z0), (x2*c, y2*c, z1), .055, n=5); k.cil(m, (x*c, y*c, z1), (x2*c, y2*c, z1), .055, n=5)
    k.box('metallo_sc', (0, 0, 16.6), (1.9, 1.9, .1)); k.cil('ver_chiaro', (0, 0, H), (0, 0, H+3), .07, n=6)
    for z in (H, H-3): k.trave('ver_chiaro', (-1.5, 0, z), (1.5, 0, z), .1); k.trave('ver_chiaro', (0, -1.5, z), (0, 1.5, z), .1)
    for i in range(4):
        t = PI/4+PI/2*i; d = V((math.cos(t), math.sin(t), 0)); k.box('cemento', d*10.5+Z*.2, (.9, .9, .5), t, rast=.08); k.cil('metallo_sc', d*10.5+Z*.4, d*10.3+Z*.8, .1, n=6)
        for z in (12.5, 23.0): k.corda('cavo', d*(w(z)*1.3)+Z*z, d*10.4+Z*.7, .032, .12, 10)
    k.box('legno_verde', (2.9, -1.2, .9), (1.6, 2.2, 1.8)); k.fogli('lam_verde', falda((2.0, -2.6, 2.15), (0, 1, 0), (1.9, 0, -.25)), 2.8, 1.95, .35, 3, 1, .04); k.tubo('gomma', [(2.1, -.8, .3), (1.2, -.4, .45)], .06)
MATERIALI['cavo'] = lambda n: semplice(n, '#8b8f8e')
@oggetto('manica_vento_01', SENZA, 2)
def manica_vento_01(k):
    for i in range(22): t = 2*PI*i/22; k.box('ver_bianco', (3.0*math.cos(t), 3.0*math.sin(t), .1), (.42, .34, .24), t+k.r.uniform(-.3, .3), rast=.07)
    k.box('cemento', (0, 0, .15), (.9, .9, .3), rast=.08); k.cil('ver_bianco', (0, 0, 0), (0, 0, 6.2), .10, .07, n=8); d = V((.86, .50, 0)); s = V((-d.y, d.x, 0)); A = V((0, 0, 6.0))
    k.tubo('metallo_sc', [A+d*.35+s*.46*math.cos(t)+Z*.46*math.sin(t) for t in np.linspace(0, 2*PI, 15)], .05, 5)
    for i in range(5):
        def f(u, v, i=i): q = (i+v)/5; r = .46-.24*q; c = A+d*(.35+3.6*q)+s*.12*math.sin(q*7)-Z*(1.1*q**1.7); t = 2*PI*u; return c+s*r*math.cos(t)*(1+.06*math.sin(q*30))+Z*r*math.sin(t)
        k.sup('manica_a' if i % 2 == 0 else 'manica_b', f, 14, 5, 2.4, .7)
    for i in range(3): t = 2.0+2.09*i; k.corda('corda', (0, 0, 4.6), (2.4*math.cos(t), 2.4*math.sin(t), 0), .028, .04)
MATERIALI.update(manica_a=lambda n: tela(n, '#cfccbd', '#dedbcd', '#aeab9d'), manica_b=lambda n: tela(n, '#b9a47c', '#cbb68d', '#968462'))
@oggetto('ponte_01', R4, 2)
def ponte_01(k):
    z = 2.6; tavolato_y(k, 'assi_molo', -3.7, 3.7, -13, 13, z, .4, .035); 
    for x in (-3, -1, 1, 3): k.box('legno_sc', (x, 0, z-.25), (.35, 26, .4))
    for sx in (-1.55, 1.55): 
        for i in range(3): [k.box('legno', (sx+(i-1)*.36, -10.8+5.4*j, z+.08), (.32, 5.3, .07), k.r.uniform(-.01, .01)) for j in range(5)]       # corsie per le ruote
    for sg in (-1, 1):
        for i in range(6): k.box('legno', (sg*3.62, -10.85+4.34*i, z+.2), (.3, 4.2, .3))
        for y in np.linspace(-12.2, 12.2, 8): k.trave('palo', (sg*3.85, y, z-.4), (sg*3.9, y, z+1.15), .2); k.trave('legno', (sg*3.9, y, z+.95), (sg*4.55, y, z-.2), .13)
        k.trave('legno_ch', (sg*3.9, -12.6, z+1.12), (sg*3.9, 12.6, z+1.12), .2, .12); k.trave('legno', (sg*3.9, -12.6, z+.65), (sg*3.9, 12.6, z+.65), .08, .16)
        for y in (-8.6, 0, 8.6): k.trave('palo', (sg*4.7, y, -1.5), (sg*3.5, y, z-.4), .34)
    for y in (-8.6, 0, 8.6): k.trave('palo', (-4.5, y, z-.55), (4.5, y, z-.55), .36, .36); k.trave('legno_sc', (-4.6, y+.2, -.6), (3.6, y+.2, z-.7), .2)
    for x, y in ((.6, 5.2), (-.4, -7.3)): k.box('legno_ch', (x, y, z+.075), (1.6, .38, .06), .03)
    for sg in (-1, 1): k.box('legno_sc', (0, sg*13.05, z-.2), (8.2, .4, .6))

MATERIALI.update(lam_bianca=lambda n: lamiera(n, '#c0c2b9', '#cfd0c6', '#a7aba3', .2), legno_calce=lambda n: legno(n, '#a39b8c', '#b5ad9c', '#857d70', '#dcdad0', .75))
@oggetto('chiesa_01', R4, 2)
def chiesa_01(k):
    lam = [('lam_bianca', 10), ('lam_chiara', 2.2), ('lam_chiara2', .5)]; b = 'legno_calce'
    k.box('cemento_ch', (0, -1.4, .15), (7.2, 14.4, .3)); k.box(b, (0, -1.4, 2.2), (6.4, 13.4, 4.2)); due_falde(k, lam, 7.4, -8.5, 5.4, 4.0, 6.3, file=3, listello=b, gronda=b); [k.trave(b, (sg*3.78, -8.6, 4.02), (sg*3.78, 5.5, 4.02), .26, .16) for sg in (-1, 1)]; [k.trave(b, (0, y, 6.42), (sg*3.75, y, 4.08), .34, .12) for sg in (-1, 1) for y in (-8.55, 5.45)]
    # abside poligonale in basso
    k.prisma(b, [(-2.0, -8.2), (-1.5, -9.6), (1.5, -9.6), (2.0, -8.2)], 0, 3.0)
    for (x0, y0), (x1, y1) in (((2.3, -8.1), (1.7, -10.0)), ((1.7, -10.0), (-1.7, -10.0)), ((-1.7, -10.0), (-2.3, -8.1))):
        a, c = V((x0, y0, 3.0)), V((x1, y1, 3.0)); e = (c-a).normalized(); apex = V((0, -8.3, 4.1)); L = (c-a).length; h = ((a+c)/2-apex).length
        k.fogli(lam, lambda u, v, a=a, c=c, L=L, h=h: (apex.lerp(a.lerp(c, u/L), v/h), Z), L, h, .4, 3, 1, .04)
    # campanile sopra l'ingresso: tetto basso, cella campanaria bianca, cuspide
    k.box(b, (0, 6.4, 3.6), (3.2, 3.2, 7.2)); 
    def piramide(cx, cy, g, zg, zc, m, tronco=0.0):
        with k.a(Matrix.Translation((cx, cy, 0))):
            for i in range(4):
                with k.a(Matrix.Rotation(i*PI/2, 4, 'Z')):
                    L = math.hypot(g-tronco, zc-zg)
                    def f(u, v): t = tronco+(g-tronco)*max(v/L, .02); return V((t, (u/(2*g)*2-1)*t, zc-(zc-zg)*(t-tronco)/(g-tronco))), V((zc-zg, 0, g-tronco)).normalized()
                    k.fogli(m, f, 2*g, L, .4, 3, 1, .035); k.trave(b, (tronco, tronco, zc+.04), (g, g, zg+.08), .16, .08); k.trave(b, (g+.02, -g, zg-.02), (g+.02, g, zg-.02), .14, .2)
    k.box(b, (0, 6.4, 7.3), (3.9, 3.9, .22))
    for sg in (-1, 1): k.box(b, (sg*1.8, 6.4, 7.75), (.26, 3.86, .7)); k.box(b, (0, 6.4+sg*1.8, 7.75), (3.86, .26, .7)); [k.box(b, (sg*1.8, 6.4+s2*1.8, 7.95), (.46, .46, 1.1), rast=.05) for s2 in (-1, 1)]
    k.box(b, (0, 6.4, 8.6), (1.7, 1.7, 2.4)); k.box(b, (0, 6.4, 9.7), (2.3, 2.3, .16)); piramide(0, 6.4, 1.22, 9.75, 11.6, 'lam_verde')
    k.cil(b, (0, 6.4, 11.6), (0, 6.4, 13.0), .07, n=6); k.trave(b, (-.42, 6.4, 12.6), (.42, 6.4, 12.6), .12)
    # portale con gradini bianchi, finestre con scuri aperti, bordo di pietre chiare
    k.fogli('lam_chiara', falda((-1.2, 7.95, 3.0), (1, 0, 0), (0, 1.1, -.3)), 2.4, 1.1, .35, 3, 1, .035); [k.trave(b, (x, 8.9, 0), (x, 8.9, 2.65), .14) for x in (-1.05, 1.05)]
    for i in range(4): k.box('cemento_ch', (0, 8.3+.36*i, .30-.08*i), (2.9+.3*i, .4, .6-.16*i))
    for sg in (-1, 1):
        for y in (-6.4, -3.6, -.8, 2.0): 
            k.box('legno_verde', (sg*4.05, y, 2.7), (1.0, 1.25, .07), M=Matrix.Rotation(sg*.45, 3, 'Y')); k.trave('legno_calce', (sg*4.45, y-.62, 2.52), (sg*4.45, y+.62, 2.52), .09)
            k.box('cemento_ch', (sg*3.75, y+1.4, .7), (.75, .5, 1.4), rast=.1)
        for i in range(8): k.box('cemento_ch', (sg*(1.9+.05*i), 8.6+.0*i+.42*i, .1), (.34, .3, .22), k.r.uniform(-.4, .4), rast=.06)

# ================================================================== (2) CRATERI E BRUCIATI
def mat_cratere(n, forza=1.0):
    """fu = bruciato 0..1, fv = alfa di base; raggi e grana vengono dal rumore"""
    k = Nodi(n); r = k.rumore(k.pos, .9, 7, .7, .5); c = k.rampa(r, [(.3, tinta('#6b614e')), (.48, tinta('#877b63')), (.62, tinta('#a39678')), (.75, tinta('#b9ac8d'))])
    q = k.op('MULTIPLY_ADD', k.op('SUBTRACT', k.rumore(k.pos, .8, 6, .7), .5), .9, k.fu); b = k.rampa(k.rumore(k.pos, 1.8, 6, .7), [(.3, tinta('#26262a')), (.6, tinta('#45433f')), (.8, tinta('#6d6a62'))]); c = k.mix(k.op('MULTIPLY', k.soglia(q, .25, .75), .92), c, b)
    s = k.rumore(k.pos, 3.4, 3, .5); c = k.mix(k.op('MULTIPLY', k.soglia(s, .62, .68), .55), c, tinta('#a9a18b')); c = k.moltiplica(c, k.fra(k.soglia(k.rumore(k.pos, 2.4, 5, .7), .3, .7), .7, 1.2))
    a = k.soglia(k.op('MULTIPLY_ADD', k.op('SUBTRACT', k.rumore(k.pos, 1.6, 7, .75), .5), 1.25, k.fv), .10, .95); a = k.op('MULTIPLY', a, k.soglia(k.fv, .0, .22)); return k.fine(c, .97, 0, k.op('ADD', r, s), .5, .15, a)
MATERIALI['cratere'] = mat_cratere
def cratere(k, R, prof, seme, brucio=.8, ov=1.0):
    """R = raggio totale compresa la terra sparsa; conca al centro, orlo rialzato irregolare, raggi di terra"""
    rc = R*.46
    def pol(x, y): r = math.hypot(x, y*ov); a = math.atan2(y, x); return r, a
    def bordo_(a): return rc*(1+.16*rn(math.cos(a)*1.4, math.sin(a)*1.4, seme)+.07*rn(math.cos(a)*4, math.sin(a)*4, seme))
    def f(x, y):
        r, a = pol(x, y); b = bordo_(a); t = r/b
        if t < 1: h = -prof*(1-t**2.2)+.16*prof*t**6
        else: h = prof*.42*math.exp(-((t-1.10)/.20)**2)+.16*prof*max(0, 1-(t-1)/.9)
        return h+.09*rn(x, y, seme+2, 1.6)*min(1, prof)+.05*rn(x, y, seme+3, 3.4)
    def m(x, y, z):
        r, a = pol(x, y); b = bordo_(a); t = r/b; raggi = .5+.9*rn(math.cos(a)*3.2, math.sin(a)*3.2, seme+5); fine_ = 1-(r-b*1.15)/max(.3, (R-b*1.15)*(.62+.55*raggi))
        al = 1.15 if t < 1.15 else max(0, min(1.15, fine_*1.05)); al *= liscia((R*1.03-r)/(R*.10)); br = brucio*(1.05-.62*t) + .35*brucio*max(0, rn(x, y, seme+8, .7)); return (max(0, min(1, br)), al)
    campo(k, 'cratere', f, -R, R, -R, R, max(.14, R/42), m); 
    for i in range(int(R*9)):
        a = k.r.uniform(0, 6.28); r = rc*k.r.uniform(.95, 1.9); x, y = r*math.cos(a), r*math.sin(a); q = k.r.uniform(.09, .24); k.box('zolla', (x, y, f(x, y)+q*.2), (q*1.5, q, q*.8), k.r.uniform(0, 3), rast=q*.2)
MATERIALI['zolla'] = lambda n: semplice(n, '#7e735c', var=.3)
for i_, (R_, p_, b_, o_) in enumerate(((2.7, .34, .80, 1.0), (4.0, .50, .72, 1.1), (5.4, .62, .75, .92), (7.0, .85, .80, 1.05))):
    oggetto(f'cratere_0{i_+1}', SENZA, 2, senza_ombra=True)(lambda k, a=(R_, p_, 3.7*i_+1, b_, o_): cratere(k, *a))
def bruciato(k, a, b, seme, rottami):
    def m(x, y, z):
        d = math.hypot(x/a, y/b)*(1+.30*rn(x, y, seme, .35)); br = 1.0-.45*d+.35*rn(x, y, seme+3, .6); return (max(.15, min(1, br)), max(0, min(1.1, (1.0-d)*1.9))*liscia((1.0-max(abs(x)/a, abs(y)/b))/.08))
    f = lambda x, y: .03+.07*rn(x, y, seme, 1.4); campo(k, 'cratere', f, -a, a, -b, b, .2, m)
    for i in range(rottami):
        x, y = k.r.gauss(0, a*.32), k.r.gauss(0, b*.32); t = k.r.random()
        if t < .45: k.box('carbone', (x, y, .08), (k.r.uniform(.5, 1.8), .14, .12), k.r.uniform(0, 3.1))
        elif t < .68: k.box('carbone' if t < .56 else 'lam_rugg', (x, y, .1), (k.r.uniform(.25, .9), k.r.uniform(.15, .4), .03), k.r.uniform(0, 3.1), M=Matrix.Rotation(k.r.uniform(-.4, .4), 3, 'X') @ Matrix.Rotation(k.r.uniform(0, 3), 3, 'Z'))
        else: k.box('zolla', (x, y, .08), (.3, .22, .16), t*9, rast=.05)
MATERIALI['carbone'] = lambda n: semplice(n, '#38373a', var=.35)
oggetto('bruciato_01', SENZA, 2, senza_ombra=True)(lambda k: bruciato(k, 4.2, 3.8, 21.0, 16))
oggetto('bruciato_02', SENZA, 2, senza_ombra=True)(lambda k: bruciato(k, 7.0, 4.4, 33.0, 30))

# ================================================================== (2) RELITTI
MATERIALI.update(rel_pelle=lambda n: lamiera(n, '#9a9d95', '#adb0a6', '#7f837d', .4, metal=.18, colature=.35), rel_verde=lambda n: lamiera(n, '#747c69', '#8b9180', '#5f6758', .5, metal=.08, colature=.4),
    nave_ponte=lambda n: lamiera(n, '#86817a', '#9d978d', '#6b6862', .72, '#76695c', .05, colature=.4), nave_scafo=lambda n: lamiera(n, '#6d665e', '#7d766c', '#575350', .8, '#77695b', .05, colature=.45),
    nave_grigia=lambda n: lamiera(n, '#8d8d85', '#9d9d93', '#777770', .65, '#7a6c5e', .05, colature=.45), nave_bianca=lambda n: lamiera(n, '#aeaca0', '#bebcaf', '#94928a', .6, '#83756a', .05, colature=.5))
def fusoliera(k, prof, y0, y1, mat, salta=.12, n=9, rs=(1.0, 1.08), interno=True):
    """Tronco di fusoliera: prof(y)->(raggio, z del centro); pannelli mancanti, centine e correnti a vista"""
    L = y1-y0; rm = max(prof(y0+L*i/10)[0] for i in range(11)); P_ = 2*PI*rm
    def p(u, v, q=1.0): y = y0+u; r, zc = prof(min(max(y, min(y0, y1)), max(y0, y1))); t = v/P_*2*PI; return V((r*rs[0]*q*math.sin(t), y, zc+r*rs[1]*q*math.cos(t))), V((math.sin(t), 0, math.cos(t)))
    k.fogli(mat, p, L, P_, .32, 3, n, .0, 3, .7, salta)
    if interno: k.sup('buio', lambda u, v: p(u*L, v*P_, .80)[0], 10, 14)
    m = max(2, round(L/.65))
    for i in range(m+1): k.tubo('metallo_sc', [p(L*i/m, P_*j/16, .95)[0] for j in range(17)], .045, 5)
    for j in range(10): k.tubo('metallo_sc', [p(L*i/8, P_*j/10, .93)[0] for i in range(9)], .032, 4)
def ala(k, L, c0, c1, frec, mat, salta=.1, sp=.16, rott=.0):
    """Semiala: radice nell'origine, verso +x, bordo d'attacco verso +y; centine e longheroni dove manca il rivestimento"""
    def g(u, v): t = u/L; c = c0+(c1-c0)*t; return c, frec*t
    def f(u, w):
        c, o = g(min(u, L), 0); q = min(max(w, 0), 1); return V((u, o+c*.35-c*q, sp*c*(.35+q)*max(0, 1-q)**.7*1.25)), Z
    nv = 3; k.fogli(mat, lambda u, v: f(u, v), L, 1.0, .34, 3, nv, .0, 3, .5, salta)
    for i in range(int(L/.55)+1):
        u = min(L, i*.55); k.tubo('metallo_sc', [f(u, q)[0]-Z*.05 for q in np.linspace(0, 1, 7)], .035, 4)
    for q in (.22, .62): k.trave('metallo_sc', f(0, q)[0]-Z*.10, f(L+rott, q)[0]-Z*.10, .10, .12)
    k.sup('buio', lambda u, v: f(u*L, .06+v*.86)[0]*1.0-Z*.14, 6, 4)
def elica(k, pale, piega=.5, r=1.5):
    k.cil('metallo_sc', (0, -.1, 0), (0, .25, 0), .2, .08, n=10)
    for a in pale:
        d = V((math.cos(a), 0, math.sin(a))); P = [d*r*t+V((0, -piega*t**2, 0)) for t in np.linspace(.08, 1, 7)]
        for p, q in zip(P, P[1:]): k.trave('metallo', p, q, .22, .05, su=V((0, 1, .5)))
def motore(k, r=.62):
    k.cil('metallo_sc', (0, -.35, 0), (0, .25, 0), r*.45, n=12)
    for i in range(9): t = 2*PI*i/9; d = V((math.cos(t), 0, math.sin(t))); k.cil('metallo', d*r*.4, d*r, .15, n=8); k.cil('metallo_sc', d*r*.7, d*r*.76, .18, n=8)
def sabbia_attorno(k, a, b, seme, z0=.35, dy=0.0, dune=()):
    """Sabbia accumulata contro il relitto: ne copre le parti basse e sfuma in trasparenza"""
    def f(x, y):
        h = .02+z0*.35*max(0, rn(x, y, seme, .5)+.3)*liscia(1.2-math.hypot(x/a, (y-dy)/b))
        for cx, cy, r, H in dune: h += H*liscia(1-math.hypot(x-cx, y-cy)/r)
        return h+.03*rn(x, y, seme, 2.0)
    k.senza_ombra.add('suolo_sabbia'); campo(k, 'suolo_sabbia', f, -a, a, dy-b, dy+b, .25, lambda x, y, z: (0, max(0, min(1.1, 1.75*(1-math.hypot(x/a, (y-dy)/b)*(1+.22*rn(x, y, seme+2, .4)))))*liscia((1-max(abs(x)/a, abs(y-dy)/b))/.08)))
MATERIALI['suolo_sabbia'] = lambda n: suolo(n, ('#a3987d', '#b9ae92', '#c9bfa3', '#d2c9b0'), foto='coast_sand_01', sasso='#8f8872')
T_, Rz, Rx, Ry = (lambda x, y, z=0.0: Matrix.Translation((x, y, z))), (lambda a: Matrix.Rotation(a, 4, 'Z')), (lambda a: Matrix.Rotation(a, 4, 'X')), (lambda a: Matrix.Rotation(a, 4, 'Y'))
@oggetto('relitto_aereo_01', (0, 120, 240), 2)
def relitto_aereo_01(k):
    """Monomotore a terra, mezzo sepolto: ala sinistra staccata, coda spezzata"""
    pel = [('rel_verde', 5), ('rel_pelle', 1.6)]
    sabbia_attorno(k, 7.6, 7.4, 4.0, .4, -.4, ((-1.3, 1.6, 1.9, .75), (1.2, -1.3, 1.6, .50), (3.2, .2, 1.5, .55), (-5.9, -.6, 1.6, .50), (.9, -5.2, 1.5, .50)))
    k.a(Matrix.Scale(1.18, 4)); k.__enter__()
    with k.a(T_(0, 0, .22), Rz(.05), Rx(-.04), Ry(-.09)):
        pr = lambda y: (.62*(1-.30*max(0, -y/4.0)**1.3), .35)
        fusoliera(k, pr, -2.6, 2.9, pel, .13); k.box('buio', (0, .15, 1.0), (.70, 1.7, .14)); [k.tubo('metallo_sc', [V((.44*math.cos(t), y, .85+.42*math.sin(t))) for t in np.linspace(0, PI, 9)], .04, 5) for y in (.85, .3, -.4)]; k.box('metallo_sc', (0, -.15, .92), (.45, .12, .5), rast=.04)
        with k.a(T_(.45, 1.0, .05), Ry(.03)): ala(k, 4.7, 2.2, 1.35, -.25, pel, .15, rott=.35)
        with k.a(T_(-.45, 1.0, .1), Matrix.Scale(-1, 4, (1, 0, 0))): ala(k, 1.1, 2.2, 2.05, -.05, pel, .35, rott=.5)
    with k.a(T_(-5.3, -1.0, .12), Rz(2.62), Ry(-.07)): ala(k, 3.7, 1.95, 1.2, -.2, pel, .22, rott=.45)
    with k.a(T_(.55, -4.1, .1), Rz(-.42), Ry(-.25)):
        fusoliera(k, lambda y: (.42*(1-.62*max(0, -(y-1.0)/3.2)), .32), -2.0, .9, pel, .16); 
        with k.a(T_(.15, -1.5, .4)): ala(k, 1.75, 1.05, .65, -.15, pel, .1)
        with k.a(T_(-.15, -1.5, .4), Matrix.Scale(-1, 4, (1, 0, 0)), Ry(.3)): ala(k, 1.5, 1.05, .7, -.15, pel, .25)
        with k.a(T_(0, -1.55, .5), Ry(-1.1)): ala(k, 1.3, 1.2, .6, -.35, 'rel_pelle', .05)
    with k.a(T_(.35, 4.1, .38), Rz(-.3), Rx(-.35)): motore(k, .66); k.fogli(pel, lambda u, v: (V((.74*math.sin(v/.74), -.75+u, .74*math.cos(v/.74))), V((math.sin(v/.74), 0, math.cos(v/.74)))), .75, 4.65, .25, 3, 6, .0, 2, .8, .3)
    with k.a(T_(.75, 5.0, .22), Rz(-.55), Rx(-.9)): elica(k, (.4, 2.5, 4.6), .55, 1.35)
    for i in range(16): x, y = k.r.uniform(-5, 5), k.r.uniform(-5, 4); k.box('rel_pelle' if i % 2 else 'rel_verde', (x, y, .22), (k.r.uniform(.3, .9), k.r.uniform(.2, .6), .03), M=(Rz(k.r.uniform(0, 6)) @ Rx(k.r.uniform(-.4, .4))).to_3x3())
    k.__exit__()
@oggetto('relitto_aereo_02', (0, 120, 240), 2, immersione=dict(attiva=True, fondo=1.5))
def relitto_aereo_02(k):
    """Bimotore da trasporto spezzato su bassofondo: un'ala e la coda scivolano sott'acqua"""
    pel = [('rel_pelle', 5), ('rel_verde', 1.3)]
    with k.a(T_(-.8, 2.6, .05), Rz(.10), Ry(.10), Rx(.055)):
        pr = lambda y: (1.05*(1-max(0, (y-3.0)/3.1)**2.2*.80), .30-.15*max(0, (y-3.0)/3.0))
        fusoliera(k, pr, -3.6, 5.9, pel, .13, 13); [k.box('vetro', (sg*.45, 4.35, 1.10), (.62, .5, .12), M=(Ry(sg*.45) @ Rx(-.35)).to_3x3()) for sg in (-1, 1)]
        with k.a(T_(.8, 1.4, .05), Ry(.02)):
            ala(k, 8.6, 3.4, 1.6, -.9, pel, .12, .15, .4)
            with k.a(T_(2.6, 1.2, .12)): k.fogli(pel, lambda u, v: (V((.62*math.sin(v/.62), -1.9+u, .62*math.cos(v/.62))), V((math.sin(v/.62), 0, math.cos(v/.62)))), 2.6, 3.9, .3, 3, 6, .0, 2, .5, .12); k.sup('buio', lambda u, v: V((.5*math.sin(6.28*u), -1.8+2.4*v, .5*math.cos(6.28*u))), 10, 3); k.a(T_(0, .85, 0)); k.__enter__(); motore(k, .6); k.__exit__(); k.a(T_(0, 1.15, 0)); k.__enter__(); elica(k, (.5, 2.6, 4.7), .6, 1.5); k.__exit__()
        with k.a(T_(-.8, 1.4, .05), Matrix.Scale(-1, 4, (1, 0, 0)), Ry(.10)):
            ala(k, 4.6, 3.4, 2.4, -.5, pel, .20, .15, .7)
            with k.a(T_(2.6, 1.0, .05)): k.fogli(pel, lambda u, v: (V((.62*math.sin(v/.62), -1.9+u, .62*math.cos(v/.62))), V((math.sin(v/.62), 0, math.cos(v/.62)))), 2.2, 3.9, .3, 3, 6, .0, 2, .8, .35); motore(k, .6)
    with k.a(T_(1.6, -5.6, -.15), Rz(-.35), Ry(-.32), Rx(.07)):
        fusoliera(k, lambda y: (.98*(1-.70*max(0, (1.6-y)/6.2)**1.1), .2), -4.4, 2.0, pel, .16, 11)
        with k.a(T_(.3, -3.5, .3)): ala(k, 3.1, 1.7, .9, -.3, pel, .12)
        with k.a(T_(-.3, -3.5, .3), Matrix.Scale(-1, 4, (1, 0, 0))): ala(k, 3.0, 1.7, .9, -.3, pel, .22)
        with k.a(T_(0, -3.4, .6), Ry(-1.15)): ala(k, 2.2, 2.0, 1.0, -.6, 'rel_pelle', .08)
    with k.a(T_(-7.6, -1.6, -.45), Rz(2.3), Ry(.12)): ala(k, 3.6, 2.4, 1.6, -.4, pel, .2, .14, .5)
    for i in range(22): x, y = max(-7, min(7, k.r.gauss(.3, 3.4))), max(-7, min(5, k.r.gauss(-1.6, 2.6))); k.box('rel_pelle', (x, y, k.r.uniform(-.7, .02)), (k.r.uniform(.4, 1.3), k.r.uniform(.3, .8), .04), M=(Rz(k.r.uniform(0, 6)) @ Rx(k.r.uniform(-.4, .4))).to_3x3())

def nave_tronco(k, yA, yB, rotto, B=14.0, D=8.0, L=100.0):
    """Tronco di mercantile fra yA e yB (prua = +50). Quota 0 = ponte di coperta. rotto = 'su' o 'giu' (capo squarciato)"""
    def b(y):
        s = y/(L/2); return B/2*max(.02, (1-max(0, (s-.52)/.48)**2.1) if s > .52 else ((1-.55*max(0, (-s-.72)/.28)**2.4) if s < -.72 else 1))
    sheer = lambda y: 1.5*max(0, y/50)**2+.8*max(0, -y/50)**2; yr = yB if rotto == 'su' else yA; dist = lambda y: abs(y-yr); Lt = yB-yA
    # ponte: lamiere larghe 1.6 m, mancanti verso la rottura
    nx, passo = 9, 3.2; ny = round(Lt/passo)
    for j in range(ny):
        y0, y1 = yA+Lt*j/ny, yA+Lt*(j+1)/ny
        for i in range(nx):
            q0, q1 = -1+2*i/nx, -1+2*(i+1)/nx; d = min(dist(y0), dist(y1))
            if k.r.random() < .75*max(0, 1-d/7.5) or k.r.random() < .035: continue
            P = []; G = []; dz = k.r.uniform(-.03, .05)+(k.r.uniform(-.8, .3)*max(0, 1-d/9))
            for v in (0, .5, 1):
                y = y0+(y1-y0)*v+.03; w = b(y)
                for u in (0, 1): P.append((w*(q0+(q1-q0)*u), y, sheer(y)+dz+.14*(1-(q0+(q1-q0)*u)**2)-.02*v)); G.append((u, v))
            k.metti('nave_ponte', P, [(0, 1, 3, 2), (2, 3, 5, 4)], [(p[0], p[1]) for p in P], False, G)
    k.sup('nave_buio', lambda u, v: (b(yA+Lt*v)*(2*u-1)*.96, yA+Lt*v*1.0, sheer(yA+Lt*v)-1.6), 4, 16, 14, 40)
    # fianchi a corsi di lamiera, murata, ordinate a vista nella rottura
    for sg in (-1, 1):
        def f(u, v, s=sg): y = yA+u; t = v/D; w = b(y)*(1-.10*t**2)+.35*max(0, (y-30)/20)*(1-t); return V((s*w, y, sheer(y)-v)), V((s, 0, .1)).normalized()
        k.fogli('nave_scafo', f, Lt, D, 1.1, 3, 4, .0, 2, .6, .03)
        def g(u, v, s=sg): y = yA+u; return V((s*(b(y)+.10*v), y, sheer(y)+v)), V((s, 0, 0))
        k.fogli([('nave_grigia', 4), ('nave_scafo', 2)], g, Lt, 1.05, 1.2, 2, 1, .0, 1, 1.0, .14); m = round(Lt/2.0)
        for i in range(m): y = yA+Lt*(i+.5)/m; k.trave('nave_grigia', (sg*b(y), y, sheer(y)+1.05), (sg*(b(y)-.75), y, sheer(y)+.05), .12) if b(y) > 2 else None
        for i in range(m): ya, yb = yA+Lt*i/m, yA+Lt*(i+1)/m; k.trave('nave_grigia', (sg*(b(ya)+.1), ya, sheer(ya)+1.1), (sg*(b(yb)+.1), yb, sheer(yb)+1.1), .26, .12) if k.r.random() > .12 else None
    vs = 1 if rotto == 'su' else -1
    for i in range(11): x = -6.5+1.3*i; l = k.r.uniform(.6, 3.6); k.trave('nave_scafo', (x, yr-vs*5, -.5), (x+k.r.uniform(-.8, .8), yr+vs*l, -.5-k.r.uniform(.2, 2.6)), .28, .4)
    for j in range(4): y = yr-vs*(1.2+1.7*j); k.trave('nave_scafo', (-6.6, y, -.45), (6.6, y, -.45-.2*j*0), .26, .4)
    for i in range(12): x, y, q = k.r.uniform(-7, 7), yr+vs*k.r.uniform(-1.5, 3.4), k.r.uniform(-3.2, -.6); k.box('nave_scafo', (x, y, q), (k.r.uniform(1, 3.2), k.r.uniform(.8, 2.4), .08), M=(Rz(k.r.uniform(0, 6)) @ Rx(k.r.uniform(-.7, .7))).to_3x3())
    return b, sheer
def stiva(k, x0, x1, y0, y1, z, assi=.5):
    """Boccaporto: battente, vano buio, resti dei quartieri di legno"""
    for a, c, d in (((x0+x1)/2, y0, (x1-x0+.4, .3, 1.1)), ((x0+x1)/2, y1, (x1-x0+.4, .3, 1.1)), (x0, (y0+y1)/2, (.3, y1-y0, 1.1)), (x1, (y0+y1)/2, (.3, y1-y0, 1.1))): k.box('nave_grigia', (a, c, z+.45), d)
    k.box('nave_buio', ((x0+x1)/2, (y0+y1)/2, z+.18), (x1-x0-.2, y1-y0-.2, .1)); n = round((y1-y0)/.55)
    for t in (.33, .66): k.trave('nave_scafo', (x0, y0+(y1-y0)*t, z+.75), (x1, y0+(y1-y0)*t, z+.75), .3)
    for i in range(n):
        for s in (0, 1):
            if k.r.random() < assi: k.box('legno_sc' if k.r.random() < .5 else 'legno', (x0+(x1-x0)*(.27+.46*s), y0+(y1-y0)*(i+.5)/n, z+1.0-k.r.uniform(0, .1)), ((x1-x0)*.46, .48, .08), k.r.uniform(-.05, .05))
def albero(k, x, y, z, h, bighi, mat='nave_grigia'):
    k.box('nave_grigia', (x, y, z+1.1), (4.4, 2.0, 2.2)); k.cil(mat, (x, y, z), (x, y, z+h), .42, .26, n=10); k.trave(mat, (x-1.9, y, z+h*.72), (x+1.9, y, z+h*.72), .26)
    for x1, y1, z1 in bighi: s = 1 if x1 > x else -1; k.cil(mat, (x+s*1.0, y+(.9 if y1 > y else -.9), z+2.3), (x1, y1, z1), .22, .15, n=8); k.corda('cavo', (x, y, z+h*.95), (x1, y1, z1), .05, .1)
    for sx in (-1, 1):
        for sy in (-1, 1): k.corda('cavo', (x, y, z+h*.9), (x+sx*6.2, y+sy*2.2, z+.6), .05, .06)
def verricello(k, x, y, z): k.box('metallo_sc', (x, y, z+.4), (1.5, 1.0, .5)); k.cil('metallo', (x-1.0, y, z+.75), (x+1.0, y, z+.75), .36, n=10); [k.cil('metallo_sc', (x+s*.95, y, z+.75), (x+s*1.1, y, z+.75), .55, n=12) for s in (-1, 1)]
def tromba(k, x, y, z, a=0.0, r=.45): k.cil('nave_bianca', (x, y, z), (x, y, z+1.6), r*.75, n=10); d = V((math.cos(a), math.sin(a), 0)); k.cil('nave_bianca', V((x, y, z+1.6))-d*.3, V((x, y, z+1.8))+d*.55, r*.8, r*1.35, n=12, mat_tappo='nave_buio')
MATERIALI['nave_buio'] = lambda n: semplice(n, '#2b2d2c', 1.0)
@oggetto('relitto_nave_01', (0, 45, 120), 2, immersione=dict(attiva=True, fondo=5.0), altezza=9.0)
def relitto_nave_01(k):
    """Mercantile da 100 m spezzato in due: prua alta sbandata a destra, poppa piu' bassa sbandata a sinistra"""
    # troncone di prua (alto a prua, la rottura affonda)
    with k.a(T_(1.6, 1.5, -1.9), Rz(-.085), Rx(.115), Ry(.235), T_(0, -4)):
        b, sh = nave_tronco(k, 5.0, 50.0, 'giu'); stiva(k, -2.9, 2.9, 10.5, 18.5, sh(14), .30); stiva(k, -2.7, 2.7, 25.0, 33.0, sh(29), .55)
        albero(k, 0, 21.8, sh(22), 11.0, ((3.9, 32.0, 2.6), (-4.6, 12.5, 1.9))); verricello(k, -1.9, 23.7, sh(23)+.1); verricello(k, 1.9, 19.9, sh(20)+.1)
        # castello di prua rialzato
        def ca(u, v): y = 37.5+u; w = b(min(y, 49.8))*.99; q = -1+2*v; return V((w*q, y, sh(y)+2.3)), Z
        k.fogli('nave_ponte', ca, 12.2, 1.0, .8, 3, 6, .0, 2, .4, .03); k.box('nave_grigia', (0, 37.5, sh(37)+1.15), (2*b(37.5), .3, 2.3))
        for sg in (-1, 1):
            P = [V((sg*b(y), y, sh(y)+3.2)) for y in np.linspace(37.5, 49.9, 9)]; k.tubo('nave_grigia', P, .10, 6); [k.cil('nave_grigia', p-Z*.95, p, .06, n=5) for p in P]; bitta(k, sg*2.6, 44.0, sh(44)+2.35); bitta(k, sg*3.4, 40.5, sh(40)+2.35); k.tubo('gomma', [(sg*.9, 42.0, sh(42)+2.5), (sg*1.3, 44.5, sh(44)+2.5), (sg*1.5, 46.4, sh(46)+2.5)], .14)
        verricello(k, 0, 41.8, sh(42)+2.35); tromba(k, -2.2, 38.8, sh(39)+2.3, 1.2); tromba(k, 2.2, 38.8, sh(39)+2.3, .8); tromba(k, -4.4, 22.5, sh(22), 2.0); tromba(k, 4.6, 20.8, sh(21), .3)
    # troncone di poppa con la sovrastruttura
    with k.a(T_(-1.8, -3.0, -1.7), Rz(.06), Rx(-.012), Ry(-.27), T_(0, 4)):
        b, sh = nave_tronco(k, -50.0, -2.0, 'su'); m = 'nave_bianca'
        k.box(m, (0, -13.5, 1.3), (12.2, 13.0, 2.6)); k.fogli('nave_ponte', lambda u, v: (V((-6.5+v, -20.4+u, 2.72)), Z), 13.6, 13.0, .75, 3, 7, .0, 1, .8, .06); k.box(m, (0, -11.6, 4.0), (9.4, 8.0, 2.6)); k.fogli([('nave_ponte', 3), ('nave_bianca', 2)], lambda u, v: (V((-5.2+v, -15.9+u, 5.35)), Z), 8.6, 10.4, .75, 3, 6, .0, 1, .8, .09)
        k.box(m, (0, -9.6, 6.5), (6.4, 3.8, 2.3)); k.fogli('nave_bianca', lambda u, v: (V((-3.7+v, -11.8+u, 7.75)), Z), 4.5, 7.4, .6, 3, 4, .0, 1, 1.0, .10); k.box('nave_buio', (0, -9.6, 7.55), (6.6, 3.9, .08))
        for sg in (-1, 1): k.box('nave_ponte', (sg*5.0, -8.7, 5.5), (3.4, 1.8, .14)); k.box(m, (sg*5.0, -7.8, 6.0), (3.4, .1, 1.0)); k.box(m, (sg*6.7, -8.7, 6.0), (.1, 1.8, 1.0))
        for h, w_, y0, y1 in ((2.75, 6.4, -20.3, -7.0), (5.4, 5.1, -15.8, -7.4)):
            ringhiera(k, [(-w_, y1, h), (-w_, (y0+y1)/2, h), (-w_, y0, h), (0, y0, h), (w_, y0, h), (w_, (y0+y1)/2, h), (w_, y1, h)], 1.0, 'nave_bianca', .06)
        # fumaiolo piegato, osteriggio di macchina, lance e gruette
        with k.a(T_(.3, -14.9, 5.3), Ry(-.22), Rx(.10)):
            k.sup('nave_grigia', lambda u, v: (1.35*math.cos(6.2832*u), 1.75*math.sin(6.2832*u), 4.6*v), 24, 5, 9.6, 4.6); k.sup('nave_scafo', lambda u, v: (1.42*math.cos(6.2832*u), 1.82*math.sin(6.2832*u), 3.6+.95*v), 24, 2, 9.6, 1); k.metti('nave_buio', [(1.25*math.cos(6.2832*i/20), 1.65*math.sin(6.2832*i/20), 4.3) for i in range(20)], [tuple(range(20))], [(0, 0)]*20)
        k.box('nave_bianca', (0, -18.4, 3.1), (3.2, 2.6, .8), rast=.4); [k.box('vetro', (sg*.75, -18.4, 3.55), (.9, 1.9, .06)) for sg in (-1, 1)]
        for sg in (-1, 1):
            for y in (-19.0, -14.6): k.tubo('nave_bianca', [(sg*5.6, y, 2.7), (sg*6.0, y, 4.3), (sg*7.0, y, 4.7)], .13, 6)
        with k.a(T_(6.5, -16.8, 3.7), Rx(.06)): Lb = lambda s: 1.05*max(0, 1-abs(s)**2.4)**.8; scafo(k, 6.6, Lb, lambda s: .55+.25*abs(s)**2, -.45, 'nave_bianca', 'legno_sc', -.1); bordo(k, 'legno', 6.6, Lb, lambda s: .57+.25*abs(s)**2, .09); [k.box('legno', (0, y, .35), (1.8, .3, .07)) for y in (-1.7, 0, 1.7)]
        stiva(k, -2.9, 2.9, -33.5, -25.5, sh(-29), .35); albero(k, 0, -23.0, sh(-23), 9.0, ((5.2, -34.0, 1.8), (-3.4, -33.0, 2.6))); verricello(k, 1.7, -36.0, sh(-36)+.1)
        # casseretto di poppa
        k.box(m, (0, -42.2, 1.6), (8.6, 7.4, 2.6)); k.fogli([('nave_ponte', 4), ('nave_bianca', 1)], lambda u, v: (V((-4.9+v, -46.4+u, 3.0)), Z), 8.4, 9.8, .75, 3, 6, .0, 1, .8, .08); k.box(m, (0, -41.6, 3.5), (3.6, 3.0, 1.0)); tromba(k, -2.9, -39.6, 2.9, 1.0); tromba(k, 2.9, -39.6, 2.9, 2.2)
        ringhiera(k, [V((sg_*b(y)*.97, y, sh(y))) for sg_, y in ((-1, -40), (-1, -45), (-1, -49.5), (1, -49.5), (1, -45), (1, -40))], 1.1, 'nave_grigia', .07); [bitta(k, sg*3.4, -47.8, sh(-48)+.05) for sg in (-1, 1)]
@oggetto('relitto_chiatta_01', (0, 135), 2, immersione=dict(attiva=True, fondo=1.3))
def relitto_chiatta_01(k):
    k.mappa = {'ver_chiatta': 'nave_scafo2', 'ver_chiatta2': 'nave_grigia2', 'legno': 'legno_sc', 'gomma': 'metallo_sc'}
    with k.a(T_(.2, .2, -.42), Rz(.04), Ry(.17), Rx(.075)):
        chiatta(k, rampa=None)
        for x, y, r in ((-.9, 2.9, .3), (.5, 1.2, 1.2), (.9, 3.3, -.4)): k.box('buio', (x, y, .45), (.8, .9, .02), r)
        def f(u, v): x, y = (u-.5)*2.7, -1.8+5.6*v; return V((x, y, .42+.75*liscia((x+1.2)/2.6)*(.5+.6*max(0, rn(x, y, 3, .5)+.4))))
        k.sup('fango', f, 14, 22, 2.7, 5.6)
    with k.a(T_(1.0, 5.6, -.28), Rz(-.42), Ry(-.12)):          # rampa strappata dai cardini
        k.box('nave_scafo2', (0, 0, 0), (3.0, 1.9, .12)); [k.box('metallo_sc', (0, y, .09), (2.8, .1, .07)) for y in np.linspace(-.8, .8, 6)]
    with k.a(T_(-2.7, 1.0, -.25), Rz(.12), Ry(.5)): k.box('nave_scafo2', (0, 0, 0), (.9, 2.6, .07))
    for i in range(9): k.box('legno_sc', (k.r.gauss(0, 2.0), k.r.gauss(1, 3.0), k.r.uniform(-.5, -.05)), (.24, k.r.uniform(.8, 2.0), .07), k.r.uniform(0, 3.1))
MATERIALI.update(nave_scafo2=lambda n: vernice(n, '#7d776a', 1.0, col_rugg='#786b5d'), nave_grigia2=lambda n: vernice(n, '#8f8f81', .95, col_rugg='#7b6e60'), fango=lambda n: semplice(n, '#8f866d', var=.15))
#@@NUOVI@@
# ================================================================== resa
def foglio_contatto(nomi, percorso, scala=3, larg=1500, fondi=('#cdbf98', '#55703f'), cart=USCITA):
    """Foglio su sabbia e su verde, con l'ombra portata, ingrandito per controllare i particolari"""
    from PIL import Image
    celle = []
    for n in nomi:
        im = Image.open(f'{cart}/{n}.png').convert('RGBA'); om = Image.open(f'{cart}/{n}_ombra.png'); om = om.resize((om.width*2, om.height*2), Image.BILINEAR)
        W, H = max(om.width, im.width), max(om.height, im.height); A = Image.new('L', (W, H), 0); A.paste(om, ((W-om.width)//2, (H-om.height)//2))
        C = Image.new('RGBA', (W, H)); C.paste(im, ((W-im.width)//2, (H-im.height)//2)); q = Image.eval(A, lambda v: 255 if v > 20 else 0); q.paste(255, mask=Image.eval(C.getchannel('A'), lambda v: 255 if v > 8 else 0))
        x0, y0, x1, y1 = q.getbbox() or (0, 0, W, H); r = (max(0, x0-4), max(0, y0-4), min(W, x1+4), min(H, y1+4)); celle.append((C.crop(r), A.crop(r)))
    lp = max(larg//scala, max(c[0].width for c in celle)); x = y = riga = 0; pos = []
    for C, A in celle:
        if x and x+C.width > lp: x = 0; y += riga+6; riga = 0
        pos.append((x, y)); x += C.width+6; riga = max(riga, C.height)
    F = Image.new('RGB', (lp, 2*(y+riga)+6))
    for i, fondo in enumerate(fondi):
        P = Image.new('RGB', (lp, y+riga), fondo)
        for (C, A), q in zip(celle, pos): P.paste(Image.new('RGB', A.size, (18, 24, 40)), q, A.point(lambda a: int(a*.55))); P.paste(C, q, C)
        F.paste(P, (0, i*(y+riga+6)))
    F.resize((F.width*scala, F.height*scala), Image.LANCZOS).save(percorso)

def produci(nome, prova=False, campioni=48, rot=None):
    o = OGGETTI[nome]; t = time.time(); cart = f'{USCITA}/_prove' if prova else USCITA; fatti = []
    rr = rot if rot is not None else (o['rot'][:1] if prova else o['rot'])
    IMMERSIONE.update(attiva=False, fondo=3.0); IMMERSIONE.update(o.get('immersione', {})); random.seed(nome)
    k = Kit(nome); o['f'](k)
    for g in rr:
        s = scena_vuota(); s.cycles.filter_width = 1.25; s.cycles.max_bounces = 4
        objs = k.oggetti(g or 0); n = nome + ('' if g is None else f'_r{g:03d}')
        rendi(objs, n, cart, campioni=campioni, altezza=o.get('altezza')); fatti.append(n)
        if o.get('senza_ombra'):
            from PIL import Image
            p = f'{cart}/{n}_ombra.png'; Image.new('L', Image.open(p).size, 0).save(p)
    print('OGGETTO', nome, len(rr), 'rese', round(time.time()-t, 1), 's', flush=True); return fatti

def tutti_i_nomi(n): return [n + ('' if g is None else f'_r{g:03d}') for g in OGGETTI[n]['rot']]
if __name__ == '__main__':
    arg = sys.argv[1:]; prova = '--prova' in arg; solo = [a for a in arg if a in OGGETTI]
    ignoti = [a for a in arg if not a.startswith('--') and a not in OGGETTI and not a.isdigit()]
    if ignoti: sys.exit(f'Nomi sconosciuti: {ignoti}')
    if '--gruppo' in arg: solo = [n for n, o in OGGETTI.items() if o['gruppo'] == int(arg[arg.index('--gruppo')+1])]
    if '--foglio' not in arg:
        fatti = []
        for n in solo or OGGETTI: fatti += produci(n, prova, rot=(45,) if '--45' in arg else None)
        if prova: foglio_contatto(fatti, f'{USCITA}/_prove/_foglio.png', cart=f'{USCITA}/_prove')
    if not prova: foglio_contatto([m for n in OGGETTI for m in tutti_i_nomi(n)[:1] if os.path.exists(f'{USCITA}/{m}.json')], f'{USCITA}/_foglio.png', 2, 2800)
