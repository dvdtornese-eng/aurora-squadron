"""Strumenti comuni per gli effetti di Aurora Squadron: sorgenti, pulizia, sintesi, dinamica, misure, scrittura."""
import os
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
PROGETTO=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../..'))  # radice del progetto Godot
import os, json, glob, zlib, subprocess
import numpy as np, soundfile as sf
from scipy import signal
import pedalboard as pb

SR = 44100
SRC = LAVORO+'/src/usc'
OUT = PROGETTO+'/assets/audio/effetti'
usati = {}   # file sorgente -> insieme degli eventi che lo usano (per CREDITI.md)
_evento = ['?']
tratti = []   # (evento, sorgente, inizio, durata): per il controllo delle voci


# ---------------------------------------------------------------- sorgenti
def trova(chiave):
    """Percorso dell'unico sorgente il cui nome contiene `chiave` (formato: 'raccolta/parte del nome')."""
    racc, nome = chiave.split('/', 1)
    tutti = sorted(glob.glob(f'{SRC}/*{racc}*/*'))
    ok = [p for p in tutti if nome.lower() in os.path.basename(p).lower()]
    if len(ok) > 1:
        esatti = [p for p in ok if os.path.basename(p).lower().replace('_cs_usc', '').replace('_chs_usc', '').split('__')[-1] == nome.lower() + '.wav']
        ok = esatti or ok
    if len(ok) != 1:
        raise ValueError(f'{chiave}: {len(ok)} file {[os.path.basename(p) for p in ok]}')
    return ok[0]


_cache = {}


def carica(chiave):
    p = trova(chiave)
    usati.setdefault(p, set()).add(_evento[0])
    if p not in _cache:
        x, sr = sf.read(p, dtype='float32', always_2d=True)
        x = x.mean(1).astype(np.float64)
        x = signal.resample_poly(x, 147, 160) if sr == 48000 else (x if sr == SR else signal.resample_poly(x, SR, sr))
        x = x - x.mean()
        x = filtro(x, 'hp', 32, 4)
        if len(_cache) > 12:
            _cache.pop(next(iter(_cache)))
        _cache[p] = x
    return _cache[p]


def fondo_di(x, n=2048):
    """Spettro del rumore di fondo: mediana dei quadri più quieti (esclusi quelli digitalmente vuoti)."""
    f, t, Z = signal.stft(x, SR, nperseg=n, noverlap=n * 3 // 4)
    M = np.abs(Z)
    e = (M ** 2).sum(0)
    vivi = np.where(e > 1e-10)[0]
    quieti = vivi[np.argsort(e[vivi])][:max(8, len(vivi) // 20)]
    return np.median(M[:, quieti], axis=1)


def denoise(x, fondo, forza=1.2, minimo_db=-14, n=2048):
    """Riduzione leggera del fruscio: guadagno alla Wiener, lisciato in tempo e frequenza, mai sotto `minimo_db`."""
    f, t, Z = signal.stft(x, SR, nperseg=n, noverlap=n * 3 // 4)
    P = np.abs(Z) ** 2
    N = (fondo[:, None] * forza) ** 2
    G = np.clip((P - N) / (P + 1e-20), 0, 1)
    from scipy.ndimage import uniform_filter
    G = uniform_filter(G, size=(5, 5))
    gmin = 10 ** (minimo_db / 20)
    G = gmin + (1 - gmin) * G
    _, y = signal.istft(Z * G, SR, nperseg=n, noverlap=n * 3 // 4)
    y = y[:len(x)]
    return np.pad(y, (0, len(x) - len(y)))


def pezzo(chiave, inizio, durata, pulisci=1.1, attacco=True):
    """Estrae un pezzo dal sorgente, ripulito. Con attacco=True parte 1 ms prima del primo fronte netto."""
    x = carica(chiave)
    tratti.append((_evento[0], chiave, round(float(inizio), 2), round(float(durata), 2)))
    a = max(0, int((inizio - 0.25) * SR))
    b = min(len(x), int((inizio + durata + 0.4) * SR))
    s = x[a:b].copy()
    if pulisci:
        if 'fondo' not in _cache:
            _cache['fondo'] = {}
        if chiave not in _cache['fondo']:
            _cache['fondo'][chiave] = fondo_di(x[:SR * 120])
        s = denoise(s, _cache['fondo'][chiave], pulisci)
    i0 = int(inizio * SR) - a
    if attacco:
        i0 = fronte(s, max(0, i0 - int(0.03 * SR)), i0 + int(0.25 * SR))
    return s[i0:i0 + int(durata * SR)].copy()


def fronte(s, a, b, soglia=0.2):
    """Indice (1 ms prima) del primo campione che supera `soglia` volte il picco del tratto."""
    t = np.abs(s[a:b])
    if len(t) == 0:
        return a
    i = a + int(np.argmax(t > soglia * t.max()))
    return max(0, i - int(0.001 * SR))


def attacchi(chiave, min_dist=0.07, soglia_db=8, sotto_picco=24):
    """Istanti dei colpi: salti di energia (finestra 3 ms) rispetto ai 40 ms precedenti."""
    x = carica(chiave)
    h = int(SR * 0.003)
    n = len(x) // h
    db = 10 * np.log10(np.mean(x[:n * h].reshape(n, h) ** 2, axis=1) + 1e-12)
    top = np.percentile(db, 99.8)
    out, ultimo = [], -1e9
    for i in range(14, n):
        if db[i] > top - sotto_picco and db[i] - np.mean(db[i - 14:i - 1]) > soglia_db and (i - ultimo) * 0.003 > min_dist:
            j = i + int(np.argmax(db[i:i + 10]))
            out.append((i * 0.003, float(db[j])))
            ultimo = i
    return out


# ---------------------------------------------------------------- sintesi ed elaborazione
def rng(*chiave):
    return np.random.default_rng(zlib.crc32(repr(chiave).encode()) + 1942)


def n_(s):
    return int(round(s * SR))


def t_(dur):
    return np.arange(n_(dur)) / SR


def filtro(x, tipo, f, ordine=2):
    tipo = {'hp': 'highpass', 'lp': 'lowpass', 'bp': 'bandpass', 'bs': 'bandstop'}[tipo]
    sos = signal.butter(ordine, f, tipo, fs=SR, output='sos')
    return signal.sosfilt(sos, x, axis=0)


def eq(x, f, db, q=1.0):
    """Campana parametrica."""
    A = 10 ** (db / 40)
    w = 2 * np.pi * f / SR
    al = np.sin(w) / (2 * q)
    b = [1 + al * A, -2 * np.cos(w), 1 - al * A]
    a = [1 + al / A, -2 * np.cos(w), 1 - al / A]
    return signal.lfilter(np.array(b) / a[0], np.array(a) / a[0], x, axis=0)


def rumore(dur, r):
    return r.standard_normal(n_(dur))


def rumore_colore(n, pend, r):
    """Rumore con pendenza spettrale (pend in dB/ottava)."""
    X = np.fft.rfft(r.standard_normal(n))
    f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 20.0)
    X *= (f / 1000.0) ** (pend / 6.02)
    y = np.fft.irfft(X, n)
    return y / (np.std(y) + 1e-12)


def env_exp(dur, tau, attacco=0.0005):
    t = t_(dur)
    return np.minimum(1, t / max(attacco, 1 / SR)) * np.exp(-t / tau)


def sfuma(x, entra=0.0, esce=0.02):
    x = x.copy()
    a, b = n_(entra), min(len(x), n_(esce))
    if a:
        k = np.sin(np.linspace(0, np.pi / 2, a)) ** 2
        x[:a] *= k if x.ndim == 1 else k[:, None]
    if b:
        k = np.cos(np.linspace(0, np.pi / 2, b)) ** 2
        x[-b:] *= k if x.ndim == 1 else k[:, None]
    return x


def norm(x, picco=1.0):
    return x * (picco / (np.abs(x).max() + 1e-12))


def mix(dur, *strati):
    """Somma di strati: (segnale, guadagno_db, ritardo_s). Ogni strato è normalizzato a picco 1 prima del guadagno."""
    out = np.zeros(n_(dur))
    for st in strati:
        x, db = st[0], st[1]
        d = n_(st[2]) if len(st) > 2 else 0
        m = min(len(x), len(out) - d)
        if m > 0:
            out[d:d + m] += norm(x)[:m] * 10 ** (db / 20)
    return out


def transiente(r, f_lo=2000, f_hi=11000, tau=0.004, dur=0.05):
    """Schiocco nitido: rumore in banda con inviluppo brevissimo."""
    x = filtro(rumore(dur, r), 'bp', [f_lo, min(f_hi, 20000)], 2) * env_exp(dur, tau, 0.0002)
    return norm(x)


def sub(dur, f0, f1, tau_f, tau_a, armoniche=(1.0, 0.0, 0.0), spinta=2.0, attacco=0.002):
    """Colpo grave con intonazione in discesa; le armoniche e la saturazione lo fanno sentire sul telefono."""
    t = t_(dur)
    f = f1 + (f0 - f1) * np.exp(-t / tau_f)
    fase = 2 * np.pi * np.cumsum(f) / SR
    y = sum(a * np.sin((k + 1) * fase) for k, a in enumerate(armoniche))
    y = np.tanh(spinta * y) / np.tanh(spinta)
    y *= env_exp(dur, tau_a, attacco)
    return norm(filtro(y, 'lp', 900, 2))


def satura(x, drive=2.0, asim=0.0):
    x = norm(x)
    y = np.tanh(drive * (x + asim)) - np.tanh(drive * asim)
    return norm(y)


def comprimi(x, soglia=-18, rapporto=3, att=3, ril=80):
    x = norm(x)
    c = pb.Compressor(threshold_db=soglia, ratio=rapporto, attack_ms=att, release_ms=ril)
    y = c(x.astype(np.float32), SR, reset=True)
    return norm(np.asarray(y, dtype=np.float64))


def riverbero(x, stanza=0.6, smorza=0.5, bagnato=0.2, coda=0.6, asciutto=1.0):
    x = np.pad(x, (0, n_(coda)))
    rv = pb.Reverb(room_size=stanza, damping=smorza, wet_level=1.0, dry_level=0.0, width=0.0)
    w = np.asarray(rv(x.astype(np.float32), SR, reset=True), dtype=np.float64)
    w = filtro(w, 'hp', 90)
    return asciutto * x + bagnato * w * (np.abs(x).max() / (np.abs(w).max() + 1e-12))


def intona(x, semitoni):
    """Cambio d'intonazione per ricampionamento (cambia anche la durata, come un nastro)."""
    k = 2 ** (semitoni / 12)
    n = int(len(x) / k)
    return np.interp(np.arange(n) * k, np.arange(len(x)), x)


def leggi_a(x, velocita):
    """Lettura a velocità variabile (per Doppler e picchiate): `velocita` è un vettore per campione d'uscita."""
    pos = np.cumsum(velocita)
    return np.interp(pos, np.arange(len(x)), x)


def grani(dur, sorgenti, r, quanti, t0=0.0, tau=0.5, lung=(0.02, 0.12), semi=(-5, 5)):
    """Coda di detriti: frammenti brevi presi dai sorgenti, sparsi nel tempo e sempre più radi e deboli."""
    out = np.zeros(n_(dur))
    for _ in range(quanti):
        s = sorgenti[r.integers(len(sorgenti))]
        L = n_(r.uniform(*lung))
        if len(s) <= L + 10:
            continue
        # tra alcuni candidati tiene quello con più energia, per non pescare il silenzio
        cand = [r.integers(len(s) - L) for _ in range(6)]
        i = max(cand, key=lambda j: float(np.sum(s[j:j + L] ** 2)))
        g = norm(intona(s[i:i + L], r.uniform(*semi)))
        g = sfuma(g, 0.002, len(g) / SR * 0.7)
        q = t0 + r.exponential(tau)
        p = n_(q)
        m = min(len(g), len(out) - p)
        if m > 0:
            out[p:p + m] += g[:m] * np.exp(-(q - t0) / (tau * 1.5)) * r.uniform(0.3, 1.0)
    return out


def quota_grave(x, f=200):
    S = np.abs(np.fft.rfft(x)) ** 2
    return float(S[np.fft.rfftfreq(len(x), 1 / SR) < f].sum() / (S.sum() + 1e-20))


def telefono(x, massimo=0.45):
    """Se troppa energia sta sotto 200 Hz, aggiunge armoniche del grave in 200-800 Hz e alleggerisce il fondo."""
    x = norm(x)
    for _ in range(3):
        if quota_grave(x) <= massimo:
            break
        basso = filtro(x, 'lp', 190, 4)
        arm = np.tanh(5 * basso / (np.abs(basso).max() + 1e-12) + 0.6)
        arm = filtro(arm - np.tanh(0.6), 'bp', [230, 850], 2)
        arm *= np.abs(basso).max() / (np.abs(arm).max() + 1e-12)
        leggero = x - 0.3 * filtro(x, 'lp', 150, 2)
        x = norm(eq(leggero, 420, 2.5, 0.7) + 0.4 * arm)
    return x


def bande_db(x, centri=(100, 200, 400, 800, 1600, 3200, 6400)):
    S = np.abs(np.fft.rfft(x, max(len(x), 1 << 15))) ** 2
    f = np.fft.rfftfreq(max(len(x), 1 << 15), 1 / SR)
    b = np.array([S[(f >= c / 1.414) & (f < c * 1.414)].sum() for c in centri])
    b = 10 * np.log10(b / b.sum() + 1e-9)
    return b


def uniforma(lista, forza=0.65, massimo=8.0):
    """Avvicina il colore delle varianti alla media (equalizzatori a fase minima: l'attacco resta netto)."""
    centri = (100, 200, 400, 800, 1600, 3200, 6400)
    media = np.mean([bande_db(x) for x in lista], axis=0)
    out = []
    for x in lista:
        for passo in (forza, forza * 0.5):
            d = np.clip(passo * (media - bande_db(x)), -massimo, massimo)
            for c, g in zip(centri, d):
                x = eq(x, c, g, 1.2)
        out.append(x)
    return out


# ---------------------------------------------------------------- misure
def _k_weight(x):
    # filtri K di ITU-R BS.1770 ricalcolati a 44,1 kHz
    def shelf():
        f0, G, Q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
        K = np.tan(np.pi * f0 / SR); Vh = 10 ** (G / 20); Vb = Vh ** 0.4996667741545416
        a0 = 1 + K / Q + K * K
        return [(Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0], [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]

    def passaalto():
        f0, Q = 38.13547087602444, 0.5003270373238773
        K = np.tan(np.pi * f0 / SR); a0 = 1 + K / Q + K * K
        return [1.0, -2.0, 1.0], [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]
    for b, a in (shelf(), passaalto()):
        x = signal.lfilter(b, a, x, axis=0)
    return x


def sonorita(x):
    """LUFS massimo su finestra di 0,4 s (momentaneo). Sotto 0,4 s: RMS della finestra di 100 ms più forte."""
    x2 = x if x.ndim == 2 else x[:, None]
    corto = len(x2) < n_(0.4)
    if corto:
        y = x2
    else:
        y = _k_weight(x2)
    p = np.sum(y ** 2, axis=1) if not corto else np.mean(y ** 2, axis=1)
    w = n_(0.1 if corto else 0.4)
    if len(p) < w:
        p = np.pad(p, (0, w - len(p)))
    c = np.concatenate([[0], np.cumsum(p)])
    m = np.max(c[w:] - c[:-w]) / w
    return (0 if corto else -0.691) + 10 * np.log10(m + 1e-20)


def sonorita_integrata(x):
    """LUFS integrato senza soglia (per i cicli, che sono stazionari)."""
    x2 = x if x.ndim == 2 else x[:, None]
    y = _k_weight(x2)
    return -0.691 + 10 * np.log10(np.mean(np.sum(y ** 2, axis=1)) + 1e-20)


def picco_vero(x):
    return 20 * np.log10(np.abs(signal.resample_poly(x, 4, 1, axis=0)).max() + 1e-12)


# ---------------------------------------------------------------- dinamica finale
def limita(x, tetto_db=-1.4, anticipo=0.002, rilascio=0.06):
    """Limitatore con anticipo: non introduce ritardo e non taglia a squadra."""
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    tetto = 10 ** (tetto_db / 20)
    a = np.abs(x) if x.ndim == 1 else np.abs(x).max(1)
    su = np.abs(signal.resample_poly(a if x.ndim == 1 else x, 4, 1, axis=0))
    if su.ndim == 2:
        su = su.max(1)
    a = np.maximum(a, su[:len(a) * 4].reshape(len(a), 4).max(1))
    g = np.minimum(1.0, tetto / (a + 1e-12))
    w = n_(anticipo) | 1
    g = minimum_filter1d(g, 2 * w + 1)
    k = np.exp(-1 / (rilascio * SR))
    out = np.empty_like(g)
    v = 1.0
    for i, gi in enumerate(g):
        v = gi if gi < v else gi + (v - gi) * k
        out[i] = v
    out = uniform_filter1d(out, w)
    return x * (out if x.ndim == 1 else out[:, None])


def porta_a(x, bersaglio, misura=sonorita, rilascio=0.06, tetto=-1.4):
    """Guadagno + limitatore fino a raggiungere la sonorità voluta."""
    x = x - x.mean(0)
    g = bersaglio - misura(x)
    for _ in range(8):
        y = limita(x * 10 ** (g / 20), tetto, rilascio=rilascio)
        err = bersaglio - misura(y)
        if abs(err) < 0.25:
            break
        g += err * 1.3
    return y


LUNGO = 0.6  # secondi: da qui in su conviene l'Ogg, sotto pesa di più la sua intestazione


def scrivi(nome, x, r=None):
    """WAV 16 bit con dither triangolare; i cicli e i suoni lunghi diventano Ogg, che sul web pesano un terzo."""
    os.makedirs(OUT, exist_ok=True)
    r = r or rng('dither', nome)
    x = x - x.mean(0)
    x = sfuma(x, 0, 0.004)
    d = (r.random(x.shape) - r.random(x.shape)) / 32768.0
    q = np.clip(np.round((x + d) * 32767), -32767, 32767).astype(np.int16)
    q[-4:] = 0
    if len(q) / SR > LUNGO:
        in_ogg(nome, q / 32768)
    else:
        sf.write(f'{OUT}/{nome}.wav', q, SR, subtype='PCM_16')


RUMORI = ('mare_ciclo', 'vento_ciclo', 'giungla_ciclo', 'pioggia_ciclo', 'fuoco_ciclo', 'palude_ciclo', 'relitti_ciclo', 'fabbrica_ciclo',
          'pianeta_ciclo', 'vuoto_ciclo', 'lava_ciclo', 'cimitero_ciclo')  # 15 dB sotto al resto: basta meno
WEB = 32000


def in_ogg(nome, x):
    """I suoni lunghi e i cicli, in due versioni: quella piena e quella della versione web (effetti_web/), mono e a 32 kHz (i cicli a 44,1)."""
    q = 0 if nome in RUMORI else 2
    codifica(nome, x, f'{OUT}/{nome}.ogg', SR, lambda w, o: ['ffmpeg', '-v', 'error', '-y', '-i', w, '-map_metadata', '-1',
                                                             '-fflags', '+bitexact', '-c:a', 'libvorbis', '-q:a', str(q), o])
    leggero(nome, x)


def leggero(nome, x):
    x = x.reshape(len(x), -1)
    m = x.mean(1)
    m = m * np.sqrt((x ** 2).mean() / (m ** 2).mean())      # sommando i due canali un rumore perderebbe 3 dB
    # i cicli restano a 44,1 kHz: il motore ricampiona con un passo arrotondato, e la giunta scatterebbe
    y, sr = (m, SR) if nome.endswith('_ciclo') else (signal.resample_poly(m, 320, 441), WEB)
    q = '-0.5' if nome in RUMORI else '-0.01'      # sotto zero ffmpeg non arriva: serve oggenc (vorbis-tools)
    if nome == 'motore_giocatore_ciclo':
        q = '2'      # cupo com'è, a qualità più bassa il rumore di codifica fa uno scatto alla giunzione
    os.makedirs(OUT + '_web', exist_ok=True)
    codifica(nome, y, f'{OUT}_web/{nome}.ogg', sr, lambda w, o: ['oggenc', '-Q', '--serial', '1', '-q', q, '-o', o, w])


def codifica(nome, x, ogg, sr, comando):
    wav = ogg[:-3] + 'wav'
    prove = []
    # La compressione sporca i bordi del file. In un ciclo l'inizio si può spostare: si tiene il punto dove si sente meno.
    for i in range(12 if nome.endswith('_ciclo') else 1):
        sf.write(wav, np.roll(x, -(len(x) * i // 12), axis=0), sr, subtype='PCM_24')
        subprocess.run(comando(wav, ogg), check=True)
        y, _ = sf.read(ogg, always_2d=True)
        assert len(y) == len(x), nome
        # sul web il ciclo riparte dal terzo campione, vedi catalogo.gd
        scatto = max(np.abs(np.diff(np.concatenate([y[-64:], y[k:k + 64]]), n=2, axis=0)).max() for k in (0, 2))
        prove.append((scatto, i, open(ogg, 'rb').read()))
    os.remove(wav)
    open(ogg, 'wb').write(min(prove)[2])
    # la compressione può alzare i picchi: si riporta sotto -1 dB
    alto = np.abs(signal.resample_poly(sf.read(ogg, always_2d=True)[0], 4, 1, axis=0)).max()
    if alto > 10 ** (-1.05 / 20):
        codifica(nome, x * 10 ** (-1.1 / 20) / alto, ogg, sr, comando)


def colpo(nome, x, bersaglio, coda=0.03, rilascio=0.06, taglio=38, r=None):
    """Finitura di un suono breve: passa-alto, sonorità, sfumatura finale, taglio del silenzio in testa."""
    x = telefono(filtro(x, 'hp', taglio, 2))
    a = np.abs(x)
    i = int(np.argmax(a > 0.12 * a.max()))
    x = x[max(0, i - n_(0.0015)):].copy()
    x = sfuma(x, 0.0004, coda)
    y = porta_a(x, bersaglio, rilascio=rilascio)
    y = sfuma(y, 0, coda * 0.5)
    scrivi(nome, y, r)
    return y
