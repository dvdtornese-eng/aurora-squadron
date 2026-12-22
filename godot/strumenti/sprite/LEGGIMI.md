# Fabbrica degli sprite

Ogni mezzo è un file Python in `mezzi/`: forme in metri, livrea dipinta in 2D, e una scheda `META`. Blender (modulo `bpy`, gratuito,
solo CPU) dà luce e volume; nel gioco entrano solo immagini 2D. Nessun modello di altri: forme e livree sono nostre.

```bash
python3 -m venv /tmp/spr/venv && /tmp/spr/venv/bin/pip install bpy numpy pillow scipy OpenEXR   # Python 3.13
P=/tmp/spr/venv/bin/python
SPRITE_THREAD=1 $P prova.py zero_a6m2 0 30 -45 180          # prova veloce: /tmp/sprite-tmp/zero_a6m2.png (GIRA=1 lo mostra come in gioco)
SPRITE_THREAD=1 OUT=/tmp/sprite-tmp/v.png CAMP=32 $P vetrina.py zero_a6m2 38 24 900   # ritratto a tre quarti
SPRITE_THREAD=1 $P produci.py zero_a6m2                      # strisce finali e voce del manifest (SOLO=titan per un solo soggetto)
SPRITE_THREAD=2 VISTE=0,9 $P giostra.py wildcat_f4f          # prova di due viste dell'hangar; senza VISTE le fa tutte e 36
```

- `mezzi/livree2.py` — seconde livree di nemici già fatti: ridipinge il modulo di base senza cambiarlo. Dove si usano: `scripts/view/liveries.gd`.
- `tela.py` — dipingere la livrea: mimetiche, pannelli, portelli, insegne, fuliggine, graffi, invecchiamento. `sopra`, `sotto`, `lato`.
- `forme.py` — fusoliere, ali, cilindri, scatole smussate, prismi.
- `aereo.py` — motore stellare, ogiva, pilota, tettuccio, galleggianti, eliche.
- `banco.py` — luce, materiali, scatto. Le misure comuni stanno qui: non si cambiano per un solo mezzo.
- `produci.py` — in testa al file: che cosa scrive e l'elenco delle voci di `META`. Nessuna immagine supera i 4096 pixel.
- `giostra.py` — le viste dell'hangar.
- `volo.py` — gli aerei in virata del menu principale (`assets/ui/art/flight/`), circa due minuti l'uno.
- Navi e mezzi a terra si cuociono invece con `../arte/mezzi.py`.
- Esempi completi da imitare: `mezzi/zero_a6m2.py` e `mezzi/wildcat_f4f.py`.
- Un caccia nuovo si fa prima con `caccia_kit.py` (ala, livrea con coccarde, luci, scarichi, deriva), come `mezzi/hurricane_mk2.py` e
  `mezzi/dewoitine_d520.py`; le creature inventate partono da `mezzi/pesce_exo1.py`, che al posto dell'elica ha il getto (`jet` e `flame` nel manifest).
