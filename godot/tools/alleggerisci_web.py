#!/usr/bin/env python3
"""Ricomprime le immagini dentro i pacchi della versione web: stessa grafica, circa metà dei byte da scaricare.

    python3 tools/alleggerisci_web.py <cartella con i .pck>        serve Pillow; lo lancia esporta_web.sh

Nel progetto le immagini restano piene, per i computer e i negozi. Il browser disegna al massimo 2 pixel per punto, quindi gli
sprite si riducono a 3 pixel per unità. Nel file resta scritta la misura originale: per il gioco non cambia niente.
"""
import fnmatch
import hashlib
import io
import re
import struct
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import PIL
from PIL import Image

PROGETTO = Path(__file__).resolve().parent.parent
GIA_FATTE = PROGETTO / ".godot/leggere"      # ricomprimere tutto prende un paio di minuti: si rifà solo ciò che è cambiato
Image.MAX_IMAGE_PIXELS = None
# Prima regola che corrisponde: percorso, scala, qualità del colore, qualità della trasparenza. None: si ricomprime senza perdita.
REGOLE = [
    ("*_n.*", 1, None, None),                                   # rilievo per le luci: dati, non colori
    ("assets/paint/*", 1, None, None),                          # mappe di vernice: punti del modello, non colori
    ("assets/enemies/sea/wake_noise.png", 1, 95, 80),
    ("assets/effects/flipbook_motion.png", 0.5, None, None),    # spostamenti, non colori
    ("assets/environments/levels/*/map_?.webp", 1, 88, 70),     # coste, quote e boschi: sotto, l'errore cresce; sopra, solo il peso
    ("assets/environments/ground/water.png", 1, 80, 60),
    ("assets/environments/ground/noise.png", 1, 80, 60),
    ("assets/environments/ground/*", 0.5, 60, 30),              # sul web il terreno usa suoli da 512 pixel (WorldScenery.SOIL_SIZES)
    ("assets/environments/sky/*", 0.5, 75, 60),
    ("assets/environments/*", 0.75, 65, 50),
    ("assets/effects/flipbook_light.webp", 2 / 3, 60, 50),
    ("assets/aircraft/*", 0.75, 80, 70),
    ("assets/enemies/*", 0.75, 80, 70),
    ("assets/zombies/*", 0.75, 80, 70),
    ("assets/bosses/*", 0.8, 80, 70),
    ("assets/ui/art/menu_sky_*", 2 / 3, 75, 60),
    ("assets/ui/art/chapter_*", 1, 62, 60),                      # la campagna le ingrandisce fino a quasi il doppio: niente riduzione
    ("assets/ui/art/flash_*", 0.75, 62, 60),
    ("assets/ui/art/*", 0.75, 75, 60),
    ("assets/hangar/*", 0.75, 75, 60),
    ("assets/ui/*", 1, 88, 90),
    ("*", 1, 80, 70),
]
WEBP, BASIS = 2, 3      # come Godot segna nei .ctex il formato di un'immagine
ALLINEA = 32


def regola(nome):
    return next(r[1:] for r in REGOLE if fnmatch.fnmatch(nome, r[0]))


def webp(img, colore, trasparenza):
    out = io.BytesIO()
    if colore is None:
        img.save(out, "WEBP", lossless=True, quality=100, method=6, exact=True)
    else:
        img.save(out, "WEBP", quality=colore, alpha_quality=trasparenza, method=6, exact=True)
    return out.getvalue()


def ridotta(img, lato):
    if img.size == lato:
        return img
    # Con la trasparenza si media il colore pesato, altrimenti i bordi degli sprite prendono il colore di ciò che non si vede.
    if img.mode == "RGBA":
        return img.convert("RGBa").resize(lato, Image.LANCZOS).convert("RGBA")
    return img.resize(lato, Image.LANCZOS)


def apri(dati):
    img = Image.open(io.BytesIO(dati))
    img.load()
    return img if img.mode in ("RGB", "RGBA") else img.convert("RGBA")


def blocco(dati):
    """Le immagini di una texture importata: posto dell'intestazione, immagini, primo byte dopo."""
    formato, w, h, mip, tipo = struct.unpack_from("<IHHII", dati)
    pezzi, at = [], 16
    for _ in range(mip + 1):
        n, = struct.unpack_from("<I", dati, at)
        pezzi.append(dati[at + 4:at + 4 + n])
        at += 4 + n
    return formato, w, h, mip, tipo, pezzi, at


def scrivi_blocco(livelli, tipo, colore, trasparenza, vecchi=None):
    out = struct.pack("<IHHII", WEBP, *livelli[0].size, len(livelli) - 1, tipo)
    for i, img in enumerate(livelli):
        # Le copie rimpicciolite si vedono solo da lontano: insieme peserebbero più dell'immagine
        meno = 10 * min(i, 3)
        nuovo = webp(img, colore and colore - meno, trasparenza and max(20, trasparenza - meno))
        if vecchi and len(vecchi[i]) <= len(nuovo):
            nuovo = vecchi[i]
        out += struct.pack("<I", len(nuovo)) + nuovo
    return out


def livelli_da(prima, quanti):
    out = [prima]
    while len(out) < quanti:
        w, h = out[-1].size
        out.append(ridotta(out[-1], (max(1, w // 2), max(1, h // 2))))
    return out


def rifai(dati, scala, colore, trasparenza):
    """Un blocco WebP, eventualmente rimpicciolito. None se è in un altro formato."""
    formato, w, h, mip, tipo, pezzi, fine = blocco(dati)
    if formato == BASIS:
        raise SystemExit("Un'immagine importata come Basis Universal: il motore web non la sa aprire")
    if formato != WEBP or any(p[8:12] != b"WEBP" for p in pezzi):
        return None
    if scala == 1:
        return scrivi_blocco([apri(p) for p in pezzi], tipo, colore, trasparenza, pezzi), fine
    lato = (max(1, round(w * scala)), max(1, round(h * scala)))
    prima = ridotta(apri(pezzi[0]), lato)
    quanti = max(lato).bit_length() if mip else 1
    return scrivi_blocco(livelli_da(prima, quanti), tipo, colore, trasparenza), fine


def leggera(voce):
    """(nome nel pacco, nome dell'immagine di partenza, contenuto) -> contenuto nuovo."""
    nome, origine, dati = voce
    if dati[:4] not in (b"GST2", b"GSTL") and not nome.endswith(".webp"):
        return dati
    fatta = GIA_FATTE / hashlib.sha256(Path(__file__).read_bytes() + repr((origine, PIL.__version__)).encode() + dati).hexdigest()
    if not fatta.exists():
        prova = fatta.with_suffix(".prova")
        prova.write_bytes(ricomprimi(nome, origine, dati))
        prova.rename(fatta)
    return fatta.read_bytes()


def ricomprimi(nome, origine, dati):
    scala, colore, trasparenza = regola(origine)
    if dati[:4] == b"GST2":
        nuovo = rifai(dati[36:], scala, colore, trasparenza)
        return dati if nuovo is None else dati[:36] + nuovo[0]
    if dati[:4] == b"GSTL":
        strati, = struct.unpack_from("<I", dati, 8)
        if origine == "assets/effects/flipbook_light.webp":      # nel progetto è compressa per la scheda grafica, e pesa il triplo
            foglio = apri((PROGETTO / origine).read_bytes())
            lato = foglio.width
            assert foglio.height == lato * strati, origine
            meno = round(lato * scala)
            out = dati[:36]
            for i in range(strati):
                riquadro = ridotta(foglio.crop((0, i * lato, lato, (i + 1) * lato)), (meno, meno))
                out += scrivi_blocco(livelli_da(riquadro, meno.bit_length()), 5, colore, trasparenza)
            return out
        out, at = dati[:36], 36
        for _ in range(strati):
            nuovo = rifai(dati[at:], scala, colore, trasparenza)
            if nuovo is None:
                return dati
            out += nuovo[0]
            at += nuovo[1]
        return out + dati[at:]
    if nome.endswith(".webp") and dati[8:12] == b"WEBP":         # immagini lasciate così come sono, che il gioco apre da sé
        img = apri(dati)
        nuovo = webp(ridotta(img, tuple(round(v * scala) for v in img.size)), colore, trasparenza)
        return nuovo if len(nuovo) < len(dati) else dati
    return dati


def leggi(pacco):
    dati = pacco.read_bytes()
    assert dati[:4] == b"GDPC" and struct.unpack_from("<I", dati, 4)[0] == 4, "%s: pacco di un'altra versione" % pacco
    base, elenco = struct.unpack_from("<QQ", dati, 24)
    quante, = struct.unpack_from("<I", dati, elenco)
    at, voci = elenco + 4, []
    for _ in range(quante):
        n, = struct.unpack_from("<I", dati, at)
        nome = dati[at + 4:at + 4 + n]
        inizio, misura = struct.unpack_from("<QQ", dati, at + 4 + n)
        segni, = struct.unpack_from("<I", dati, at + 4 + n + 32)
        voci.append([nome, segni, dati[base + inizio:base + inizio + misura]])
        at += 4 + n + 36
    return dati[:104], voci


def scrivi(pacco, testa, voci):
    testa = bytearray(testa)
    base = ALLINEA * 4
    corpo, elenco = bytearray(), bytearray(struct.pack("<I", len(voci)))
    for nome, segni, dati in voci:
        corpo += bytes(-len(corpo) % ALLINEA)
        elenco += struct.pack("<I", len(nome)) + nome + struct.pack("<QQ", len(corpo), len(dati)) + hashlib.md5(dati).digest() + struct.pack("<I", segni)
        corpo += dati
    corpo += bytes(-len(corpo) % ALLINEA)
    struct.pack_into("<QQ", testa, 24, base, base + len(corpo))
    pacco.write_bytes(bytes(testa) + bytes(base - len(testa)) + bytes(corpo) + bytes(elenco))


def main():
    GIA_FATTE.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor() as lavoratori:
        for pacco in sorted(Path(sys.argv[1]).glob("*.pck")):
            testa, voci = leggi(pacco)
            prima = pacco.stat().st_size
            origini = {}
            for nome, _, dati in voci:
                if nome.rstrip(b"\0").endswith(b".import"):
                    for fatto in re.findall(rb'path(?:\.\w+)?="res://([^"]+)"', dati):
                        origini[fatto.decode()] = nome.rstrip(b"\0").decode().removeprefix("res://").removesuffix(".import")
            lavori = []
            for nome, _, dati in voci:
                nome = nome.rstrip(b"\0").decode().removeprefix("res://")
                lavori.append((nome, origini.get(nome, nome), dati))
            for voce, nuovo in zip(voci, lavoratori.map(leggera, lavori, chunksize=4)):
                voce[2] = nuovo
            scrivi(pacco, testa, voci)
            print("%-14s %5.1f MB, erano %5.1f" % (pacco.name, pacco.stat().st_size / 1e6, prima / 1e6))


if __name__ == "__main__":
    main()
