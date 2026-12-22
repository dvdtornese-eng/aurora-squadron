#!/usr/bin/env python3
"""Lamiere, pulsanti e carta dell'interfaccia: acciaio verniciato di una portaerei, ribattini, spigoli consumati.
Tutto calcolato (numpy), nessuna immagine esterna. Sono «9-patch»: i margini da usare stanno in scripts/ui/ui_style.gd.
    python3 strumenti/arte/ui_metallo.py            → assets/ui/kit/*.webp
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

RADICE = Path(__file__).resolve().parents[2]
USCITA = RADICE / "assets/ui/kit"
rng = np.random.default_rng(1942)


def sfoca(a, r):
    im = Image.fromarray(np.uint8(np.clip(a, 0, 1) * 255))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(r)), dtype=np.float32) / 255


def rumore(w, h, passo):
    """Rumore morbido tra 0 e 1, con macchie larghe circa `passo` pixel."""
    a = rng.random((max(2, h // passo + 2), max(2, w // passo + 2))).astype(np.float32)
    im = Image.fromarray(np.uint8(a * 255)).resize((w, h), Image.BICUBIC)
    return np.asarray(im, dtype=np.float32) / 255


def distanza(w, h, bordo, raggio):
    """Distanza dal bordo di un rettangolo stondato: positiva dentro."""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
    qx = np.abs(x - w / 2) - (w / 2 - bordo - raggio)
    qy = np.abs(y - h / 2) - (h / 2 - bordo - raggio)
    fuori = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0))
    return raggio - fuori - np.minimum(np.maximum(qx, qy), 0)


def colore(esa):
    return np.array([int(esa[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.float32) / 255


def lamiera(w, h, tinta, bordo=14, raggio=10, smusso=7, ribattini=0, usura=0.6, incavo=False, ombra=0.55, metallo="#9fb0bb"):
    d = distanza(w, h, bordo, raggio)
    dentro = np.clip(d, 0, 1)
    base = np.repeat(colore(tinta)[None, None], h, 0).repeat(w, 1)
    y = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    pennello = 0.5 * rumore(w, h, 60) + 0.3 * rumore(w, h, 18) + 0.2 * np.repeat(rumore(w, h, 5).mean(1, keepdims=True), w, 1)
    luce = 1.0 + (0.16 - 0.3 * y) * (-0.6 if incavo else 1.0) + (pennello - 0.5) * 0.20
    c = base * luce[..., None]
    # smusso: luce da in alto a sinistra
    gy, gx = np.gradient(d)
    fascia = np.clip(1 - d / smusso, 0, 1) * dentro
    verso = (gx * 0.55 + gy * 0.83) * (-1 if incavo else 1)
    c += (fascia * np.clip(verso, 0, 1) * 0.34)[..., None] * np.array([1.0, 0.97, 0.88])
    c -= (fascia * np.clip(-verso, 0, 1) * 0.30)[..., None]
    # riga incisa subito dopo lo smusso
    incisa = np.exp(-((d - smusso - 2.5) / 1.3) ** 2)
    c -= (incisa * 0.16)[..., None]
    # vernice saltata sugli spigoli e graffi
    if usura:
        prob = np.clip(1 - d / (smusso * 1.5), 0, 1) * rumore(w, h, 7) * (0.4 + rumore(w, h, 26))
        scheggia = np.clip((prob - 0.54 + 0.12 * usura) * 9, 0, 1) * dentro
        c = c * (1 - scheggia[..., None]) + (colore(metallo) * (0.75 + 0.5 * rumore(w, h, 4))[..., None]) * scheggia[..., None]
        for _ in range(int(16 * usura)):
            x0, y0 = rng.integers(bordo, w - bordo), rng.integers(bordo, h - bordo)
            lung, ang = rng.integers(10, 54), rng.normal(-0.5, 0.35)
            for t in range(lung):
                px, py = int(x0 + t * np.cos(ang)), int(y0 + t * np.sin(ang))
                if 0 <= px < w and 0 <= py < h:
                    c[py, px] += 0.07 * np.sin(np.pi * t / lung)
    # sporco negli angoli bassi
    c -= (np.clip(1 - d / 46, 0, 1) * rumore(w, h, 30) * 0.10)[..., None]
    if ribattini:
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
        m = bordo + smusso + ribattini + 7
        for cx in (m, w - m):
            for cy in (m, h - m):
                r = np.hypot(xx - cx, yy - cy)
                ombr = np.clip(1 - np.abs(np.hypot(xx - cx - 1.5, yy - cy - 2.5) - ribattini * 0.6) / (ribattini * 0.9), 0, 1)
                c -= (ombr * 0.25 * (r > ribattini * 0.9))[..., None]
                testa = np.clip(ribattini - r, 0, 1)
                n = np.clip(1 - (r / ribattini) ** 2, 0, 1) ** 0.5
                lum = 0.62 + 0.5 * ((cx - xx) * 0.5 + (cy - yy) * 0.8) / ribattini + 0.18 * n
                c = c * (1 - testa[..., None]) + (base * 1.35 * lum[..., None]) * testa[..., None]
    c = np.clip(c + rng.normal(0, 0.008, (h, w, 1)), 0, 1)
    # ombra portata, in basso a destra
    s = np.roll(np.roll(sfoca(dentro, bordo * 0.42), int(bordo * 0.32), 0), int(bordo * 0.16), 1) * ombra
    a = dentro + s * (1 - dentro)
    rgb = (c * dentro[..., None] + colore("#0b1622") * (s * (1 - dentro))[..., None]) / np.maximum(a, 1e-4)[..., None]
    return np.dstack([rgb, a])


def carta(w, h, bordo=18):
    d = distanza(w, h, bordo, 3) + (rumore(w, h, 9) - 0.5) * 2.2
    dentro = np.clip(d, 0, 1)
    c = np.repeat(colore("#e6d8b4")[None, None], h, 0).repeat(w, 1)
    c = c * (0.95 + 0.10 * rumore(w, h, 90) + 0.045 * (rumore(w, h, 3) - 0.5))[..., None]
    c -= (np.clip(1 - d / 34, 0, 1) ** 2 * (0.10 + 0.10 * rumore(w, h, 24)))[..., None] * np.array([0.6, 0.9, 1.3])
    s = np.roll(np.roll(sfoca(dentro, bordo * 0.42), int(bordo * 0.34), 0), int(bordo * 0.17), 1) * 0.5
    a = dentro + s * (1 - dentro)
    rgb = (c * dentro[..., None] + colore("#0b1622") * (s * (1 - dentro))[..., None]) / np.maximum(a, 1e-4)[..., None]
    return np.dstack([rgb, a])


def tondo(n, anello, faccia, interno=0.80):
    """Pulsante tondo da plancia: ghiera e fondo scuro."""
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) + 0.5
    dx, dy = (x - n / 2) / (n / 2), (y - n / 2) / (n / 2)
    r = np.hypot(dx, dy)
    R = 0.90
    dentro = np.clip((R - r) * n / 2, 0, 1)
    fondo = np.clip((R * interno - r) * n / 2, 0, 1)
    verso = -(dx * 0.5 + dy * 0.86) / np.maximum(r, 1e-3)
    mezzo = (r - R * interno) / (R * (1 - interno))
    profilo = np.sin(np.clip(mezzo, 0, 1) * np.pi)
    lum = 0.72 + 0.42 * verso * np.cos(np.clip(mezzo, 0, 1) * np.pi) * -1 * -1 + 0.22 * profilo
    c = colore(anello)[None, None] * (lum * (0.9 + 0.2 * rumore(n, n, 14)))[..., None]
    f = colore(faccia)[None, None] * (1.0 + 0.30 * (-dy) - 0.45 * np.clip((r - R * interno * 0.72) * 5, 0, 1) + 0.12 * (rumore(n, n, 30) - 0.5))[..., None]
    c = c * (1 - fondo[..., None]) + f * fondo[..., None]
    c = np.clip(c, 0, 1)
    s = np.roll(sfoca(dentro, n * 0.03), int(n * 0.02), 0) * 0.5
    a = dentro * (0.94 - 0.16 * fondo) + s * (1 - dentro)
    rgb = (c * dentro[..., None] + colore("#0b1622") * (s * (1 - dentro))[..., None]) / np.maximum(np.maximum(dentro, s), 1e-4)[..., None]
    return np.dstack([np.clip(rgb, 0, 1), a])


def fuoco(w, h, bordo=8, raggio=14, spesso=5):
    """Cornice di chi è scelto con tastiera o controller."""
    d = distanza(w, h, bordo, raggio)
    linea = np.clip(1 - np.abs(d - spesso / 2) / (spesso / 2), 0, 1) ** 0.5
    alone = np.exp(-(np.abs(d - spesso / 2) / 6) ** 2) * 0.35
    a = np.clip(linea + alone, 0, 1)
    return np.dstack([np.repeat(colore("#ffd66b")[None, None], h, 0).repeat(w, 1), a])


def velo(w, h):
    """Macchia piena al centro che sfuma ai bordi: sta dietro ai titoli."""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
    u, v = np.abs(x / w * 2 - 1), np.abs(y / h * 2 - 1)
    morbido = lambda t, a: 1 - np.clip((t - a) / (1 - a), 0, 1) ** 2 * (3 - 2 * np.clip((t - a) / (1 - a), 0, 1))
    return np.dstack([np.ones((h, w, 3), np.float32), morbido(u, 0.35) * morbido(v, 0.40)])


def salva(nome, a):
    USCITA.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.uint8(np.clip(a, 0, 1) * 255 + 0.5), "RGBA").save(USCITA / f"{nome}.webp", quality=92, alpha_quality=95, method=6)


if __name__ == "__main__":
    salva("plate", lamiera(512, 512, "#2f4152", bordo=20, raggio=14, smusso=8, ribattini=8, usura=0.7))
    salva("plate_low", lamiera(384, 160, "#2f4152", bordo=16, raggio=10, smusso=6, ribattini=6, usura=0.7))
    salva("well", lamiera(256, 256, "#141f2a", bordo=6, raggio=8, smusso=6, usura=0, incavo=True, ombra=0.0))
    salva("btn_steel", lamiera(384, 160, "#3d566b", bordo=14, raggio=12, smusso=8, usura=0.8))
    salva("btn_steel_hot", lamiera(384, 160, "#4f6d86", bordo=14, raggio=12, smusso=8, usura=0.8))
    salva("btn_steel_down", lamiera(384, 160, "#2c4052", bordo=14, raggio=12, smusso=7, usura=0.8, incavo=True, ombra=0.25))
    salva("btn_yellow", lamiera(384, 160, "#eeb032", bordo=14, raggio=12, smusso=8, usura=0.9, metallo="#5b6670"))
    salva("btn_yellow_hot", lamiera(384, 160, "#ffc64a", bordo=14, raggio=12, smusso=8, usura=0.9, metallo="#5b6670"))
    salva("btn_yellow_down", lamiera(384, 160, "#c98d1f", bordo=14, raggio=12, smusso=7, usura=0.9, incavo=True, ombra=0.25, metallo="#5b6670"))
    salva("paper", carta(512, 512))
    salva("round", tondo(256, "#7c919f", "#1d2d3b"))
    salva("round_brass", tondo(256, "#c9a357", "#1d2d3b", 0.86))
    salva("focus", fuoco(160, 160))
    salva("veil", velo(256, 128))
    print("fatto:", ", ".join(sorted(p.name for p in USCITA.glob("*.webp"))))
