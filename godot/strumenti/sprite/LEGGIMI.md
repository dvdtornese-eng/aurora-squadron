# Fabbrica degli sprite

Ogni mezzo è un file Python in `mezzi/`: forme in metri, livrea dipinta in 2D, e una scheda `META`. Blender (modulo `bpy`, gratuito,
solo CPU) dà luce e volume; nel gioco entrano solo immagini 2D. Nessun modello di altri: forme e livree sono nostre.

```bash
python3 -m venv /tmp/spr/venv && /tmp/spr/venv/bin/pip install bpy numpy pillow scipy OpenEXR   # Python 3.13
P=/tmp/spr/venv/bin/python
SPRITE_THREAD=1 $P prova.py wildcat_f4f 0 30 -45 180          # prova veloce: /tmp/sprite-tmp/wildcat_f4f.png (GIRA=1 lo mostra come in gioco)
SPRITE_THREAD=1 OUT=/tmp/sprite-tmp/v.png CAMP=32 $P vetrina.py wildcat_f4f 38 24 900   # ritratto a tre quarti
SPRITE_THREAD=1 $P produci.py wildcat_f4f                      # strisce finali e voce del manifest (SOLO=husk per un solo soggetto)
SPRITE_THREAD=2 VISTE=0,9 $P giostra.py wildcat_f4f          # prova di due viste dell'hangar; senza VISTE le fa tutte e 36
```

- `tela.py` — dipingere la livrea: mimetiche, pannelli, portelli, insegne, fuliggine, graffi, invecchiamento. `sopra`, `sotto`, `lato`.
- `forme.py` — fusoliere, ali, cilindri, scatole smussate, prismi.
- `aereo.py` — motore stellare, ogiva, pilota, galleggianti, eliche, tettuccio (solo vetro, mai un telaio: `docs/ART-BIBLE-2D.md`).
- `banco.py` — luce, materiali, scatto. Le misure comuni stanno qui: non si cambiano per un solo mezzo.
- `produci.py` — in testa al file: che cosa scrive e l'elenco delle voci di `META`. Nessuna immagine supera i 4096 pixel.
- `rifinitura.py` — ultima mano ai fogli degli aerei dopo `produci.py`: lamiere più nette e riflessi del sole. Si dà una volta sola, sugli originali.
- `giostra.py` — le viste dell'hangar. A terra non c'è nessuno a bordo (`A.A_BORDO = False`): si vedono sedili vuoti. In volo e nel menu il pilota c'è.
- `volo.py` — gli aerei in virata del menu principale (`assets/ui/art/flight/`), circa due minuti l'uno.
- `SOLO_POSTO=<cartella delle immagini di prima>` in `giostra.py` e `volo.py`: rifà solo il posto di guida e lo innesta nelle foto già fatte (tettuccio, pilota). Hangar in un minuto e mezzo ad aereo invece di cinque.
- Qui nascono gli aerei dei piloti e gli zombie. I nemici e i boss della campagna si fanno in `../bestiario/`, navi e mezzi a terra con `../arte/mezzi.py`.
- Esempi completi da imitare: `mezzi/wildcat_f4f.py` e `mezzi/zombie.py`.
- Un caccia nuovo si fa prima con `caccia_kit.py` (ala, livrea con coccarde, luci, scarichi, deriva), come `mezzi/hurricane_mk2.py` e
  `mezzi/dewoitine_d520.py`; le creature inventate partono da `mezzi/pesce_exo1.py`, che al posto dell'elica ha il getto (`jet` e `flame` nel manifest).
