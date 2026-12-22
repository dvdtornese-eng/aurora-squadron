#!/usr/bin/env python3
"""Illustrazioni dell'interfaccia (ritratti, sfondi, nuvole) con FLUX.2 [klein] 4B in locale su CPU.

Uso (dalla radice del progetto, con il python del venv che ha torch + diffusers):
  ui_illustrazioni.py testi  [nomi…]   # codifica le descrizioni e le salva (libera poi il codificatore)
  ui_illustrazioni.py genera [nomi…]   # genera le bozze (~1 MP) con i semi scritti qui sotto
  ui_illustrazioni.py finisci [nomi…]  # ingrandisce (Lanczos, nitidezza, grana), ritocca e scrive i WebP in assets/ui/art/
Senza nomi fa tutto. UI_MODELLO e UI_LAVORO indicano la cartella del modello e quella di appoggio.
"""
import gc, math, os, sys, time
from pathlib import Path

import numpy as np
import torch
from PIL import Image, ImageDraw, ImageFilter

RADICE = Path(__file__).resolve().parents[2]
MODELLO = os.environ.get("UI_MODELLO", "/opt/gen/klein")
LAVORO = Path(os.environ.get("UI_LAVORO", "/opt/gen/ui"))
USCITA = RADICE / "assets/ui/art"
TIPO = torch.bfloat16
torch.set_num_threads(int(os.environ.get("UI_THREAD", "4")))

# ---------------------------------------------------------------- descrizioni
STILE = ("Painterly semi-realistic digital oil painting, a 1940s aviation poster reimagined as premium "
         "modern mobile game art, confident visible brushwork, rich but natural colour, warm sunlight "
         "from the upper left and cool blue shadows. ")

# per le scene senza «poster» e «gioco» nel testo (il modello tendeva a scriverci sopra un titolo)
PITTURA = "Fine art oil painting, semi-realistic, confident visible brushwork, rich but natural colour. "

RITRATTO = (STILE + "Character portrait of an original fictional person, head and shoulders bust, body turned "
    "three quarters, face near the camera and looking at the viewer, head centred with a little space above, "
    "shoulders cut by the bottom edge. Refined lifelike face with natural symmetrical eyes. {luogo}"
    "Plain unmarked clothing. The subject: ")
HANGAR = ("Behind: a calm, dim, softly blurred dark blue-grey aircraft carrier ready room with plain painted steel. "
    "Warm golden key light and rim light from the upper left. ")

SOGGETTI = {
    "vega": "a woman fighter pilot about 30 years old with copper-red hair, a brown leather flying helmet pushed "
            "back on her head with round flight goggles resting on it, a brown leather flight jacket with a cream "
            "shearling collar, a red silk scarf, light freckles, a confident slight smile.",
    "marco": "an Italian man about 33 years old with slicked-back glossy black hair, dark stubble, gold-framed "
             "aviator sunglasses pushed up on top of his head, a cocky charming grin, a dark navy blue flight "
             "jacket, an amber yellow silk scarf.",
    "kofi": "a Ghanaian man about 35 years old with very short cropped black hair and a neat full beard, wearing "
            "vintage 1940s aviator radio headphones: a brown leather headband with two small plain round matte "
            "bakelite earpieces and one braided cloth cord; an olive green cotton flight suit, a steady warm and "
            "kind gaze.",
    "zyx": "a Hawaiian man of Japanese descent about 28 years old with short tousled black hair, a plain tan khaki "
           "flight suit, a vintage 1942 bright yellow cloth Mae West life vest around his neck and chest tied with "
           "simple canvas tapes, a relaxed half smile.",
    "aiko": "a Japanese-American woman about 27 years old with a sleek black chin-length bob haircut showing below a "
            "1942 brown leather flying helmet worn unbuckled, its chin straps hanging loose, a plain dark navy blue "
            "flight jacket with a soft collar, a precise, calm, focused look.",
    "rafael": "a Brazilian man about 38 years old with short curly dark hair, a short trimmed beard, a weathered "
              "sun-tanned face with laugh lines, a teal-grey naval flight jacket, a calm experienced look.",
    "archie": "a British man about 55 years old with a magnificent white handlebar moustache curled at the tips, "
              "silver hair combed back, ruddy cheeks, a plain blue-grey wool flight jacket, a navy blue silk scarf with "
              "small white polka dots, one raised eyebrow, an amused and dignified look.",
    "sora": "a Japanese man about 26 years old with long black hair tied up in a high knot with a few loose strands, a "
            "thin scar through his left eyebrow, a plain dark indigo quilted cotton flight jacket, a white scarf printed "
            "with pale pink cherry blossom petals, calm and intense eyes.",
    "mei": "a Chinese woman about 24 years old with one long thick black braid falling over her shoulder, a small jade "
           "hairpin, a brown leather flight coat with a cream shearling collar, a bright jade green silk scarf, a fierce "
           "playful grin.",
    "greta": "a German woman about 48 years old, an engineer, with short messy ash-blond hair turning grey, round "
             "wire-rimmed glasses, oil smudges on one cheek, a pencil tucked behind her ear, plain grey work overalls, an "
             "acid yellow scarf, a sharp curious smile.",
    "misha": "a huge broad-shouldered Russian man about 45 years old with a thick full ginger-brown beard, a grey fur "
             "ushanka hat with the ear flaps tied up and no badge, a thick dark padded winter flight coat, a crimson wool "
             "scarf, deep laugh lines, a jovial booming smile.",
    "arjan": "an Indian Sikh man about 36 years old with a neatly wrapped saffron orange turban, a full well groomed black "
             "beard, a khaki cotton flight jacket with a soft collar, a proud and serene look.",
    "colette": "a French woman about 29 years old with short wavy chestnut hair under a tilted dark navy beret, a violet "
               "silk scarf, a black leather flight jacket, red lipstick, a daring mischievous smile with one eyebrow raised.",
    "marsh": "a man about 45 years old changed by the sea, his face split down the middle by a clean vertical line, exactly "
             "two eyes in all. The half on the left of the picture is an ordinary weathered man with a brown eye, grey "
             "stubble and dark hair. The half on the right of the picture is a sea creature: smooth teal fish scales cover "
             "the whole cheek, brow, jaw and scalp, no hair and no beard there, one round golden fish eye exactly where the "
             "human eye would be, small glowing aquamarine spots, and a webbed fin instead of the ear. A kind tired smile. "
             "A small branch of orange coral grows from his shoulder. He wears a worn canvas diving suit with a brass "
             "collar ring.",
    "ooma": "a gentle alien pilot, not human: smooth pearl-lilac skin, very large dark violet eyes with tiny star "
            "reflections, no hair, two elegant curved crests sweeping back from the forehead, faint glowing violet lines "
            "on the cheeks, a slender neck, a flight suit of iridescent white shell plates, a calm and curious expression.",
}
# chi non viene dall'hangar della portaerei: sfondo e luce diversi
LUOGHI = {
    "marsh": "Behind: a dim, softly blurred sea cave with green glowing water light and plain wet rock. Aquamarine rim "
             "light from the right, warm lamp light from the upper left. ",
    "ooma": "Behind: a dim, softly blurred curved cabin of dark mother-of-pearl with a few soft violet lights. Cool violet "
            "rim light from the right, warm light from the upper left. ",
}

SFONDI = {
    "menu_sky": "Cinematic matte painting of dawn over the wide open Pacific Ocean, seen from an aeroplane ten "
        "thousand feet up, camera tilted down. High horizon composition: the flat straight sea horizon sits one third "
        "of the way down from the top, so the ocean fills the lower two thirds. A low golden sun at the upper left. "
        "Cumulus clouds float above the far horizon at the far left and far right; the middle is open and calm. Deep "
        "blue sea with a glittering golden sun path. Halfway between the horizon and the bottom, tiny as specks in "
        "the vast ocean and seen from high above, a 1942 naval task force draws thin white wakes: one small aircraft "
        "carrier whose broad flat rectangular wooden flight deck covers its whole hull, and three small escort ships. "
        "The lower part of the picture is only dark, quiet deep blue water. Empty sky.",
    "hangar": "Inside the cavernous hangar deck of a United States Navy aircraft carrier in 1942, seen from deck "
        "level. A huge wide rectangular opening in the side of the ship spans most of the back wall from the deck "
        "upward, with only a thin steel safety cable across it, showing the open sea and a bright empty sky, warm "
        "daylight pouring in from the left. Deep riveted steel girders and thick pipes cross the dark blue-grey "
        "ceiling, overhead rails with chain hoists, one empty chain with a hook hanging high in the centre. Tool "
        "carts and olive drab drums at the sides. Far back in the shadowed corners, dim parked 1942 propeller "
        "fighters with their wings folded. Polished worn riveted steel deck with soft reflections. The middle is a "
        "wide empty lit space. The foreground floor falls into deep blue shadow. Deserted, quiet.",
    "defeat": "A stormy Pacific Ocean at dusk, seen from high above the waves. Heavy dark slate-blue storm clouds, "
        "one thin band of dim amber light along the horizon. Far in the distance a tall column of black smoke rises "
        "from a patch of burning oil on the water, its small orange glow reflected on long dark swells. Only open "
        "deep water from edge to edge. Somber, silent and beautiful.",
    "victory": "Golden hour on the Pacific Ocean, seen from very high above and behind. Far below, small in the vast "
        "sea, a 1942 United States Navy task force sails home in a wide loose formation toward the low sun: one "
        "aircraft carrier with a bare flat rectangular wooden flight deck and one small island on its right edge, "
        "and four small plain grey escort ships, all leaving long white wakes across the shining water. Broad "
        "sunbeams break through majestic golden cumulus clouds. Triumphant, hopeful. Empty sky.",
}
# I quattro capitoli della campagna (sfondo della mappa) e il lampo che chiude il primo: stessa vista dall'alto, il mondo cambia.
ALTO = ("Seen from an aeroplane very high up, camera tilted steeply down, the horizon close to the top edge. ")
CAPITOLI = {
    "chapter_1": ALTO + "A chain of lush green tropical islands with white beaches and bright turquoise lagoons, scattered "
        "across a deep blue ocean. Small puffy white clouds cast soft shadows on the water. Tiny as specks, a few grey warships "
        "draw thin white wakes. Far away on the horizon thin columns of black smoke rise. Clear warm morning light, inviting, "
        "adventurous.",
    "chapter_2": ALTO + "The same tropical islands months after a catastrophe. The sea glows a sickly luminous green. The "
        "islands are overgrown with giant violet and orange mushrooms and huge twisted thorny vines. The colossal tentacles of a "
        "giant sea creature rise out of the water around a rusted shipwreck wrapped in roots. Poisonous yellow-green haze, drifting "
        "glowing spores, a dark towering cloud on the horizon. Eerie, colourful, dangerous.",
    "chapter_3": ALTO + "A vast rust-orange desert of scrap metal. The skeletons of ruined skyscrapers stick out of the dunes. In "
        "the middle distance a colossal black robot factory with glowing red furnaces, chimneys, conveyor bridges and tall steel "
        "pylons linked by cables. A swarm of tiny dark drones in the dusty air. Low orange sunset light, long shadows, industrial, "
        "menacing.",
    "chapter_4": ALTO + "Night on an alien occupied coast. The land has turned violet and teal, covered with tall glowing crystal "
        "spires and round organic domes, beside a dark sea with luminous turquoise shallows. A gigantic smooth dark alien mother "
        "ship shaped like a ring hangs in the sky near the horizon and sends one beam of pale light down to the water. A starry "
        "sky with green aurora. Awe-inspiring, mysterious.",
    "flash": "A gigantic nuclear explosion far out on the open ocean at dawn, seen from a great height: a blinding white and gold "
        "fireball under an immense towering mushroom cloud lit orange and pink from within, a perfect ring shaped shock wave "
        "racing outwards over the sea and blowing the clouds away. In the foreground the dark water reflects the glare. Tiny black "
        "silhouettes of warships against the light. Terrible and beautiful.",
}
TAGLI = {"v": ((768, 1360), (1440, 2560), "Tall vertical composition. "),
         "h": ((1360, 768), (2880, 1620), "Very wide horizontal panoramic composition. ")}

# Meno grandi degli altri sfondi: sul telefono si vedono a metà coperti dalla scheda, e sul web ogni immagine si scarica.
CAPITOLO = {"v": (1080, 1920), "h": (1920, 1080)}

NUVOLA = ("Digital matte painting with visible brushwork of one single isolated cumulus cloud, {forma}, centred on a "
    "completely flat, even, pure black studio backdrop with a wide black margin on every side. The cloud has soft "
    "edges, warm cream colour on its upper left sides and a cool blue-grey shaded underside.")
FORME = {"cloud_a": "a wide majestic heap with tall rounded towers",
         "cloud_b": "a long low horizontal bank with many small puffs",
         "cloud_c": "a compact round billowing mass"}

# ---------------------------------------------------------------- semi scelti dopo il controllo a occhio
SEMI = {"menu_sky_v": 7}
# ritocchi: riquadri (in pixel della bozza) dove il modello ha lasciato un segno che pare una scritta
RITOCCHI = {("vega", 1942): [(350, 1009, 381, 1028)], ("kofi", 1942): [(668, 458, 696, 498)],
             ("hangar_v", 1942): [(204, 790, 234, 812), (560, 790, 590, 812), (460, 781, 488, 799)],
             ("chapter_2_v", 1942): [(652, 1316, 754, 1360)], ("chapter_2_h", 1942): [(1262, 716, 1352, 768)],
             ("chapter_3_h", 1942): [(1276, 714, 1352, 764)]}
# toppe: (riquadro, asse) ricopre il riquadro con il suo riflesso rispetto alla verticale «asse» (scene simmetriche).
# Nell'hangar verticale toglie un aereo dipinto sull'acqua e una finta firma sul ponte.
CLONI = {("hangar_v", 1942): [((462, 700, 596, 840), 396), ((606, 1248, 748, 1320), 393)],
         # finte firme del pittore sul mare
         ("defeat_v", 1942): [((580, 1250, 760, 1354), (-200, 0))],
         ("defeat_h", 1942): [((74, 706, 164, 764), (110, 0)), ((1286, 710, 1340, 760), (-80, 0))],
         ("chapter_1_v", 1942): [((590, 1244, 752, 1356), (-200, 0))],
         ("flash_v", 1942): [((604, 1266, 756, 1356), (-598, 0))],
         ("chapter_4_h", 1942): [((1256, 704, 1352, 764), (-120, 0))],
         ("flash_h", 1942): [((80, 708, 154, 762), (-72, 0)), ((1296, 702, 1354, 760), (-72, 0))]}
# correzioni fatte dal modello stesso su un ritaglio della bozza (modifica con immagine di riferimento):
# (riquadro nella bozza, misura di lavoro, seme)
PORTAEREI = ("Repaint the aircraft carrier in this picture as a 1942 United States Navy aircraft carrier: a long, "
             "straight, flat wooden flight deck that is completely bare and empty, and one single small island "
             "superstructure at the middle of one side edge. Keep the sea, the wakes, the other ships, the light "
             "and the painting style exactly the same.")
MODIFICHE = {("menu_sky_v", 7): ((270, 752, 542, 1040), (896, 944), 11)}
# sagome da cancellare copiando più in là lungo l'asse della nave: (poligono nella bozza, spostamento della fonte).
# Toglie dai ponti delle portaerei gli aerei dall'aria moderna.
SAGOME = {("menu_sky_h", 1942): ([(587, 505), (607, 499), (621, 496), (634, 498), (633, 513), (663, 507), (678, 509), (681, 535), (673, 541), (697, 559), (693, 570), (659, 565), (635, 548), (607, 543), (587, 533)], (-36, 17)),
          ("victory_v", 1942): ([(373, 810), (400, 811), (427, 815), (443, 804), (459, 805), (461, 820), (491, 829), (489, 841), (460, 838), (432, 835), (427, 845), (403, 844), (407, 828), (372, 820)], (-173, 93))}


def lavori():
    d = {}
    for k, s in SOGGETTI.items():
        d[k] = dict(tipo="ritratto", testo=RITRATTO.format(luogo=LUOGHI.get(k, HANGAR)) + s, dim=(896, 1120), finale=(768, 960))
    for base, testo in SFONDI.items():
        for t, (bozza, finale, inizio) in TAGLI.items():
            stile = PITTURA if base == "defeat" else STILE
            d[f"{base}_{t}"] = dict(tipo="sfondo", testo=stile + inizio + testo, dim=bozza, finale=finale)
    for base, testo in CAPITOLI.items():
        for t, (bozza, _, inizio) in TAGLI.items():
            d[f"{base}_{t}"] = dict(tipo="sfondo", testo=PITTURA + inizio + testo, dim=bozza, finale=CAPITOLO[t])
    for k, forma in FORME.items():
        d[k] = dict(tipo="nuvola", testo=NUVOLA.format(forma=forma), dim=(1408, 704), finale=(1400, 700))
    for n, l in d.items():
        l["seme"] = SEMI.get(n, 1942)
    return d


# ---------------------------------------------------------------- codifica dei testi
def codifica(nomi):
    from diffusers import Flux2KleinPipeline
    from transformers import AutoTokenizer, Qwen3ForCausalLM
    tutti = lavori()
    da_fare = {n: tutti[n]["testo"] for n in nomi}
    da_fare["_portaerei"] = PORTAEREI
    tok = AutoTokenizer.from_pretrained(MODELLO, subfolder="tokenizer")
    enc = Qwen3ForCausalLM.from_pretrained(MODELLO, subfolder="text_encoder", dtype=TIPO, low_cpu_mem_usage=True).eval()
    (LAVORO / "emb").mkdir(parents=True, exist_ok=True)
    for n, testo in da_fare.items():
        t = time.time()
        with torch.inference_mode():
            e = Flux2KleinPipeline._get_qwen3_prompt_embeds(enc, tok, testo)
        torch.save(e.clone(), LAVORO / "emb" / f"{n}.pt")
        print(f"testo {n}: {time.time() - t:.0f}s", flush=True)
    del enc
    gc.collect()


# ---------------------------------------------------------------- generazione
_pipe = None


def pipe():
    global _pipe
    if _pipe is None:
        from diffusers import AutoencoderKLFlux2, Flux2KleinPipeline, Flux2Transformer2DModel, FlowMatchEulerDiscreteScheduler
        tr = Flux2Transformer2DModel.from_pretrained(MODELLO, subfolder="transformer", torch_dtype=TIPO)
        vae = AutoencoderKLFlux2.from_pretrained(MODELLO, subfolder="vae", torch_dtype=TIPO)
        sc = FlowMatchEulerDiscreteScheduler.from_pretrained(MODELLO, subfolder="scheduler")
        _pipe = Flux2KleinPipeline(sc, vae, None, None, tr, is_distilled=True)
    return _pipe


def emb(n):
    return torch.load(LAVORO / "emb" / f"{n}.pt", weights_only=True)


def genera_una(nome, seme, dim):
    g = torch.Generator("cpu").manual_seed(seme)
    with torch.inference_mode():
        return pipe()(prompt_embeds=emb(nome), width=dim[0], height=dim[1], num_inference_steps=4,
                      guidance_scale=1.0, generator=g).images[0]


def genera(nomi):
    """Nomi nella forma «nome» oppure «nome:seme» (per provare altri semi)."""
    tutti = lavori()
    (LAVORO / "raw").mkdir(parents=True, exist_ok=True)
    (LAVORO / "prev").mkdir(parents=True, exist_ok=True)
    for voce in nomi:
        n, _, s = voce.partition(":")
        l = tutti[n]
        seme = int(s) if s else l["seme"]
        t = time.time()
        im = genera_una(n, seme, l["dim"])
        im.save(LAVORO / "raw" / f"{n}_{seme}.png")
        p = im.copy()
        p.thumbnail((900, 900))
        p.save(LAVORO / "prev" / f"{n}_{seme}.jpg", quality=88)
        print(f"genera {n} seme {seme} {l['dim']}: {time.time() - t:.0f}s", flush=True)


# ---------------------------------------------------------------- finitura
def modifica(im, riquadro, misura, seme):
    """Rifà un ritaglio con il modello, lo rimette al suo posto con i bordi sfumati (una volta sola, poi si riusa)."""
    x0, y0, x1, y1 = riquadro
    deposito = LAVORO / "raw" / f"modifica_{x0}_{y0}_{x1}_{y1}_{seme}.png"
    if deposito.exists():
        nuovo = Image.open(deposito).convert("RGB")
    else:
        g = torch.Generator("cpu").manual_seed(seme)
        with torch.inference_mode():
            nuovo = pipe()(image=im.crop(riquadro).resize(misura, Image.LANCZOS), prompt_embeds=emb("_portaerei"),
                           width=misura[0], height=misura[1], num_inference_steps=4, guidance_scale=1.0,
                           generator=g).images[0]
        nuovo.save(deposito)
    nuovo = nuovo.resize((x1 - x0, y1 - y0), Image.LANCZOS)
    m = Image.new("L", nuovo.size, 0)
    m.paste(255, (24, 24, nuovo.width - 24, nuovo.height - 24))
    im.paste(nuovo, (x0, y0), m.filter(ImageFilter.GaussianBlur(10)))


def cancella(im, punti, spostamento, passate=10):
    """Ricopre il poligono con quello che sta a «spostamento» pixel di distanza, con il bordo appena sfumato."""
    dx, dy = spostamento
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).polygon(punti, fill=255)
    m = m.filter(ImageFilter.GaussianBlur(1.2))
    # a passi corti, come un timbro clone: ogni passata allunga il pulito di un altro tratto
    for _ in range(passate):
        im.paste(im.transform(im.size, Image.AFFINE, (1, 0, dx, 0, 1, dy), Image.BICUBIC), (0, 0), m)


def toppa(im, riquadro, asse, sfuma=10):
    """«asse» intero: riflesso rispetto a quella verticale; coppia (dx, dy): copia spostata di tanto."""
    x0, y0, x1, y1 = riquadro
    if isinstance(asse, tuple):
        dx, dy = asse
        fonte = im.crop((x0 + dx, y0 + dy, x1 + dx, y1 + dy))
    else:
        fonte = im.crop((2 * asse - x1, y0, 2 * asse - x0, y1)).transpose(Image.FLIP_LEFT_RIGHT)
    m = Image.new("L", fonte.size, 0)
    m.paste(255, (sfuma, sfuma, fonte.width - sfuma, fonte.height - sfuma))
    im.paste(fonte, (x0, y0), m.filter(ImageFilter.GaussianBlur(sfuma / 2)))


def copri(im, dim):
    """Ridimensiona (Lanczos) e taglia al centro fino a riempire esattamente «dim»."""
    k = max(dim[0] / im.width, dim[1] / im.height)
    im = im.resize((math.ceil(im.width * k), math.ceil(im.height * k)), Image.LANCZOS)
    x, y = (im.width - dim[0]) // 2, (im.height - dim[1]) // 2
    return im.crop((x, y, x + dim[0], y + dim[1]))


def grana(a, forza, seme=1942):
    r = np.random.default_rng(seme)
    n = r.normal(0, forza, a.shape[:2]).astype(np.float32)
    return np.clip(a + n[..., None], 0, 255)


def scurisci_basso(a, da, quanto, contrasto):
    """Dal punto «da» (frazione dell'altezza) in giù: più scuro, più freddo e meno contrastato, per i pulsanti."""
    H = a.shape[0]
    t = np.clip((np.linspace(0, 1, H, dtype=np.float32) - da) / (1 - da), 0, 1)
    t = (t * t * (3 - 2 * t))[:, None, None]
    fondo = np.array([20, 33, 46], np.float32)
    basso = a[int(H * da):].reshape(-1, 3).mean(0)
    liscio = basso + (a - basso) * (1 - contrasto * t)
    return liscio * (1 - quanto * t) + fondo * (quanto * t)


def alfa_nuvola(im):
    """La nuvola è dipinta su nero: l'opacità viene dalla luce, il colore si «s-moltiplica» (niente alone)."""
    from scipy import ndimage
    a = np.asarray(im.convert("RGB"), np.float32) / 255.0
    lum = a @ np.array([0.2126, 0.7152, 0.0722], np.float32)
    fondo = np.median(np.concatenate([lum[:8].ravel(), lum[-8:].ravel(), lum[:, :8].ravel(), lum[:, -8:].ravel()]))
    t = np.clip((lum - fondo - 0.015) / 0.42, 0, 1)
    alfa = t * t * (3 - 2 * t) * 0.4 + t * 0.6
    cuore = ndimage.binary_fill_holes(ndimage.binary_opening(alfa > 0.8, iterations=3))
    cuore = ndimage.gaussian_filter(ndimage.binary_erosion(cuore, iterations=6).astype(np.float32), 8)
    alfa = np.maximum(alfa, cuore)
    col = np.clip(a / np.maximum(alfa, 0.06)[..., None], 0, 1)
    # niente tagli netti contro il bordo del riquadro
    H, W = alfa.shape
    bx = np.clip(np.minimum(np.arange(W), np.arange(W)[::-1]) / (W * 0.04), 0, 1)
    by = np.clip(np.minimum(np.arange(H), np.arange(H)[::-1]) / (H * 0.05), 0, 1)
    alfa = alfa * (bx[None, :] * by[:, None])
    alfa[alfa < 0.012] = 0
    return Image.fromarray((np.dstack([col, alfa]) * 255 + 0.5).astype(np.uint8), "RGBA")


def finisci(nomi):
    """Nomi nella forma «nome» oppure «nome:seme»."""
    tutti = lavori()
    for voce in nomi:
        n, _, s = voce.partition(":")
        l = tutti[n]
        seme = int(s) if s else l["seme"]
        t = time.time()
        im = Image.open(LAVORO / "raw" / f"{n}_{seme}.png").convert("RGB")
        if (n, seme) in MODIFICHE:
            modifica(im, *MODIFICHE[(n, seme)])
        if (n, seme) in SAGOME:
            cancella(im, *SAGOME[(n, seme)])
        for riquadro, asse in CLONI.get((n, seme), []):
            toppa(im, riquadro, asse)
        for r in RITOCCHI.get((n, seme), []):
            im.paste(im.crop(r).filter(ImageFilter.MedianFilter(17)).filter(ImageFilter.GaussianBlur(0.6)), r[:2])
        if l["tipo"] == "ritratto":
            dest = USCITA / "portraits" / f"{n}.webp"
            a = np.asarray(copri(im, l["finale"]), np.float32)
            out = Image.fromarray(grana(a, 1.6).astype(np.uint8))
        elif l["tipo"] == "sfondo":
            dest = USCITA / f"{n}.webp"
            grande = copri(im, l["finale"]).filter(ImageFilter.UnsharpMask(radius=1.6, percent=70, threshold=2))
            a = np.asarray(grande, np.float32)
            if n.startswith("menu_sky"):
                a = scurisci_basso(a, 0.56, 0.38, 0.30)
            elif n.startswith("hangar"):
                a = scurisci_basso(a, 0.55, 0.55, 0.20)
            out = Image.fromarray(grana(a, 2.2).astype(np.uint8))
        else:
            dest = USCITA / f"{n}.webp"
            out = alfa_nuvola(im).resize(l["finale"], Image.LANCZOS)
        dest.parent.mkdir(parents=True, exist_ok=True)
        out.save(dest, "WEBP", quality=90, method=6)
        print(f"finito {dest.relative_to(RADICE)} {out.size} {dest.stat().st_size // 1024} KB: {time.time() - t:.0f}s", flush=True)


if __name__ == "__main__":
    comando, *nomi = sys.argv[1:] or ["tutto"]
    nomi = nomi or list(lavori())
    if comando in ("testi", "tutto"):
        codifica([n.partition(":")[0] for n in nomi])
    if comando in ("genera", "tutto"):
        genera(nomi)
    if comando in ("finisci", "tutto"):
        finisci(nomi)
