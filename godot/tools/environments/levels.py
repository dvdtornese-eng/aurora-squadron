"""Ricette degli undici teatri. Ogni funzione descrive un viaggio lungo 8192 unita': apertura, luoghi riconoscibili, respiro in mare."""
import math, numpy as np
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
def vulcano(M):
    """12, bonus. Dentro il vulcano: basalto nero, fiumi e laghi di lava, crateri che fumano. Mappa corta: 4096 unita'."""
    m = M(1212, spiaggia=5, barriera=0, freddo=True, foresta=2., frastaglio=1.25)
    m.terra(-4096, 8192, 34).altopiano(16)
    m.fiume(lambda y: -30 + 110 * math.sin(y * 2 * math.pi / 4096 * 2 + .4), -48, 4144, 42).fiume(lambda y: 300 - (y - 900) * .50 + 50 * math.sin(y / 130), 900, 1560, 24).fiume(lambda y: -340 + (y - 2700) * .46 + 40 * math.sin(y / 110), 2700, 3300, 26)
    for x, y, r in ((150, 520, 66), (-190, 1330, 84), (170, 2060, 74), (-150, 3560, 70)): m.lago(x, y, r, r * 1.25)
    for x, y, r in ((-190, 640, 96), (205, 1420, 104), (-200, 2330, 100), (190, 2900, 92), (150, 3700, 60), (-70, 1880, 40)): m.cratere(x, y, r, .34, .42, .25)
    m.componi(); return m

LIVELLI |= {'volcano': vulcano}
CORTI = {'volcano', 'glacier', 'moon', 'deep_space'}      # quadri bonus: mappa lunga la meta'
# quale atlante di oggetti usa ogni mondo (assets/environments/props/<nome>); chi manca usa quello del Pacifico
ATLANTI = {'volcano': 'pacific_bonus'}
