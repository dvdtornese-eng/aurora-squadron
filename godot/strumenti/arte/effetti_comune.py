"""Aiuti comuni: fogli di fotogrammi, manifest, provini su mare/sabbia/giungla."""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw

RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
EFFETTI = os.path.join(RADICE, "assets", "effects")
AMBIENTE = os.path.join(RADICE, "assets", "environments")
ICONE = os.path.join(RADICE, "assets", "ui", "icons")
PROVE = os.environ.get("PROVE", "/tmp/aurora_prove")
for d in (EFFETTI, AMBIENTE, ICONE, PROVE):
    os.makedirs(d, exist_ok=True)

FONDI = {"mare": (0x1a, 0x5f, 0x80), "sabbia": (0xd9, 0xc7, 0x9c), "giungla": (0x3c, 0x6b, 0x3a)}

def srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.power(np.maximum(x, 1e-8), 1 / 2.4) - 0.055)

def lineare(x):
    x = np.asarray(x, np.float32)
    return np.where(x <= 0.04045, x / 12.92, ((x + 0.055) / 1.055) ** 2.4).astype(np.float32)

def filmico(x, esp=1.0, spalla=1.0):
    """curva morbida che lascia andare i bianchi verso il bianco"""
    x = np.maximum(x * esp, 0)
    return (x * (2.51 * x + .03)) / (x * (2.43 * x + .59) + .14)

def dritto(rgba_lin, esp=1.0, curva="exp", emiss=True, tinta=0.0):
    """premoltiplicato lineare -> sRGB alfa dritto uint8. L'emissione che supera l'opacita' alza l'alfa."""
    c, a = rgba_lin[..., :3], rgba_lin[..., 3:4]
    m = np.maximum(c.max(-1, keepdims=True), 0)
    ae = np.clip(np.maximum(a, 1 - np.exp(-m * esp * 1.1)), 0, 1) if emiss else np.clip(a, 0, 1)
    col = c / np.maximum(ae, 1e-4)
    if curva == "exp" and tinta > 0:   # meta' per canale, meta' a tinta costante: il fuoco resta arancio e non impallidisce
        mm = np.maximum(col.max(-1, keepdims=True), 1e-5)
        sat = col / mm * (1 - np.exp(-mm * esp))
        bianco = np.clip((mm * esp - 3.5) / 9, 0, 1)
        t = tinta * (1 - bianco)
        col = sat * t + (1 - np.exp(-col * esp)) * (1 - t)
    else: col = 1 - np.exp(-col * esp) if curva == "exp" else (np.clip(filmico(col, esp), 0, 1) if curva == "filmico" else np.clip(col * esp, 0, 1))
    return np.concatenate([srgb(col), ae], -1).astype(np.float32)

def u8(im):
    """alfa dritto 0..1 -> uint8, con il colore spalmato sotto i pixel trasparenti (niente aloni nel filtraggio)"""
    im = np.array(im, np.float32)
    a = im[..., 3]
    im = sanguina(im)
    out = np.round(np.clip(im, 0, 1) * 255).astype(np.uint8)
    out[..., 3][a < 1.5 / 255] = 0
    return out

def sanguina(im, giri=6):
    from scipy.ndimage import uniform_filter
    a = im[..., 3]
    peso = np.clip(a, 0, 1)
    col = im[..., :3].copy()
    acc = col * peso[..., None]; w = peso.copy()
    k = 3
    pieno = peso > 0.02
    for _ in range(giri):
        acc = np.stack([uniform_filter(acc[..., i], k, mode="constant") for i in range(3)], -1)
        w = uniform_filter(w, k, mode="constant")
        nuovo = (~pieno) & (w > 1e-6)
        col[nuovo] = (acc / np.maximum(w, 1e-9)[..., None])[nuovo]
        pieno |= nuovo
        k = min(k * 2 + 1, 63)
    im = im.copy(); im[..., :3] = col
    return im

def riduci(im, W, H=None):
    """riduzione premoltiplicata di alta qualita'; im dritto float"""
    H = H or W
    p = im.copy(); p[..., :3] *= p[..., 3:4]
    ch = [np.asarray(Image.fromarray(p[..., i].astype(np.float32), "F").resize((W, H), Image.LANCZOS)) for i in range(4)]
    o = np.clip(np.stack(ch, -1), 0, 1)
    o[..., :3] = np.clip(o[..., :3] / np.maximum(o[..., 3:4], 1e-4), 0, 1)
    return o

def foglio(fr, cols):
    n = len(fr); h, w = fr[0].shape[:2]; r = (n + cols - 1) // cols
    o = np.zeros((r * h, cols * w, 4), np.uint8)
    for i, f in enumerate(fr):
        o[(i // cols) * h:(i // cols + 1) * h, (i % cols) * w:(i % cols + 1) * w] = f if f.dtype == np.uint8 else u8(f)
    return o

def salva(im, percorso, qualita=None):
    im = im if im.dtype == np.uint8 else u8(im)
    I = Image.fromarray(im)
    if percorso.endswith(".webp"):
        if qualita: I.save(percorso, quality=qualita, method=6, exact=False, alpha_quality=95)
        else: I.save(percorso, lossless=True, quality=90, method=6, exact=False)
    else: I.save(percorso, optimize=True)
    return os.path.getsize(percorso)

def manifest(cartella, voci):
    p = os.path.join(cartella, "manifest.json")
    import fcntl
    with open(p + ".lock", "w") as lk:
        fcntl.flock(lk, fcntl.LOCK_EX)
        m = json.load(open(p)) if os.path.exists(p) else {}
        m.update(voci)
        json.dump(dict(sorted(m.items())), open(p, "w"), indent=1, ensure_ascii=False)
    os.remove(p + ".lock")

def provino(elementi, nome, cella=192, cols=8, fondi=("mare", "sabbia", "giungla"), scala=1.0, add=False):
    """provino a griglia: ogni elemento (uint8 o float dritto) su ciascun fondo"""
    el = [e if e.dtype == np.uint8 else u8(e) for e in elementi]
    righe = (len(el) + cols - 1) // cols
    W = cols * cella; H = righe * cella * len(fondi)
    out = np.zeros((H, W, 3), np.uint8)
    for k, fo in enumerate(fondi):
        c = FONDI[fo] if isinstance(fo, str) else fo
        out[k * righe * cella:(k + 1) * righe * cella] = c
        for i, e in enumerate(el):
            I = Image.fromarray(e)
            s = min(1.0 * cella / I.width, 1.0 * cella / I.height) if scala is None else scala
            if s != 1: I = I.resize((max(1, round(I.width * s)), max(1, round(I.height * s))), Image.LANCZOS)
            I = np.asarray(I).astype(np.float32) / 255
            I = I[:cella, :cella]
            h, w = I.shape[:2]
            y = (k * righe + i // cols) * cella + (cella - h) // 2; x = (i % cols) * cella + (cella - w) // 2
            z = out[y:y + h, x:x + w].astype(np.float32) / 255
            z = np.clip(z + I[..., :3] * I[..., 3:4], 0, 1) if add else z * (1 - I[..., 3:4]) + I[..., :3] * I[..., 3:4]
            out[y:y + h, x:x + w] = np.round(z * 255)
    p = os.path.join(PROVE, nome)
    Image.fromarray(out).save(p)
    return p
