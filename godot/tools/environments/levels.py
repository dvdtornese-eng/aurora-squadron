"""Ricette degli undici teatri. Ogni funzione descrive un viaggio lungo 8192 unita': apertura, luoghi riconoscibili, respiro in mare."""
import math, numpy as np
from terrain import ombra, CELLA, SOLE, dy
ss = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
sen = lambda a, p, f=0., b=0.: (lambda y: b + a * np.sin(y / p + f))

def corallo(M):
    """1. Mar dei Coralli: lagune turchesi, un'isola verde con porto e campo d'aviazione."""
    m = M(101, spiaggia=13, barriera=52, foresta=.47)
    m.atollo(70, 1080, 330, 380, 15, 8, 30).isola(40, 1080, 26, 18)
    m.isola(-150, 1900, 60, 38, 30).isola(170, 2120, 44, 60, -20).isola(-40, 2330, 34, 26)
    m.isola(-40, 3700, 300, 760, 6, 62).spiana(-60, 3560, 330, 760, .55).isola(300, 2950, 70, 50, 20).isola(-370, 4350, 60, 90, 10)
    m.atollo(-120, 5500, 300, 420, -20, 9, 34).atollo(260, 6350, 210, 180, 0, 5, 26).isola(-170, 6950, 90, 60, 25).isola(150, 7300, 56, 82, -15).componi()
    m.base(-90, 3560, 640, 1); m.strada(sen(34, 260, 1.2, 150), 3080, 4330)
    m.villaggio(120, 4230, 10, 80, True, True); m.villaggio(-150, 6950, 6, 50, False, True); m.piantagione(60, 3050, 150, 130); m.molo(150, 3340, 'e', 5); m.molo(-180, 3240, 'o', 3, False)
    m.relitto('relitto_aereo_02_r120', -30, 5420); m.relitto('relitto_chiatta_01_r135', 200, 7230); m.relitto('relitto_aereo_01_r000', 140, 7310)
    m.natura(.75, .4, .3, .1); return m

def moresby(M):
    """2. Port Moresby: baia con porto, foresta e le creste degli Owen Stanley ai lati della valle."""
    m = M(202, spiaggia=9, barriera=40, foresta=.40); v = sen(70, 900, .4)
    m.terra(780, 7600, 150, 1., (v, 120)).isola(-250, 420, 70, 40, 20).isola(210, 560, 50, 70).fiume(sen(95, 520, 2.1, -20), 700, 7800, 30).spiana(130, 1700, 330, 700, .6).componi()
    m.base(120, 1700, 620, 1, crateri=6); m.strada(m.lungo(0, 66), 1100, 7300); m.strada(m.lungo(0, -74), 2300, 7100, 'rail', 16)
    m.molo(-60, 1100, 's', 6); m.molo(80, 1120, 's', 4, False); m.villaggio(-150, 1250, 10, 80, True, True); m.villaggio(60, 3350, 8, 70); m.villaggio(-20, 5150, 9, 75, True); m.villaggio(150, 6500, 7, 60); m.piantagione(-190, 1720, 190, 300)
    m.natura(.55, .6, .3, .5, 0, .35); return m

def midway(M):
    """3. Midway: oceano aperto; al centro l'atollo con Sand Island ed Eastern Island e le tre piste incrociate."""
    m = M(303, spiaggia=16, barriera=60, foresta=.60, frastaglio=.7)
    m.atollo(-160, 1050, 150, 130, 0, 3, 18, .3).atollo(0, 3300, 440, 640, 8, 2, 22, .3).isola(-130, 3620, 150, 210, -25, 0, .35).isola(120, 2960, 190, 180, 0, 0, .25).spiana(120, 2960, 250, 230, .5).spiana(-130, 3620, 150, 240, .5)
    m.atollo(210, 5600, 190, 260, 20, 3, 18, .3).isola(-200, 6500, 30, 22).componi()
    for a, x, y in ((8, 88, 2962), (64, 128, 3020), (-58, 132, 2920)): m.pista(x, y, 330, a, 'coral', 46)
    m.pista(-138, 3610, 330, -24, 'coral', 46)
    for i, (n, x, y) in enumerate((('hangar_01_r000', -190, 3690), ('hangar_01_r000', -108, 3715), ('hangar_02_r045', -70, 3560), ('hangar_02_r000', 214, 3000))): m.metti(n, x, y, 1, True, solido=True); m.luci.append((x, y, 70, 0))
    for i in range(6): m.metti('serbatoio_01', -205 + (i % 3) * 32, 3540 + (i // 3) * 32, solido=True)
    alloggi = ['quonset_01_r000', 'quonset_01_r090', 'baracca_01_r000', 'baracca_01_r090', 'baracca_02_r000', 'tenda_01_r000', 'tenda_02_r000', 'casse_01', 'fusti_02', 'casse_03']; difese = ['piazzola_01_r000', 'piazzola_02_r090', 'bunker_01_r180', 'piazzola_02_r270', 'piazzola_01_r270']
    m.campo(120, 2960, 170, alloggi + alloggi + difese); m.campo(-140, 3620, 170, alloggi + alloggi + difese + ['torre_01_r090']); m.metti('antenna_01', -60, 3680, m=.4); m.metti('cisterna_01', -220, 3620); m.molo(-60, 3500, 'e', 5); m.molo(40, 3000, 'n', 3); m.relitto('relitto_aereo_02_r000', 40, 5560)
    m.naufragio('relitto_portaerei_01_r110', -36, 4740, ((-52, 22), (34, -14)), 2, 6); m.naufragio('relitto_portaerei_01_r015', 74, 7330, ((-10, -28), (10, 44)), 2, 6); m.naufragio('relitto_nave_01_r120', -110, 2010, ((10, 0),), 1, 3); m.rottami(60, 6550, 4, 70)
    for i in range(7): m.metti(f'cratere_0{1 + i % 4}', 120 + 34 * (i - 3), 2960 + 50 * math.sin(i * 2.2), 1, True, False)
    m.natura(.12, .1, .35); return m

def aleutine(M):
    """4. Aleutine: mare grigio, tundra, vulcani innevati, scogliere e nebbia."""
    m = M(404, spiaggia=7, barriera=0, freddo=True, foresta=2., frastaglio=1.5)
    m.isola(-190, 1250, 170, 330, 20, 85).isola(260, 1750, 110, 190, -15, 60).isola(120, 3150, 300, 560, -8, 170).isola(-330, 3900, 120, 240, 10, 70).spiana(-60, 2960, 190, 300, .6)
    m.isola(-170, 5250, 210, 330, 25, 120).isola(230, 5000, 60, 90, 0, 26).isola(240, 6300, 160, 300, -20, 95).isola(-260, 7050, 120, 160, 5, 60).isola(20, 7350, 40, 30, 0, 14).componi()
    m.pista(-70, 2960, 380, 0, 'steel', 60)
    for i in range(9): m.metti(['quonset_01_r000', 'quonset_02_r000', 'quonset_01_r090'][i % 3], 10 + (i % 3) * 34, 2850 + (i // 3) * 68, solido=True); m.luci.append((10 + (i % 3) * 34, 2850 + (i // 3) * 68, 40, 0))
    m.metti('hangar_02_r000', -140, 3040, 1, True, solido=True); m.metti('serbatoio_01', -150, 2960, solido=True); m.metti('serbatoio_01', -150, 2925, solido=True); m.metti('antenna_01', 60, 3080, m=.4); m.molo(-140, 2880, 'o', 4); m.relitto('relitto_nave_01_r120', 150, 5640); m.arenato(1800, 'r100'); m.rottami(-20, 4420, 4, 80)
    m.natura(0, 0, .10, 1.0, .9, .5, 0, .8); return m

def guadalcanal(M):
    """5. Guadalcanal, sbarco: la costa scorre a destra, spiagge con chiatte, palmeti ordinati, il Lunga e il campo appena preso."""
    m = M(505, spiaggia=17, barriera=58, foresta=.45); c = lambda y: -30 + 70 * np.sin(y / 620 + .7) + 30 * np.sin(y / 260)
    m.costa(1, c, 620, 7300, 70).isola(-330, 2300, 60, 90, 10).isola(-300, 5700, 80, 60, 20).fiume(lambda y: 520 - (y - 2900) * .95 + 40 * math.sin(y / 90), 2900, 3560, 30).fiume(lambda y: -120 + (y - 5200) * .8 + 34 * math.sin(y / 80), 5200, 6000, 26).spiana(190, 4350, 330, 760, .55).componi()
    m.base(170, 4350, 660, 1, crateri=5); m.strada(lambda y: c(y) + 105 + 14 * math.sin(y / 150), 760, 7180)
    for y in (1200, 1290, 1380, 1480, 1590, 1700):                          # spiaggia dello sbarco
        x = next((u for u in range(-300, 400, 4) if m.leggi(m.d, u, y) > -3), 0); m.metti('barca_03_r090', x - 4, y, 1, True)
        for k in range(3): m.metti(['casse_01', 'casse_02', 'fusti_01', 'casse_03', 'tenda_01_r000'][(int(y) + k) % 5], x + 26 + k * 15, y + k * 9 - 8)
    m.piantagione(150, 1900, 230, 560); m.piantagione(140, 6350, 210, 460); m.villaggio(110, 2650, 8, 70, True, True); m.villaggio(60, 6900, 7, 60, False, True); m.molo(80, 3900, 'o', 5); m.relitto('relitto_nave_01_r045', -150, 5150); m.arenato(3560, 'r100', True); m.arenato(6560, 'r030'); m.relitto('relitto_chiatta_01_r000', -90, 1770)
    m.natura(.8, .5, .3, .05, 0, .5); return m

def salomone(M):
    """6. Salomone orientali: atolli sparsi nel mare del tramonto."""
    m = M(606, spiaggia=13, barriera=50, foresta=.45)
    m.isola(-250, 700, 60, 90, 20).atollo(160, 1500, 260, 330, -10, 7, 28).isola(-200, 2500, 110, 170, 15, 34).atollo(20, 4000, 420, 600, 12, 12, 36).isola(40, 3980, 40, 60, 0)
    m.isola(230, 5400, 130, 230, -20, 55).isola(-140, 5900, 50, 36, 10).atollo(-190, 6850, 230, 270, 0, 6, 28).componi()
    m.villaggio(-190, 2470, 8, 70, True, True); m.villaggio(220, 5330, 8, 75, False, True); m.molo(-160, 2560, 'e', 3, False); m.relitto('relitto_nave_01_r000', 120, 4300); m.naufragio('relitto_portaerei_01_r015', -30, 3040, ((-10, -28), (10, 44)), 2, 6); m.naufragio('relitto_nave_01_r120', 40, 6240, ((10, 0),), 1, 4); m.rottami(-60, 4860, 4, 80); m.rottami(90, 7700, 4, 80); m.relitto('relitto_aereo_02_r240', -90, 6800); m.natura(.8, .45, .3, .1); return m

def henderson(M):
    """7. Henderson Field: giungla fitta, pista di piastre d'acciaio piena di crateri, la cresta erbosa, il fiume."""
    m = M(707, spiaggia=9, barriera=44, foresta=.42, erba_alta=1.)
    m.terra(560, 7760, 55, 1., (sen(60, 800), 190)).fiume(sen(90, 430, .8, -170), 700, 7700, 34).spiana(70, 2650, 380, 1040, .85).spiana(90, 5600, 170, 620, .15).componi()
    m.base(60, 2650, 900, 1, 'steel', crateri=26); m.strada(sen(40, 560, 1.4, 60), 700, 2050); m.strada(sen(40, 560, 1.4, 60), 3300, 7600); m.strada(sen(46, 700, .3, 190), 3500, 7500, 'rail', 16)
    m.piantagione(200, 1300, 220, 460); m.piantagione(150, 4350, 200, 420); m.villaggio(-10, 6700, 9, 75, True); m.villaggio(120, 7200, 7, 60)
    for i in range(34): m.metti(['cratere_01', 'cratere_02', 'cratere_03', 'cratere_04', 'bruciato_01', 'bruciato_02'][i % 6], 90 + m.r.normal() * 60, 5600 + m.r.uniform(-300, 300), m.r.uniform(.8, 1.4), True, False)
    m.relitto('relitto_aereo_01_r120', 0, 3010, True); m.relitto('relitto_aereo_01_r240', 128, 2290, True); m.relitto('relitto_aereo_01_r000', 60, 5450); m.natura(.6, .7, .3, .1, 0, .8, .2, 0, .6); return m

def santacruz(M):
    """8. Santa Cruz: burrasca in mare aperto, il cono di un vulcano e secche spazzate dalle onde."""
    m = M(808, spiaggia=9, barriera=34, foresta=.40)
    m.isola(-230, 650, 46, 60, 0, 12).isola(150, 2150, 270, 330, 10, 165).isola(-260, 2700, 60, 44, 20, 14).atollo(-140, 4100, 260, 240, 0, 4, 22).isola(260, 4900, 90, 160, -15, 50)
    m.atollo(130, 6200, 330, 420, -12, 6, 26).isola(-300, 7200, 90, 130, 12, 40).componi()
    m.villaggio(40, 1880, 6, 55, False, True); m.relitto('relitto_nave_01_r045', -60, 4180, True); m.relitto('relitto_nave_01_r120', 60, 6560); m.naufragio('relitto_nave_01_r045', 60, 3260, ((0, 0),), 2, 5); m.naufragio('relitto_nave_01_r000', -70, 5380, ((0, 30),), 2, 5); m.rottami(40, 1250, 5, 90); m.rottami(-40, 7380, 5, 90); m.natura(.45, .5, .25, .5, .5); return m

def esperance(M):
    """9. Capo Speranza: notte di luna, la costa a sinistra con i fuochi dei villaggi, poi l'isola vulcanica di Savo."""
    m = M(909, spiaggia=12, barriera=46, foresta=.42); c = lambda y: -70 + 60 * np.sin(y / 540 + 2.) + 26 * np.sin(y / 230)
    m.costa(-1, c, 560, 4350, 95).isola(290, 1700, 60, 80, 10, 16).isola(90, 5750, 270, 330, -10, 140).isola(-280, 5100, 50, 70, 0, 12).atollo(-200, 7100, 200, 220, 0, 5, 24).componi()
    m.strada(lambda y: c(y) - 95 + 12 * math.sin(y / 140), 700, 4250); m.villaggio(-150, 1250, 9, 75, True, True); m.villaggio(-140, 2700, 9, 75, False, True); m.villaggio(-150, 3850, 7, 60, False, True); m.villaggio(-60, 5560, 6, 55, False, True); m.molo(-170, 2050, 'e', 5); m.piantagione(-200, 3250, 200, 360)
    m.relitto('relitto_nave_01_r120', 130, 2900, True, True); m.relitto('relitto_chiatta_01_r000', -20, 1900); m.arenato(1690, 'r100'); m.naufragio('relitto_nave_01_r045', 60, 4700, ((0, 0),), 2, 5); m.rottami(70, 3500, 4, 70); m.rottami(60, 6500, 4, 80); m.natura(.7, .5, .3, .2, .15); return m

def buna(M):
    """10. Buna-Gona: alba sul delta, paludi di mangrovie, prati di kunai, bunker e villaggi lungo la costa."""
    m = M(1010, spiaggia=7, barriera=40, foresta=.52, erba_alta=1., grana_foresta=128.); c = lambda y: 120 + 60 * np.sin(y / 700 + 1.)
    m.terra(560, 4300, 0).costa(-1, c, 4000, 7650, 0).fiume(sen(150, 480, .3, -30), 500, 4500, 44).fiume(lambda y: 60 + 130 * math.sin(y / 390 + 2.2), 1500, 4300, 24).fiume(lambda y: -420 + (y - 5300) * .9 + 50 * math.sin(y / 100), 5300, 6000, 34).spiana(-110, 4900, 300, 560, .5).componi()
    m.base(-110, 4900, 520, -1, 'coral', 'giappone', 14); r = m.lungo(0, -72)
    dritto = lambda f, x, y0, y1: (lambda y: f(y) + (x - f(y)) * float(np.interp(y, [y0 - 200, y0, y1, y1 + 200], [0, 1, 1, 0])))          # i ponti stanno su un tratto dritto
    m.strada(dritto(dritto(lambda y: r(y) + (sen(46, 640, 2.4, -150)(y) - r(y)) * min(max((y - 4000) / 600, 0), 1), -31, 3030, 3200), 0, 3800, 3950), 700, 7500, guado=12)
    m.strada(dritto(m.lungo(1, 70), 66, 2800, 3040), 1500, 4000, 'rail', 16, guado=12)
    m.villaggio(-60, 1250, 9, 80, True); m.villaggio(60, 2350, 8, 70); m.villaggio(20, 3500, 9, 75); m.villaggio(60, 5850, 9, 80, True, True); m.villaggio(30, 7050, 8, 70, False, True); m.piantagione(20, 6400, 190, 380); m.molo(60, 5650, 'e', 4)
    for i in range(12): x, y = m.r.uniform(-60, 110), 4400 + i * 250; m.metti(f"bunker_01_r{['000', '090', '180', '270'][i % 4]}", x, y, solido=True) if m.leggi(m.d, x, y) > 14 else None
    m.relitto('relitto_aereo_01_r240', -40, 4640, True); m.relitto('relitto_nave_01_r000', 260, 6600); m.natura(.65, .55, .35, 0, 0, 1., 1.); return m

def ironbottom(M):
    """11. Ironbottom Sound: notte di tempesta fra due coste, relitti in fiamme."""
    m = M(1111, spiaggia=10, barriera=38, foresta=.40)
    m.costa(-1, lambda y: -140 + 40 * np.sin(y / 420), 900, 3300, 90).isola(250, 1500, 70, 100, 0, 22).costa(1, lambda y: 120 + 50 * np.sin(y / 380 + 1), 4300, 6500, 110).isola(-230, 5000, 80, 120, 10, 30).isola(-60, 7300, 120, 90, 15, 46).componi()
    m.strada(lambda y: -240 + 40 * math.sin(y / 420), 1000, 3200); m.villaggio(-215, 1700, 7, 65, False, True); m.villaggio(215, 5300, 7, 65, True, True); m.molo(-230, 2500, 'e', 5); m.molo(230, 5900, 'o', 4)
    for n, x, y, f in (('relitto_nave_01_r045', 40, 700, 1), ('relitto_nave_01_r120', 90, 2250, 1), ('relitto_nave_01_r000', -30, 3750, 0), ('relitto_nave_01_r045', -90, 5650, 1), ('relitto_nave_01_r120', 110, 6950, 0)): m.relitto(n, x, y, True, bool(f))
    m.relitto('relitto_aereo_02_r120', 60, 4900); m.relitto('relitto_chiatta_01_r135', -90, 1500); m.arenato(4780, 'r100', True)
    for x, y in ((40, 700), (90, 2250), (-90, 5650)): m.metti('chiazza_olio_01', x + 34, y - 62, 2.2, True, False); m.rottami(x, y, 4)
    m.rottami(-60, 6300, 4, 80); m.natura(.6, .5, .25, .3, .35); return m

LIVELLI = {'coral_sea': corallo, 'port_moresby': moresby, 'midway': midway, 'aleutians': aleutine, 'guadalcanal': guadalcanal, 'eastern_solomons': salomone, 'henderson_field': henderson,
           'santa_cruz': santacruz, 'cape_esperance': esperance, 'buna_gona': buna, 'ironbottom_sound': ironbottom}

# --- i mondi dopo l'esplosione ---
# Mappe corte (4096 unita') e cucite: a fine giro la mappa si ripete specchiata e combacia. Attorno a y=0 tutto dev'essere uguale a destra e a
# sinistra: i fiumi ci passano a x=0. Il campo inquadra x da -70 a 290 nei giri pari e da -290 a 70 (specchiato) in quelli dispari.
GIRO = 4096
def giro(a, n, f=0.):
    """onda che si annulla alla giunzione: ampiezza a, n mezze onde per giro, piu' un'increspatura"""
    return lambda y: a * np.sin(y * np.pi * 2 * n / GIRO) + f * np.sin(y * np.pi * 2 * (n * 3 + 1) / GIRO)
def via(*p):
    """linea morbida per i punti (y, x); alla giunzione, x=0"""
    from scipy.interpolate import PchipInterpolator
    y, x = zip((-GIRO // 8, 0), (0, 0), *p, (GIRO, 0), (GIRO + GIRO // 8, 0)); f = PchipInterpolator(y, x); return lambda v: f(np.asarray(v, float)) if np.ndim(v) else float(f(v))
def _punti(m, n, passo, dove=lambda x, y: True, bordo=130):
    """punti sparsi distanti almeno `passo`, lontani dalla giunzione"""
    p = []
    for _ in range(n * 40):
        x, y = m.r.uniform(-330, 330), m.r.uniform(bordo, GIRO - bordo)
        if len(p) < n and dove(x, y) and all((x - a) ** 2 + (y - b) ** 2 > passo ** 2 for a, b in p): p.append((x, y))
    return p
def _luci(m, raggio, tipo, *nomi):
    """un alone di luce sotto ogni oggetto che brilla"""
    for n, x, y, sc, h, _ in m.oggetti:
        if n in m.indici(nomi) and sc > .62: m.luci.append((x, y, raggio * sc, tipo))

def vulcano(M):
    """12, bonus. Isola di fuoco: basalto nero, fiumi di lava, coni con il lago dentro, crateri che fumano."""
    m = M(1212, spiaggia=5, barriera=0, freddo=True, foresta=2., frastaglio=1.25, cucita=True)
    m.terra(-4096, 8192, 26).altopiano(14); m.fiume(giro(96, 2, 22), -48, 4144, 38).fiume(lambda y: 300 - (y - 900) * .50 + 50 * math.sin(y / 130), 900, 1560, 22).fiume(lambda y: -340 + (y - 2700) * .46 + 40 * math.sin(y / 110), 2700, 3300, 24)
    for x, y, r, h in ((186, 560, 74, 62), (-196, 1180, 92, 84), (196, 1960, 88, 78), (-180, 2560, 70, 58), (206, 3060, 96, 88), (-176, 3640, 78, 66)): m.cono(x, y, r, h)
    for x, y, r in ((-210, 420, 60), (70, 1560, 44), (-250, 1900, 70), (60, 2420, 40), (-60, 3080, 46), (120, 3700, 50)): m.cratere(x, y, r, .34, .42, .25)
    m.componi()
    for x, y in _punti(m, 34, 90, lambda x, y: m.leggi(m.d, x, y) > 16 and m.leggi(m.pend, x, y) < .35): m.metti(m.r.choice(['colonne_01', 'colonne_02', 'colonne_03', 'ossidiana_01', 'ossidiana_02', 'fumarola_01', 'bomba_01', 'bomba_02']), x, y, m.r.uniform(.85, 1.2), solido=True)
    piano = (m.d > 7) * (m.pend < .5); m.semina([f'basalto_0{i}' for i in range(1, 7)], piano * .16 + m.roc * .22, 30, (.8, 1.7), .7); m.semina(['arso_01', 'arso_02', 'arso_03'], piano * (m.n2 > .12) * .34, 34, (1.2, 1.7), .6)
    m.semina(['bomba_01', 'bomba_02'], piano * .06, 46, (.7, 1.1)); _luci(m, 44, 0, 'bomba_01', 'bomba_02', 'fumarola_01')
    for x, y, r, _, b in m.coni: m.fumi.append((x + 8, y + 8, 1.3, 1)); m.luci.append((x, y, r * 1.5, 0))
    return m

def tossica(M):
    """4. Baia tossica: isole marce in un mare verde che brilla, funghi giganti, bidoni e i primi tentacoli."""
    m = M(1404, spiaggia=12, barriera=40, foresta=.50, frastaglio=1.25, cucita=True)
    m.isola(-140, 520, 170, 270, 14, 26).isola(210, 1000, 140, 230, -18, 14).isola(-30, 1330, 74, 96, 10, 8).atollo(-190, 1760, 170, 220, 10, 7, 34).isola(190, 2110, 170, 280, -12, 34).isola(-140, 2580, 140, 190, 24, 12).isola(230, 2960, 130, 190, 0, 10).isola(-160, 3360, 190, 270, -20, 38).isola(140, 3700, 110, 130, 0, 8)
    for x, y, r in ((-150, 470, 30), (190, 2130, 36), (-180, 3280, 42), (215, 960, 30), (-140, 2560, 28), (225, 2980, 26)): m.lago(x, y, r, r * 1.3)
    m.componi(); _fungaia(m, .9, .7); terra = m.d > 14
    for x, y in ((-120, 640), (190, 2230), (-150, 3420)): [m.metti(n, x + m.r.uniform(-60, 60), y + m.r.uniform(-60, 60), 1, solido=True) for n in ('capanna_01_r045', 'capanna_02_r135', 'capanna_03', 'fusti_01', 'fusti_02', 'fusti_01')]
    m.semina(['fusti_01', 'fusti_02'], terra * .07, 40, (1., 1.4)); _tentacoli(m, 12)
    m.relitto('relitto_trasporto_01_r030', -10, 2880, True); m.relitto('relitto_chiatta_01_r135', 60, 1720); m.relitto('relitto_nave_01_r120', 30, 370, True); m.relitto('relitto_aereo_01_r120', 200, 2010); m.rottami(40, 440, 4); return m
def _fungaia(m, funghi, alberi):
    """la natura mutata: funghi giganti, rovi, pustole, cristalli, palme di un altro colore"""
    d = m.d; riva = ss(6, 12, d) * ss(46, 26, d); dentro = ss(12, 26, d) * (1 - .7 * m.roc)
    for x, y in _punti(m, int(46 * funghi), 74, lambda x, y: m.leggi(d, x, y) > 13): m.metti(m.r.choice(['fungo_01', 'fungo_02', 'fungo_03', 'fungo_04']), x, y, m.r.uniform(.75, 1.25), solido=True)
    m.semina(['rovo_01', 'rovo_02'], dentro * .14, 58, (.8, 1.2), .6); m.semina(['bulbi_01', 'bulbi_02'], dentro * .16 + riva * .10, 44, (.7, 1.2), .7); m.semina(['cristallo_tox_01', 'cristallo_tox_02'], m.roc * .22 + riva * .12, 40, (.7, 1.2), .7)
    m.semina([f'mutapalma_0{i}' for i in range(1, 5)], riva * .55 * alberi, 22, (1., 1.4), .35); m.semina([f'mutalbero_0{i}' for i in range(1, 5)], dentro * .30 * alberi * (1 - .7 * m.fo), 32, (.8, 1.2), .7); m.semina(['secco_01', 'secco_02', 'secco_03'], dentro * .10, 32, (1., 1.4), .6)
    m.semina(['fungo_02', 'cristallo_tox_01'], dentro * .16, 28, (.32, .5), .8); _luci(m, 40, 0, 'fungo_01', 'fungo_02', 'fungo_03', 'fungo_04', 'bulbi_01'); _luci(m, 36, 2, 'cristallo_tox_01', 'cristallo_tox_02')
def _tentacoli(m, n, nomi=('tentacolo_01', 'tentacolo_02', 'tentacolo_03')):
    for x, y in _punti(m, n, 190, lambda x, y: m.leggi(m.d, x, y) < -26): m.metti(m.r.choice(nomi), x, y, m.r.uniform(.9, 1.4))
def giunglamut(M):
    """5. Giungla mutante: un fiume largo e luminoso in mezzo a una foresta viola. Il convoglio lo risale tutto."""
    m = M(1505, spiaggia=6, barriera=30, foresta=.36, frastaglio=1.1, cucita=True, grana_foresta=256.)
    f = via((420, -44), (900, -30), (1500, 52), (2200, 96), (2900, 70), (3500, 92), (3850, 40)); m.terra(-4096, 8192, 40, valle=(f, 120)).fiume(f, -64, 4160, 120).fiume(f, 3420, 4400, 205).fiume(f, -300, 960, 205)                 # piu' largo dove passa il convoglio: i siluri vogliono acqua
    for x, y, r in ((230, 700, 40), (-210, 1500, 48), (220, 2350, 44), (-230, 3100, 40)): m.lago(x, y, r, r * 1.4)
    m.fiume(lambda y: 330 - (y - 1250) * .62, 1250, 1720, 26).fiume(lambda y: -330 + (y - 2650) * .60, 2650, 3150, 26).componi(); _fungaia(m, 1.25, .8); _tentacoli(m, 5, ('tentacolo_01', 'tentacolo_02'))
    m.relitto('relitto_aereo_02_r000', 170, 1950, True); m.relitto('relitto_aereo_01_r120', -170, 3420); return m
def flottamorta(M):
    """6. Flotta morta: mare scuro con correnti rosa, relitti fusi con il corallo, tentacoli ovunque, pochi scogli."""
    m = M(1606, spiaggia=7, barriera=40, foresta=.7, frastaglio=1.4, cucita=True); m.isola(-210, 700, 60, 80, 10, 14).isola(220, 1500, 56, 90, -20, 16).isola(-230, 2350, 70, 100, 0, 20).isola(200, 3250, 60, 76, 30, 12).isola(-60, 3700, 34, 40).componi()
    d = m.d; m.semina(['corallone_01', 'corallone_02'], ss(-60, -12, d) * ss(4, -4, d) * .6, 44, (.8, 1.5), .7); m.semina(['cristallo_tox_01', 'bulbi_01', 'rovo_02', 'secco_01'], ss(6, 16, d) * .35, 34, (.7, 1.1), .7); m.semina([f'scoglio_0{i}' for i in range(1, 5)], ss(-44, -12, d) * ss(3, -5, d) * .30, 36, (.8, 1.5), .7)
    navi = ['relitto_nave_01_r000', 'relitto_nave_01_r045', 'relitto_nave_01_r120', 'relitto_trasporto_01_r030', 'relitto_trasporto_01_r100', 'relitto_chiatta_01_r000', 'relitto_chiatta_01_r135']
    for i, (x, y) in enumerate(_punti(m, 22, 170, lambda x, y: m.leggi(d, x, y) < -60)):
        m.relitto(navi[i % 7], x, y, i % 4 != 0, i % 5 == 0); m.rottami(x, y, 3)
        for k in range(4): a = m.r.uniform(0, 6.28); m.metti(m.r.choice(['corallone_01', 'corallone_02', 'bulbi_02', 'cristallo_tox_02']), x + math.cos(a) * 46, y + math.sin(a) * 60, m.r.uniform(.6, 1.1), m=.5)
    _tentacoli(m, 16); _luci(m, 50, 2, 'corallone_01', 'corallone_02'); _luci(m, 34, 0, 'bulbi_01', 'bulbi_02'); return m
def ghiacciaio(M):
    """13, bonus. Banchisa spaccata, montagne di neve, una base abbandonata e qualcosa di enorme gelato nel ghiaccio."""
    m = M(1713, spiaggia=3, barriera=0, freddo=True, foresta=2., frastaglio=.9, cucita=True); m.lastre(178., 9., .90)
    for x, y, a, b, r, h in ((-250, 620, 130, 260, 8, 120), (270, 1500, 120, 300, -10, 130), (-260, 2380, 130, 250, 12, 125), (260, 3300, 130, 280, -6, 135)): m.isola(x, y, a, b, r, h)
    m.spiana(60, 2080, 250, 220).componi(); d = m.d
    m.metti('cupola_01', 60, 2100, 1, True, solido=True); m.metti('parabola_01', 128, 2030, 1, True, solido=True); [m.metti(n, 60 + u, 2080 + v, 1, solido=True) for n, u, v in (('serbatoio_02', -64, -40), ('serbatoio_02', -84, -40), ('casse_01', -30, -66), ('casse_02', 10, -74), ('antenna_01', 80, 60), ('casse_01', 40, 86))]; m.luci += [(60, 2100, 90, 1), (60, 2160, 50, 1), (110, 2070, 50, 1)]
    m.semina(['cristallo_ice_01', 'cristallo_ice_02'], ss(6, 16, d) * (m.n2 > .05) * .22, 52, (.7, 1.3), .7); m.semina(['seracco_01', 'seracco_02'], ss(8, 20, d) * ss(3, 14, m.H) * .30 + (d < -8) * .10, 56, (.7, 1.3), .8); m.semina([f'roccia_neve_0{i}' for i in range(1, 5)], ss(10, 30, m.H) * .30, 34, (1., 1.9), .7)
    for x, y in ((150, 560), (-60, 1180), (130, 2620), (-40, 3520), (190, 3880)): m.metti(m.r.choice(['gelato_01', 'gelato_03', 'gelato_02']), x, y, m.r.uniform(1.2, 1.7), True)
    m.relitto('relitto_aereo_01_r240', -20, 1600); _luci(m, 40, 0, 'cristallo_ice_01'); return m

DEPOSITO = ((70, 2308), (248, 2426), (70, 2560), (70, 2720), (248, 2898))          # gli edifici da difendere, li disegna il gioco: vedi `sites` in data/stages/stage_07.tres
def rottamaio(M):
    """7. Deserto dei rottami: dune arancioni, montagne di ferraglia, tralicci abbattuti, il deposito da difendere (y 2300-2900)."""
    m = M(1807, spiaggia=9, barriera=0, freddo=True, foresta=2., frastaglio=1.1, cucita=True); m.terra(-4096, 8192, 34, valle=(lambda y: 60 + 0 * y, 150)).altopiano(3)
    for x, y, r in ((-240, 900, 60), (250, 1700, 46), (-250, 3350, 66)): m.lago(x, y, r, r * 1.5)
    m.spiana(120, 2600, 420, 760, .55).componi(); m.dirt = np.maximum(m.dirt, ss(.08, .30, m.n2 + .3 * m.n1) * .8 * (m.d > 8))
    m.strada(via((260, 30), (900, 52), (1500, 24), (2200, 14), (3000, 14), (3500, 46), (3850, 28)), 0, 4096, larg=26, aspetto='asphalt'); m.strada(via((220, -46), (1200, -34), (2000, -46), (3100, -46), (3880, -38)), 300, 3820, 'rail', 16)
    for x, y in DEPOSITO: m.occupa(x, y, 60, 60)
    for x, y, n in ((160, 2370, 'palazzo_04'), (150, 2490, 'server_02'), (176, 2640, 'ciminiera_01'), (160, 2810, 'palazzo_02'), (-150, 2400, 'palazzo_05'), (-170, 2760, 'ciminiera_01')): m.metti(n, x, y, 1, True, solido=True)
    for i in range(22): m.metti(m.r.choice(['serbatoio_01', 'serbatoio_02', 'fusti_01', 'fusti_03', 'casse_02', 'rottami_02', 'auto_01', 'auto_02']), 160 + m.r.uniform(-150, 140), m.r.uniform(2280, 2920), 1.1, solido=True)
    _ferraglia(m, 74, .34, misura=(1.05, 1.75)); m.semina([f'roccia_rossa_0{i}' for i in range(1, 6)], ss(8, 26, m.H) * .22 + m.roc * .3, 34, (1., 2.), .7); m.semina(['secco_01', 'secco_02', 'secco_03'], (m.d > 8) * .05, 40, (1., 1.4), .6); return m
def _ferraglia(m, n, minuta, misura=(.85, 1.3), grandi=('rottami_01', 'rottami_02', 'rottami_03', 'ingranaggio_01', 'ingranaggio_02', 'traliccio_01', 'traliccio_02')):
    for x, y in _punti(m, n // 8, 300, lambda x, y: m.leggi(m.d, x, y) > 14 and m.leggi(m.pend, x, y) < .4): m.metti(m.r.choice(['relitto_aereo_01_r000', 'relitto_aereo_02_r120']), x, y, 1.1, solido=True)
    for x, y in _punti(m, n, 84, lambda x, y: m.leggi(m.d, x, y) > 14 and m.leggi(m.pend, x, y) < .4): m.metti(m.r.choice(grandi), x, y, m.r.uniform(*misura), solido=True)
    m.semina(['auto_01', 'auto_02', 'auto_03', 'rottami_02', 'fusti_03', 'bruciato_01'], (m.d > 8) * (m.pend < .5) * minuta * ss(-.15, .25, m.n2), 40, (.8, 1.1), .8); [m.fumi.append((x, y, .8, i % 2)) for i, (x, y) in enumerate(_punti(m, 7, 420, lambda x, y: m.leggi(m.d, x, y) > 14))]
def citta(M):
    """8. Citta' in rovina: isolati, strade ad angolo retto, palazzi sventrati, incendi; un canale nero la taglia."""
    m = M(1908, spiaggia=4, barriera=0, freddo=True, foresta=2., frastaglio=.35, cucita=True); m.terra(-4096, 8192, 0).componi(); m.H[:] = np.maximum(m.H * .25, .5); m.nx *= .3; m.ny *= .3; m.roc[:] = 0; m.pend *= .3
    m.dirt[:] = ss(-.02, .28, m.n2 * .8 + m.n1 * .5) * .9; vie = (-300, -150, 0, 150, 300); traverse = np.arange(128, GIRO, 256)
    for y in traverse: m.striscia('street', [(-505, float(y)), (505, float(y))], 26, 'asphalt')
    for x in vie: m.striscia('road', [(float(x), float(y)) for y in np.arange(-24, GIRO + 25, 64)], 26, 'asphalt')
    P = ['palazzo_01', 'palazzo_02', 'palazzo_03', 'palazzo_04', 'palazzo_05']
    for a, b in zip(vie[:-1], vie[1:]):
        for y in np.arange(0, GIRO, 256):
            cx, cy = (a + b) / 2, y + 0.; k = m.r.random()
            if y == 0: continue
            if k < .12: m.metti('rottami_03', cx, cy + 20, 1, solido=True); m.metti('ingranaggio_01', cx + 20, cy - 60, solido=True); continue
            if k < .22: [m.metti(m.r.choice(['secco_01', 'secco_02', 'secco_03']), cx + m.r.uniform(-50, 50), cy + m.r.uniform(-90, 90), m.r.uniform(1., 1.5)) for _ in range(14)]; continue
            for v in (-66, 4, 72): m.metti(m.r.choice(P), cx + m.r.uniform(-14, 14), cy + v + m.r.uniform(-6, 6), 1, solido=True) or m.metti('palazzo_03', cx, cy + v, 1, solido=True)
    for x in vie:
        for y in np.arange(40, GIRO - 40, 46):
            if m.r.random() < .42: m.metti(m.r.choice(['auto_01', 'auto_02', 'auto_03']), x + m.r.choice([-5, 5]), y + m.r.uniform(-12, 12), 1, True)
    m.semina(['rottami_02', 'bruciato_01', 'bruciato_02', 'fusti_03', 'casse_02'], (m.d > 0) * .10, 44, (.8, 1.1), .7); m.metti('ciminiera_01', 75, 900, 1, True); m.metti('ciminiera_01', -75, 2900, 1, True); m.metti('torre_macchina_01', 75, 1790, 1.2, True); m.metti('torre_macchina_01', -75, 3580, 1.2, True); m.metti('torre_macchina_01', 225, 2820, 1.2, True)
    for i, (x, y) in enumerate(_punti(m, 18, 210)): m.fumi.append((x, y, 1., 1)); m.luci.append((x, y, 80, 0))
    _luci(m, 70, 2, 'torre_macchina_01'); return m
def nucleom(M):
    """9. Nucleo delle macchine: piattaforme d'acciaio su un mare nero percorso da corrente rossa."""
    m = M(2009, spiaggia=0., barriera=0, freddo=True, foresta=2., frastaglio=.0, cucita=True, fondale=40.); P = [(0, 0, 300, 420)]
    P += [(-190, 640, 210, 330), (190, 760, 170, 250), (30, 1130, 260, 180), (220, 1480, 200, 380), (-200, 1440, 180, 260), (-30, 1850, 330, 240), (-230, 2230, 170, 260), (190, 2300, 230, 360), (-40, 2660, 190, 200), (-220, 2960, 220, 320), (190, 2930, 200, 300), (20, 3330, 320, 220), (230, 3650, 160, 240), (-200, 3640, 200, 300)]
    for x, y, w, h in P: m.piastra(x, y, w, h)
    for x, y, w, h in ((-60, 640, 120, 30), (110, 700, 60, 26), (110, 1350, 40, 200), (-100, 1290, 50, 170), (60, 2060, 60, 200), (-130, 2050, 50, 150), (60, 2560, 60, 40), (90, 3130, 40, 190), (-90, 3140, 60, 170), (130, 3480, 50, 130), (-100, 3480, 40, 140), (20, 3900, 60, 420)): m.piastra(x, y, w, h, 5)
    m.componi(); m.H[:] = np.where(m.d > 0, 9., 0); m.nx[:] = 0; m.ny[:] = 0; m.pend[:] = 0; m.roc[:] = 0; m.dirt[:] = 0; m.ao[:] = 1; m.om[:] = ombra(m.H, CELLA, *SOLE, 40)
    N = {'nucleo_01': 0, 'server_01': 1, 'server_02': 1, 'server_03': 1, 'nucleo_02': 1, 'torre_macchina_01': 1}
    for i, (x, y, w, h) in enumerate(P[1:]):
        m.metti('nucleo_01' if i % 3 == 2 else 'nucleo_02', x, y, 1, True, solido=True); bordo = lambda k, l: m.r.uniform(-l / 2 + 26, l / 2 - 26)
        for _ in range(26): m.metti(m.r.choice(['server_01', 'server_02', 'server_03', 'server_02', 'torre_macchina_01', 'serbatoio_02', 'antenna_01', 'casse_02']), x + bordo(0, w), y + bordo(1, h), 1, m=1.04, solido=True) if w > 60 else None
    m.oggetti = [o for o in m.oggetti if m.leggi(m.d, o[1], o[2]) > 8]; _luci(m, 120, 0, 'nucleo_01'); _luci(m, 80, 1, 'nucleo_02'); _luci(m, 60, 2, 'torre_macchina_01'); _luci(m, 50, 0, 'server_01', 'server_03'); return m
def luna(M):
    """14, bonus. Luna: crateri di ogni misura, polvere grigia, ombre nette, una base e le tracce di chi e' arrivato prima."""
    m = M(2114, spiaggia=0., barriera=0, freddo=True, foresta=2., frastaglio=1., cucita=True); m.terra(-4096, 8192, 30, valle=(lambda y: 0 * y + 30, 170)).altopiano(26)
    for x, y, r in ((-190, 560, 170), (210, 1210, 130), (-120, 1960, 210), (230, 2640, 150), (-210, 3300, 180), (150, 3760, 90)): m.cratere(x, y, r, .30, .30, .35)
    for x, y in _punti(m, 70, 70): m.cratere(x, y, min(62, 9 + 9 / max(m.r.uniform(), .15)), .38, .40, .1)
    m.componi()
    m.metti('cupola_01', 110, 1700, 1, True, solido=True); [m.metti(n, x, y, 1, True, solido=True) for n, x, y in (('pannelli_01', 210, 1750), ('pannelli_01', 214, 1716), ('parabola_01', 60, 1610), ('serbatoio_02', 170, 1640), ('serbatoio_02', 184, 1640), ('casse_02', 130, 1640), ('lander_01', 20, 900), ('lander_01', -60, 2760), ('pannelli_02', 30, 2700), ('antenna_01', 70, 1760), ('lander_01', 180, 3350), ('parabola_01', -30, 3650), ('pannelli_01', 60, 3690))]
    m.luci += [(110, 1700, 90, 1), (178, 1745, 40, 1), (20, 900, 40, 1), (180, 3350, 40, 1)]; q = (m.pend < .5); m.semina(['masso_luna_01', 'masso_luna_02', 'masso_luna_03'], q * .10 + (m.pend > .28) * .12, 34, (.6, 1.5), .7)
    for x, y in ((-190, 560), (210, 1210), (230, 2640), (-210, 3300)): [m.metti(m.r.choice(['cristallo_al_03', 'cristallo_al_01', 'cristallo_al_02']), x + m.r.uniform(-50, 50), y + m.r.uniform(-50, 50), m.r.uniform(.7, 1.3)) for _ in range(7)]
    _luci(m, 54, 0, 'cristallo_al_01', 'cristallo_al_02'); _luci(m, 54, 2, 'cristallo_al_03'); return m

def costaaliena(M):
    """10. Costa aliena: terra viva viola e azzurra, un fiume di luce, guglie, fiori carnosi, portali. Cinque edifici da difendere."""
    m = M(2210, spiaggia=9, barriera=0, freddo=True, foresta=2., frastaglio=1.2, cucita=True); m.terra(-4096, 8192, 36, valle=(lambda y: 40 + 0 * y, 150)).altopiano(3).fiume(giro(56, 1, 20), -48, 4144, 46).fiume(lambda y: 330 - (y - 1500) * .55, 1500, 2080, 24).spiana(-160, 770, 260, 480, .5)
    for x, y, r in ((210, 600, 44), (-240, 2050, 56), (240, 3300, 50)): m.lago(x, y, r, r * 1.35)
    m.componi(); m.dirt = np.maximum(m.dirt, ss(.05, .30, m.n2) * .8 * (m.d > 8))
    for x, y in ((-98, 606), (-220, 674), (-180, 774), (-98, 854), (-220, 934)): m.occupa(x, y, 60, 60)           # gli edifici da difendere, al secondo giro: `sites` di stage_10.tres
    _alieno(m, 44, 1.); return m
def _alieno(m, n, denso):
    d = m.d; dentro = ss(8, 20, d) * (m.pend < .45)
    for i, (x, y) in enumerate(_punti(m, 7, 460, lambda x, y: m.leggi(d, x, y) > 44, 200)): m.metti(('portale_01', 'alveare_01', 'corno_03')[i % 3], x, y, 1.1, True, solido=True)
    for x, y in _punti(m, n, 84, lambda x, y: m.leggi(d, x, y) > 16): m.metti(m.r.choice(['corno_01', 'corno_02', 'fiore_01', 'fiore_02', 'fiore_03', 'alveare_02', 'uova_01', 'uova_02', 'cristallo_al_01', 'cristallo_al_03']), x, y, m.r.uniform(.8, 1.25), solido=True)
    m.semina(['fiore_01', 'fiore_02', 'uova_01', 'cristallo_al_02', 'corno_02'], dentro * .16 * denso, 42, (.45, .85), .8); m.semina([f'roccia_viola_0{i}' for i in range(1, 6)], m.roc * .4 + dentro * .06, 32, (.9, 1.7), .7)
    _luci(m, 90, 1, 'portale_01'); _luci(m, 70, 0, 'alveare_01', 'uova_02', 'fiore_03'); _luci(m, 50, 2, 'cristallo_al_03', 'uova_01', 'alveare_02', 'fiore_01'); _luci(m, 50, 0, 'cristallo_al_01', 'cristallo_al_02')
def alveare(M):
    """11. Mondo alveare: mare viola percorso da una rete di luce, isole vive coperte di celle. Il centro resta libero per il convoglio."""
    m = M(2311, spiaggia=8, barriera=0, freddo=True, foresta=2., frastaglio=1.3, cucita=True)
    for i, y in enumerate(range(330, 3900, 400)): s = 1 if i % 2 else -1; m.isola(s * 235, y, 105, 150, 12 * s, 18).isola(-s * 262, y + 180, 70, 90, -10 * s, 8)
    m.componi(); d = m.d; m.dirt = np.maximum(m.dirt, ss(.0, .25, m.n2) * .8 * (d > 8)); _alieno(m, 38, 1.6)
    for x, y in _punti(m, 12, 200, lambda x, y: m.leggi(d, x, y) < -34 and abs(x) > 120): m.metti(m.r.choice(['corno_02', 'corno_03', 'alveare_02']), x, y, m.r.uniform(.9, 1.2), solido=False)
    return m
def spazio(M):
    """15, bonus. Spazio profondo: niente terra. Asteroidi, relitti di stazioni; stelle, nebulosa e pianeta li disegna lo shader."""
    m = M(2415, spiaggia=0., barriera=0, freddo=True, foresta=2., cucita=True); m.componi(); m.prof[:] = 40
    for i, (x, y) in enumerate(_punti(m, 40, 150)): m.metti(f"asteroide_0{(1, 2, 4, 5, 3, 2, 1, 7, 6, 4)[i % 10]}", x, y, m.r.uniform(.8, 1.2))
    m.semina(['asteroide_04', 'asteroide_06', 'asteroide_06'], ss(-.05, .3, m.n2) * .5 + .04, 40, (.4, 1.1), .8); m.metti('stazione_01', 60, 1250, 1.2, True); m.metti('stazione_02', -90, 3050, 1.2, True); [m.metti(m.r.choice(['cometa_01', 'cometa_03']), x, y, m.r.uniform(.6, 1.)) for x, y in _punti(m, 8, 300)]
    _luci(m, 90, 1, 'stazione_01'); _luci(m, 70, 0, 'asteroide_05', 'cometa_01'); _luci(m, 90, 2, 'asteroide_03', 'cometa_03'); return m

def _fossato(m, x, y, a, b, largo):
    """fossato rettangolare ad angoli smussati attorno a un cortile: semilati a, b alla mezzeria dell'acqua"""
    u, v = np.abs(m.X - x), np.abs(dy(m.Y, y)); qx, qy = u - (a - 24), v - (b - 24); d = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - 24
    m.F = np.minimum(m.F, (np.abs(d) - largo / 2 + m.n1 * 2).astype(np.float32))
def _castello(m, x, y, a, b, torre, saloni):
    """un recinto: mura sul bordo del fossato, torri agli angoli, porta a sud col ponte rosso, torre maestra in fondo al cortile.
    a, b = semilati delle mura; il fossato sta 42 unita' fuori."""
    for s in (-1, 1):                                                            # le mura, a tratti, con il varco della porta a sud
        for u in np.arange(-a + 34, a - 30, 66): m.metti('mura_01', x + u, y + b, 1, True) if s > 0 or abs(u) > 52 else None
        for v in np.arange(-b + 34, b - 30, 66): m.metti('mura_02', x + s * a, y + v, 1, True)
    m.metti('porta_01', x, y - b, 1, True, solido=True); m.metti('ponterosso_02', x, y - b - 46, 1.05, True); m.metti('porta_01', x, y + b, .85, True, solido=True)
    for sx in (-1, 1):
        for sy in (-1, 1): m.metti('yagura_01', x + sx * a, y + sy * b, 1, True, solido=True)
    m.metti(torre, x, y + b * .30, 1, True, solido=True)
    for n, u, v in saloni: m.metti(n, x + u, y + v, 1, True, solido=True)
    for u in (-34, 34):
        for v in np.arange(-b + 56, -b * .16, 44): m.metti('lanterna_01', x + u, y + v, 1, True)
    for u in (-a + 34, a - 34):                                                  # il giardino lungo le mura
        for v in np.arange(-b + 56, b - 40, 50):
            m.metti(m.r.choice(['sakura_01', 'sakura_02', 'sakura_03', 'pino_02', 'pino_03', 'sakura_01']), x + u + m.r.uniform(-7, 7), y + v + m.r.uniform(-10, 10), m.r.uniform(.8, 1.05))
def _borgo(m, x0, x1, y0, y1):
    """le case del paese in fila lungo le vie, con qualche albero negli orti"""
    for k, y in enumerate(np.arange(y0, y1, 70)):
        for x in np.arange(x0 + (k % 2) * 24, x1, 56):
            q = m.r.random(); u, v = x + m.r.uniform(-10, 10), y + m.r.uniform(-12, 12)
            if q < .66: m.metti(m.r.choice(['minka_01', 'minka_02', 'minka_03', 'minka_04', 'minka_01', 'minka_04']), u, v, m.r.uniform(.92, 1.1), solido=True)
            elif q < .86: m.metti(m.r.choice(['sakura_02', 'pino_03', 'sakura_03', 'pino_02']), u, v, m.r.uniform(.7, .95))
def castello(M):
    """26. Il castello: fossati, mura bianche su pietra, torri a piu' tetti, ponti rossi, borgo, giardini e ciliegi fra colline di pini.
    Il campo inquadra x da -70 a 290 (specchiato nei giri dispari): i recinti stanno li'."""
    m = M(2626, spiaggia=4, barriera=0, freddo=True, foresta=.56, frastaglio=.45, cucita=True, grana_foresta=256.)
    m.terra(-4096, 8192, 46, valle=(lambda y: 70 + 0 * y, 260))
    _fossato(m, 96, 960, 176, 396, 46); _fossato(m, 92, 2930, 166, 330, 44)
    for x, y, r, ry in ((-20, 1930, 62, 90), (200, 2140, 74, 100), (10, 2330, 46, 60), (-260, 3600, 60, 90)): m.lago(x, y, r, ry)
    m.componi()
    # sgombro: niente bosco dentro i recinti, nel borgo e nei giardini
    for x, y, w, h in ((96, 960, 480, 900), (92, 2930, 440, 760), (60, 2140, 520, 620), (60, 260, 560, 380), (40, 3660, 480, 460)):
        t = ss(40, -10, np.maximum(np.abs(m.X - x + m.n1 * 30) - w / 2, np.abs(dy(m.Y, y) + m.n2 * 30) - h / 2)); m.fo *= 1 - t
    for x, y, w, h in ((96, 960, 260, 660), (92, 2930, 240, 540)):
        t = ss(10, -10, np.maximum(np.abs(m.X - x) - w / 2, np.abs(dy(m.Y, y)) - h / 2)); m.dirt = np.maximum(m.dirt, t * (.62 + .2 * m.n1) * (m.d > 4))
    via_ = via((250, 96), (560, 96), (1340, 96), (1750, 84), (2150, 92), (2500, 92), (3350, 92), (3720, 40))
    for y0, y1 in ((0, 500), (1420, 2560), (3290, 4096)):                          # la via si ferma ai ponti dei castelli
        m.striscia('road', [(float(via_(y)), float(y)) for y in np.arange(y0, y1 + 1, 32)], 30)
    _castello(m, 96, 960, 130, 350, 'tenshu_01', (('goten_01', -54, -60), ('goten_03', 62, -130), ('goten_02', -58, 16), ('goten_03', 66, 40), ('goten_01', -52, -176), ('minka_04', 66, -240), ('minka_01', -58, -250), ('santuario_01', 56, 270)))
    _castello(m, 92, 2930, 122, 286, 'tenshu_02', (('goten_03', -58, -60), ('goten_01', 46, -110), ('santuario_01', 58, 0), ('goten_02', -50, -180), ('minka_03', 52, -200)))
    for v in (400, 470, 540): m.metti('torii_01', 96, v, 1, True)
    _borgo(m, -200, 40, 110, 380); _borgo(m, 160, 330, 110, 380); _borgo(m, -200, 40, 3400, 3900); _borgo(m, 150, 320, 3720, 3960)
    for y in (232, 3586): m.striscia('road', [(float(x), float(y)) for x in np.arange(-220, 345, 40)], 18)
    m.metti('pagoda_01', -40, 2120, 1, True, solido=True); m.metti('santuario_01', 200, 1780, 1, True, solido=True); m.metti('torii_01', 200, 1700, .9, True)
    m.metti('pagoda_01', 210, 3490, .9, True, solido=True); m.metti('santuario_01', -30, 2540, 1, True, solido=True); m.metti('torii_01', -30, 2462, .9, True)
    m.metti('ponterosso_01', 200, 2140, 1.55, True); m.metti('ponterosso_01', -20, 1930, 1.3, True)
    for x, y in ((150, 2030), (252, 2250), (-70, 2000), (48, 2380), (-60, 2290), (146, 2380), (30, 1880), (-240, 3520)): m.metti(m.r.choice(['sasso_01', 'sasso_02']), x, y, m.r.uniform(.8, 1.3))
    d = m.d; asciutto = (d > 7) * (1 - .9 * np.clip(m.dirt * 1.6, 0, 1))
    riva = asciutto * ss(34, 16, d); colli = asciutto * ss(8, 40, m.H)
    m.semina(['sakura_01', 'sakura_02', 'sakura_03'], riva * .62, 40, (.8, 1.15), .6)
    for x, y in ((150, 440), (44, 440), (150, 520), (44, 520), (150, 600), (44, 600), (30, 1500), (168, 1500), (30, 2680), (160, 2680)):
        m.metti(m.r.choice(['sakura_01', 'sakura_03']), x, y, m.r.uniform(.9, 1.15), True)
    for x, y in ((14, 820), (176, 790), (18, 700), (172, 1080), (30, 1200), (160, 2800), (20, 3010), (154, 3060)):
        m.metti(m.r.choice(['pino_02', 'pino_03', 'sakura_02']), x, y, m.r.uniform(.8, 1.0))
    m.semina(['pino_01', 'pino_02', 'pino_03'], colli * .55 + m.roc * .3, 30, (.8, 1.25), .6)
    m.semina(['pino_01', 'pino_02', 'pino_03', 'pino_03', 'sakura_02'], asciutto * (m.n2 > .02) * .30, 36, (.75, 1.05), .75)
    m.semina(['sasso_02'], asciutto * .03, 44, (.7, 1.1))
    return m

MONDI = {'volcano': vulcano, 'toxic_bay': tossica, 'mutant_jungle': giunglamut, 'dead_fleet': flottamorta, 'glacier': ghiacciaio, 'scrap_desert': rottamaio, 'ruined_city': citta, 'machine_core': nucleom, 'moon': luna,
         'alien_shore': costaaliena, 'hive_world': alveare, 'deep_space': spazio, 'castle': castello}
LIVELLI |= MONDI
CORTI = set(MONDI)                       # mappa lunga la meta'
# quale atlante di oggetti usa ogni mondo (assets/environments/props/<nome>, vedi MONDI in atlas.py); chi manca usa quello del Pacifico
ATLANTI = {'volcano': 'pacific_bonus', 'toxic_bay': 'mutation', 'mutant_jungle': 'mutation', 'dead_fleet': 'mutation', 'glacier': 'mutation_bonus', 'scrap_desert': 'machines', 'ruined_city': 'machines', 'machine_core': 'machines',
           'moon': 'machines_bonus', 'alien_shore': 'invasion', 'hive_world': 'invasion', 'deep_space': 'invasion_bonus', 'castle': 'japan'}
