"""Ambiente: cicli (motori, vento, mare, giungla, pioggia, fuoco), passaggi, picchiate, tuoni, sirena."""
import numpy as np
from scipy.ndimage import uniform_filter1d
from lib import *
import lib

F = 'Fighters/'


def evento(n):
    lib._evento[0] = n


def livella(x, finestra=0.6, quanto=0.8):
    """Toglie le ondulazioni lente di volume (nastro, aerei che si avvicinano) senza pompare."""
    e = np.sqrt(uniform_filter1d(x ** 2, n_(finestra)) + 1e-12)
    return x * (np.median(e) / e) ** quanto


def anello(x, L, X=1.0, cerca=0.4):
    """Ciclo senza giunzione: l'inizio è una sfumatura incrociata tra l'attacco e la prosecuzione della fine.
    La lunghezza viene scelta (entro `cerca` secondi) dove le due onde si somigliano di più, e la legge dei
    guadagni tiene conto della correlazione: potenza costante sia per rumore sia per motori."""
    X = n_(X)
    L0 = n_(L)
    W = n_(0.25)
    testa = x[:W] - x[:W].mean()
    zona = x[L0:L0 + n_(cerca) + W]
    from scipy.signal import fftconvolve
    cc = fftconvolve(zona, testa[::-1], 'valid')
    en = np.sqrt(np.convolve(zona ** 2, np.ones(W), 'valid') * np.sum(testa ** 2)) + 1e-12
    Lc = L0 + int(np.argmax(cc / en)) if cerca else L0
    assert len(x) >= Lc + X, ('sorgente corto', len(x) / SR, L)
    s0, s1 = x[:X], x[Lc:Lc + X]
    c = float(np.clip(np.dot(s0, s1) / (np.linalg.norm(s0) * np.linalg.norm(s1) + 1e-12), 0, 1))
    th = np.linspace(0, np.pi / 2, X)
    gi, go = np.sin(th), np.cos(th)
    out = x[:Lc].copy()
    out[:X] = (gi * s0 + go * s1) / np.sqrt(1 + 2 * gi * go * c)
    return out


def scrivi_ciclo(nome, x, bersaglio):
    """Sonorità (integrata, i cicli sono stazionari) e limitatore calcolato in modo circolare."""
    x = x - x.mean(0)
    g = bersaglio - sonorita_integrata(x)
    n = len(x)
    bordo = n_(0.5)
    for _ in range(4):
        y = x * 10 ** (g / 20)
        lungo = np.concatenate([y[-bordo:], y, y[:bordo]])
        y = limita(lungo, -1.6, rilascio=0.08)[bordo:bordo + n]
        g += bersaglio - sonorita_integrata(y)
    y = y - y.mean(0)
    r = rng('dither', nome)
    q = np.clip(np.round(y * 32767 + r.random(y.shape) - r.random(y.shape)), -32767, 32767).astype(np.int16)
    in_ogg(nome, q / 32768)


def tratto(k, da, a, pulisci=0.9):
    return pezzo(k, da, a - da, pulisci, attacco=False)


def motori():
    evento('motore_giocatore_ciclo')
    # TBF Avenger: un radiale vero, regime fisso
    x = tratto(F + 'G04-14', 2.3, 12.1, 1.0)
    x = livella(x, 0.5, 0.85)
    x = filtro(x, 'hp', 48, 3)
    # Cupo e basso: l'altoparlante di un telefono non rende i bassi e di un motore aspro resta solo un ronzio da motosega.
    # Niente saturazione, poco fra 400 e 1000 Hz, niente sopra; il controllo è in tests/audio/controlla_motore.py.
    x = eq(eq(x, 180, 2.0, 0.8), 650, -5.0, 0.7)
    x = filtro(x, 'lp', 800, 3)
    x = norm(x)
    scrivi_ciclo('motore_giocatore_ciclo', anello(x, 8.1, 1.1), -31)

    evento('motore_bimotore_ciclo')
    # due motori appena scordati: il battimento tipico del bimotore
    a = livella(tratto('2_Engine/G06-12', 12.0, 26.0, 1.0), 0.8, 0.8)
    b = intona(livella(tratto('2_Engine/G06-12', 21.0, 35.5, 1.0), 0.8, 0.8), 0.12)
    n = min(len(a), len(b))
    x = norm(a[:n]) + 0.32 * norm(b[:n])
    x = filtro(x, 'hp', 45, 3)
    x = eq(eq(x, 420, 3.0, 0.7), 1500, 2.5, 0.8)
    x = np.tanh(2.0 * norm(x)) / np.tanh(2.0)
    scrivi_ciclo('motore_bimotore_ciclo', anello(x, 9.6, 1.2), -27)

    evento('motore_nemici_ciclo')
    a = livella(tratto(F + 'G04-22-WWII', 8.0, 22.0, 1.0), 1.0, 0.75)
    b = intona(livella(tratto(F + 'G04-13', 12.0, 27.0, 1.0), 1.0, 0.75), -1.3)
    c = intona(livella(tratto(F + 'G04-22a', 10.0, 25.0, 1.0), 1.0, 0.75), 0.9)
    n = min(len(a), len(b), len(c))
    x = norm(a[:n]) + 0.6 * norm(b[:n]) + 0.5 * norm(c[:n])
    x = eq(filtro(filtro(x, 'hp', 55, 3), 'lp', 3800, 2), 380, 2.0, 0.8)
    scrivi_ciclo('motore_nemici_ciclo', anello(norm(x), 9.5, 1.4), -30)


def vento():
    evento('vento_ciclo')
    x = tratto('SSE_Library_WIND/Steady wind', 0.4, 15.6, 0.6)
    x = livella(x, 1.5, 0.4)
    x = filtro(x, 'hp', 70, 2)
    s = anello(norm(x), 9.5, 1.6, 0.05)
    r = rng('vento')
    # aria ad alta quota sintetica sopra il nastro, con raffiche lente (periodo pari al ciclo)
    n = len(s)
    tv = np.arange(n) / n
    X = np.fft.rfft(r.standard_normal((n, 2)), axis=0)
    f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 20)[:, None]
    X *= (f / 1000) ** -0.35 / (1 + (400 / f) ** 4) / (1 + (f / 7000) ** 4)
    aria = np.fft.irfft(X, n, axis=0)
    raffica = 0.75 + 0.25 * np.stack([np.sin(2 * np.pi * (2 * tv + 0.1)), np.sin(2 * np.pi * (3 * tv + 0.55))], 1)
    aria = aria / aria.std() * raffica
    st = np.stack([s, np.roll(s, n // 2)], 1)
    scrivi_ciclo('vento_ciclo', st / s.std() + 0.45 * aria, -30)


def mare():
    evento('mare_ciclo')
    x = filtro(tratto('WATER/loopable', 10.5, 27.5, 0.5), 'hp', 55, 2)
    x = livella(x, 2.5, 0.35)
    s = anello(norm(x), 10.8, 2.3, 0.05)
    n = len(s)
    y = tratto('WATER/Medium surf on a flat', 3.0, 20.0, 0.5)
    y = livella(filtro(y, 'hp', 90, 2), 2.5, 0.35)
    d = anello(norm(y), n / SR, 2.5, 0.0)[:n]
    st = np.stack([s / s.std() + 0.55 * d / d.std(), np.roll(s, n // 3) / s.std() + 0.55 * np.roll(d, n // 2) / d.std()], 1)
    scrivi_ciclo('mare_ciclo', st, -30)


def giungla():
    evento('giungla_ciclo')
    can = []
    for k, da, semi in (('AMBIENCE/Jungle background 1', 4.0, 0), ('AMBIENCE/Jungle background 2', 8.0, 0)):
        x = tratto(k, da, da + 13.0, 0.7)
        x = livella(filtro(x, 'hp', 160, 2), 1.5, 0.3)
        can.append(anello(norm(x), 9.0, 1.5, 0.0))
    a, b = can
    n = min(len(a), len(b))
    a, b = a[:n] / a[:n].std(), b[:n] / b[:n].std()
    st = np.stack([a + 0.35 * b, b + 0.35 * a], 1)
    scrivi_ciclo('giungla_ciclo', st, -30)


def pioggia():
    evento('pioggia_ciclo')
    can = []
    for da in (1.0, 12.0):
        x = tratto('RAIN/Rain on a flat roof', da, da + 11.0, 0.5)
        x = filtro(x, 'hp', 350, 2)
        can.append(anello(norm(livella(x, 1.0, 0.5)), 8.0, 1.3, 0.0))
    a, b = can
    n = min(len(a), len(b))
    st = np.stack([a[:n] / a[:n].std(), b[:n] / b[:n].std()], 1)
    # scroscio largo, sintetico, sopra la registrazione
    r = rng('pioggia')
    X = np.fft.rfft(r.standard_normal((n, 2)), axis=0)
    f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 20)[:, None]
    X *= (f / 2000) ** -0.15 / (1 + (900 / f) ** 3) / (1 + (f / 9000) ** 4)
    fr = np.fft.irfft(X, n, axis=0)
    gocce = np.zeros((n, 2))
    for c in (0, 1):
        for _ in range(int(n / SR * 90)):
            p = int(r.integers(n))
            L = int(r.integers(40, 180))
            fq = r.uniform(900, 4200)
            g = np.sin(2 * np.pi * fq * np.arange(L) / SR) * np.exp(-np.arange(L) / (L / 4)) * r.uniform(0.1, 1) ** 2
            gocce[(p + np.arange(L)) % n, c] += g
    st = st + 0.5 * fr / fr.std() + 0.45 * gocce / gocce.std()
    scrivi_ciclo('pioggia_ciclo', st, -30)


def fuoco():
    evento('fuoco_ciclo')
    x = tratto('FIRE/Heavy fire crackle', 0.3, 10.8, 0.6)
    y = tratto('FIRE/cornfield', 4.0, 15.0, 0.8)
    n = min(len(x), len(y))
    z = norm(x[:n]) + 0.55 * filtro(norm(y[:n]), 'hp', 900, 2)
    z = filtro(z, 'hp', 60, 2)
    scrivi_ciclo('fuoco_ciclo', anello(norm(z), 8.6, 1.2, 0.0), -30)


def soffio(r, dur, tc, largo, f_lo=350, f_hi=2600):
    """Spostamento d'aria al passaggio: la banda sale avvicinandosi e scende allontanandosi."""
    n = n_(dur)
    x = rumore(dur, r)
    out = np.zeros(n)
    B = 1024
    for a in range(0, n, B // 4):
        t = a / SR
        vic = np.exp(-((t - tc) / (largo * 1.3)) ** 2)
        f = f_lo + (f_hi - f_lo) * vic * (1.0 if t < tc else 0.6)
        seg = x[a:a + B]
        out[a:a + len(seg)] += filtro(seg, 'bp', [f * 0.6, f * 1.7], 1) * np.hanning(len(seg) + 2)[1:-1]
    return out * np.exp(-((np.arange(n) / SR - tc) / largo) ** 2)


def passaggio():
    evento('passaggio_aereo')
    #     sorgente, centro nel nastro, durata, istante del sorpasso, ampiezza Doppler
    V = [(F + 'G04-21', 14.25, 2.5, 1.10, 0.09), (F + 'G04-20', 9.05, 2.3, 1.00, 0.06), (F + 'G04-15', 11.70, 2.6, 1.20, 0.05),
         (F + 'G04-03', 36.00, 2.4, 1.00, 0.10), (F + 'G04-20', 52.10, 2.2, 0.95, 0.07), (F + 'G04-28', 7.25, 2.5, 1.15, 0.08)]
    for i, (k, centro, dur, tc, dop) in enumerate(V, 1):
        r = rng('passa', i)
        n = n_(dur)
        tv = np.arange(n) / SR
        vel = 1.0 - dop * np.tanh((tv - tc) / 0.22) + [0.0, 0.05, -0.05, 0.03, -0.03, 0.02][i - 1]
        campioni = np.cumsum(vel)
        prima = campioni[n_(tc)] / SR
        sorg = tratto(k, centro - prima - 0.02, centro - prima + dur * 1.25, 1.0)
        y = leggi_a(sorg, vel)
        y = livella(y, 0.3, 0.6)
        arco = 0.07 + 0.93 / (1 + ((tv - tc) / 0.38) ** 2)
        y = y * arco
        # man mano che si allontana si fa cupo
        cupo = filtro(y, 'lp', 1400, 2)
        m = np.clip((tv - tc - 0.2) / 0.8, 0, 1)
        y = y * (1 - m) + cupo * m
        y = mix(dur, (y, 0), (soffio(r, dur, tc, 0.22 + 0.02 * i), -9))
        y = sfuma(satura(eq(y, 450, 2.0, 0.8), 1.4), 0.12, 0.5)
        y = porta_a(filtro(y, 'hp', 55, 2), -20, rilascio=0.12)
        scrivi(f'passaggio_aereo_{i}', sfuma(y, 0.02, 0.2))


def picchiata():
    evento('picchiata_nemico')
    V = [(F + 'G04-16', 15.6, 0, 560, 1500, 2.8), (F + 'G04-17', 2.9, -1, 420, 1250, 3.0), (F + 'G04-12', 14.0, 3, 700, 1700, 2.6)]
    for i, (k, da, semi, f0, f1, dur) in enumerate(V, 1):
        r = rng('picchiata', i)
        n = n_(dur)
        tv = np.arange(n) / SR
        tp = dur - 0.55
        u = np.clip(tv / tp, 0, 1)
        sorg = intona(livella(tratto(k, da, da + dur * 1.6, 1.0), 0.4, 0.7), semi)
        vel = 0.9 + 0.35 * u ** 1.6 - 0.4 * np.clip((tv - tp) / 0.4, 0, 1)
        mot = leggi_a(sorg, vel)
        sal = 0.12 + 0.88 * u ** 1.8
        sal *= np.clip((dur - tv) / 0.5, 0, 1) ** 1.5
        mot *= sal
        f = (f0 + (f1 - f0) * u ** 1.5) * (1 - 0.3 * np.clip((tv - tp) / 0.45, 0, 1))
        fase = 2 * np.pi * np.cumsum(f * (1 + 0.008 * np.sin(2 * np.pi * (27 + 3 * i) * tv) + 0.004 * filtro(rumore(dur, r), 'lp', 20)[:n] * 8)) / SR
        urlo = sum(np.sin(h * fase) / h ** 1.3 for h in (1, 2, 3, 4))
        urlo *= (1 + 0.3 * np.sin(2 * np.pi * (31 + 4 * i) * tv)) * sal * u ** 0.5
        aria = soffio(r, dur, tp, 0.6, 500, 3200)
        y = mix(dur, (mot, 0), (urlo, [-9, -11, -10][i - 1]), (aria, -8))
        y = sfuma(satura(y, 1.5), 0.08, 0.3)
        y = porta_a(filtro(y, 'hp', 80, 2), -20, rilascio=0.12)
        scrivi(f'picchiata_nemico_{i}', sfuma(y, 0.02, 0.15))


def tuono():
    evento('tuono')
    V = [('WEATHER/Castle', 0.23, 0.0, 4.3), ('WEATHER/claps; variation edit', 10.37, -1.0, 4.0),
         ('GOLD_TAPE_46/G46-10', 1.95, 0.5, 4.4), ('GOLD_TAPE_46/G46-06', 55.85, -1.5, 4.6)]
    for i, (k, t, semi, dur) in enumerate(V, 1):
        r = rng('tuono', i)
        x = intona(pezzo(k, t, dur * 1.2, 0.9), semi)[:n_(dur)]
        x = norm(x) * np.exp(-np.maximum(0, np.arange(len(x)) / SR - 1.2) / (1.3 + 0.1 * i))
        # schiocco del fulmine: raffica irregolare di strappi
        cr = np.zeros(n_(0.45))
        q = 0.0
        while q < 0.3:
            tr = transiente(r, 900 + r.uniform(0, 900), 8000, r.uniform(0.006, 0.025), 0.12)
            p = n_(q)
            m = min(len(tr), len(cr) - p)
            cr[p:p + m] += tr[:m] * np.exp(-q / 0.12) * r.uniform(0.4, 1)
            q += r.uniform(0.012, 0.055)
        rimb = filtro(rumore_colore(n_(dur), -6, r), 'lp', 300, 2)
        onda = np.clip(1 + 30 * filtro(rumore(dur, r), 'lp', 4, 2)[:len(rimb)], 0.15, 2.2)
        rimb *= onda * env_exp(dur, 1.5, 0.15)
        y = mix(dur, (x, 0), (cr, [-7, -12, -9, -8][i - 1]), (rimb, -12, 0.08), (sub(1.4, 80, 34, 0.15, 0.4, (1, 0.6, 0.3), 2.5), -10, 0.03))
        y = sfuma(comprimi(satura(y, 1.5), -16, 2.5, 8, 250), 0.002, 1.4)
        y = porta_a(telefono(filtro(y, 'hp', 36, 2)), -18, rilascio=0.2)
        scrivi(f'tuono_{i}', sfuma(y, 0, 0.6))


def sirena():
    evento('sirena_allarme')
    # la sirena "uuup uuup" delle navi da guerra: due richiami
    k = 'BOATS/danger whistle'
    a = tratto(k, 2.92, 4.42, 1.1)
    b = tratto(k, 5.66, 7.45, 1.1)
    X = n_(0.08)
    a = sfuma(a, 0.02, 0.08)
    b = sfuma(b, 0.08, 0.45)
    y = np.zeros(len(a) + len(b) - X)
    y[:len(a)] += a
    y[len(a) - X:] += b
    y = riverbero(norm(y), 0.45, 0.6, 0.14, 0.0)[:n_(3.0)]
    y = np.pad(y, (0, max(0, n_(3.0) - len(y))))
    y = sfuma(comprimi(eq(y, 500, 2.0, 0.8), -12, 2.5, 5, 120), 0.005, 0.25)
    y = porta_a(filtro(y, 'hp', 140, 2), -18)
    scrivi('sirena_allarme_1', sfuma(y, 0, 0.15))


def tutto():
    for f in (motori, vento, mare, giungla, pioggia, fuoco, passaggio, picchiata, tuono, sirena):
        f()


if __name__ == '__main__':
    tutto()
