#!/usr/bin/env python3
"""I personaggi che parlano in volo: quattro volti, ognuno a bocca chiusa e a bocca aperta, più Octopus in ombra.

Uso (stesso ambiente di ui_illustrazioni.py, dalla radice del progetto):
  ui_radio.py testi             # codifica le descrizioni
  ui_radio.py genera [nomi…]    # volti di partenza, nella forma «nome» o «nome:seme»
  ui_radio.py varianti [nomi…]  # la bocca aperta e l'ombra, ridipinte dal modello sul volto di partenza
  ui_radio.py finisci           # scrive assets/ui/art/radio/*.webp
"""
import sys

import numpy as np
import torch
from PIL import Image, ImageFilter

import ui_illustrazioni as ui

LATO = 768
FINALE = 288
USCITA = ui.RADICE / "assets/ui/art/radio"

VOLTO = (ui.STILE + "Close-up character portrait of an original fictional character for a young players' adventure game, head and "
         "the top of the shoulders, facing the viewer, head centred and filling most of the square picture, big readable "
         "expression, mouth closed. Plain unmarked clothing. {luogo}The subject: ")
SALA = "Behind: a dim, softly blurred wooden radio hut at night with small warm amber dials. Warm key light from the upper left. "
SOGGETTI = {
    "nova": (SALA, "a cheerful young woman radio operator about 22 years old, warm brown skin, big curly black hair held back by "
             "a mustard yellow headband, large vintage brown radio headphones with a small microphone on a brass arm beside her "
             "cheek, a rolled-up teal work shirt, bright lively eyes, a quick friendly smile."),
    "doc": ("Behind: a dim, softly blurred field laboratory with glowing green glass jars. Green rim light from the right, warm "
            "lamp light from the upper left. ",
            "an eccentric old scientist about 70 years old, wild fluffy white hair standing up on both sides of a bald head, "
            "bushy white eyebrows, thick round brass goggles pushed up on the forehead, a crooked nose, a stained cream lab coat, "
            "a green bow tie, wide amazed eyes, a delighted closed-mouth grin."),
    "bolt": ("Behind: a dim, softly blurred workshop full of hanging tools. Warm key light from the upper left. ",
             "a small friendly scrap robot, not human: a round head made of a dented mustard yellow metal ball, two big round "
             "glowing cyan glass eyes with metal eyelids, a wide speaker grille as a mouth, one bent antenna with a small red "
             "light, riveted patches of different colours, a short spring neck, curious and loyal expression."),
    "octopus": ("Behind: a dark, softly blurred brass and midnight blue submarine control room with a few small violet lights. "
                "Cold violet rim light from both sides. ",
                "a sinister and very intelligent octopus mastermind, not human: a large smooth deep violet octopus head with a "
                "bulging brow inside an antique brass deep-sea diving helmet with an open round front window and rivets, two "
                "glowing purple slanted eyes with horizontal pupils, thick curling tentacles with pale suckers under the helmet "
                "instead of a mouth and beard, the high collar of a midnight blue admiral coat with plain brass buttons, cunning "
                "and theatrical look."),
}
UGUALE = " Keep the same character, the same face, the same clothes, the same pose, the same light, background and painting style."
VARIANTI = {
    "nova_parla": ("nova", "The same young woman is now talking excitedly: her mouth is open in the middle of a word." + UGUALE),
    "doc_parla": ("doc", "The same old man is now talking excitedly: his mouth is open in the middle of a word." + UGUALE),
    "bolt_parla": ("bolt", "The same robot is now talking: its speaker grille mouth glows bright cyan from within and its eyelids "
                   "are slightly raised." + UGUALE),
    "octopus_parla": ("octopus", "The same octopus is now talking: its tentacles are lifted and spread, showing a dark open beak "
                      "between them, its eyes glow brighter." + UGUALE),
    "ombra": ("octopus", "The same character is now completely hidden in black shadow, a dark silhouette of the helmet against "
              "faint violet mist. Only the two glowing purple eyes can be seen." + UGUALE),
}
SEMI = {}


def testi():
    tutti = {n: VOLTO.format(luogo=l) + s for n, (l, s) in SOGGETTI.items()}
    tutti.update({n: t for n, (_, t) in VARIANTI.items()})
    ui.lavori = lambda: {n: dict(testo=t) for n, t in tutti.items()}
    ui.codifica(list(tutti))


def bozza(n, seme):
    return ui.LAVORO / "raw" / f"radio_{n}_{seme}.png"


def genera(nomi):
    for voce in nomi or SOGGETTI:
        n, _, s = voce.partition(":")
        seme = int(s) if s else SEMI.get(n, 1942)
        ui.genera_una(n, seme, (LATO, LATO)).save(bozza(n, seme))
        print("fatto", n, seme, flush=True)


def varianti(nomi):
    for voce in nomi or VARIANTI:
        n, _, s = voce.partition(":")
        base = VARIANTI[n][0]
        seme = int(s) if s else SEMI.get(n, 1942)
        im = Image.open(bozza(base, SEMI.get(base, 1942))).convert("RGB")
        with torch.inference_mode():
            nuovo = ui.pipe()(image=im, prompt_embeds=ui.emb(n), width=LATO, height=LATO, num_inference_steps=4, guidance_scale=1.0,
                              generator=torch.Generator("cpu").manual_seed(seme)).images[0]
        nuovo.save(bozza(n, seme))
        print("fatto", n, seme, flush=True)


def finisci():
    USCITA.mkdir(parents=True, exist_ok=True)
    for n in [*SOGGETTI, *VARIANTI]:
        im = Image.open(bozza(n, SEMI.get(n, 1942))).convert("RGB").resize((FINALE, FINALE), Image.LANCZOS)
        im = im.filter(ImageFilter.UnsharpMask(radius=1.0, percent=60, threshold=2))
        im = Image.fromarray(ui.grana(np.asarray(im, np.float32), 1.2).astype(np.uint8))
        im.save(USCITA / f"{n}.webp", "WEBP", quality=86, method=6)
        print(n, (USCITA / f"{n}.webp").stat().st_size // 1024, "KB")


if __name__ == "__main__":
    comando, *nomi = sys.argv[1:]
    {"testi": lambda _: testi(), "genera": genera, "varianti": varianti, "finisci": lambda _: finisci()}[comando](nomi)
