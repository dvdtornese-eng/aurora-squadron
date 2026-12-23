# Contratto degli asset 2D

Il gioco è rigorosamente 2D: i modelli 3D servono solo a cuocere immagini, nel progetto Godot entrano soltanto PNG/WebP/OGG.

## Direzione artistica (dalla ART-DIRECTION del gioco)
Pacifico 1942, «cinematic 2D semi-realistico», qualità da gioco premium (riferimenti di livello: Sky Force Reloaded, 1945 Air Force,
Raiden, ma con materiali storici credibili). Mare #105784/#183B59, laguna #5BC3BE/#367C9B, sabbia neutra chiara, tetti grigio-blu/grigio-verde.
Dal capitolo 2 entrano mutanti, macchine e alieni, con gli stessi materiali credibili. Niente rosso-marrone dominante. Arancio caldo riservato a fuoco e armi. La sagoma si deve leggere a 40 px sul telefono:
contrasto forte tra ala, fusoliera e sfondo, bordo chiaro dal lato del sole, dettagli grandi (coccarde, bande, capottina) prima dei dettagli fini.
Alleati: blu-grigio/verde oliva US Navy, stelle bianche su tondo blu (senza rosso al centro, senza barre). Nemici: nessuna
nazione vera. La Marea Nera è antracite e arancio con l'onda nera; mutanti, macchine e alieni in `strumenti/bestiario/LEGGIMI.md`.

## Vista e luce
- Vista dall'alto ortografica, **muso verso l'alto** dell'immagine (−y), centro dell'immagine = centro di gioco.
- Sole in alto a sinistra (azimut 315° sullo schermo, elevazione circa 50°), luce calda; riempimento azzurro cielo. Ombra propria e
  occlusione dentro lo sprite sì; **ombra a terra no** (la disegna Godot dalla sagoma).
- Sfondo trasparente, alfa dritto, bordi puliti (niente alone scuro o bianco).

## Volume: mai più cartone (Davide, 23/12/2026)
Vale per tutto ciò che si vede in gioco: nemici, boss, pezzi, prigionieri, oggetti a terra.
- Si modella e si illumina (`strumenti/bestiario`, `strumenti/sprite`), mai disegnare a tratti nel codice né ritagliare sagome piatte.
- Almeno tre toni per massa (luce, mezza tinta, ombra), spessore che si vede (fianchi, orli tondi, pezzi sopra altri pezzi), materia riconoscibile.
- Lastre, ali e membrane sono bombate o a conca (`kit.piastra`, `gonfio`), le bende sono corpi, non nastri.
- Navi e carri hanno il bordo tondo (`Kit.cordone` in `strumenti/arte/mezzi_kit.py`): un ponte che arriva vivo al taglio sembra un cartoncino.
- Dopo ogni cottura: `python strumenti/bestiario/rilievo.py` scrive `piatto` nei manifest (parte del contorno che guarda dritta in su;
  dopo `mezzi.py` si rifà `rilievo.py mezzi`, i massi la scrivono da soli).
  `tests/collaudo/prova_volume.gd` rifiuta chi non ha la misura o supera 0,45. La misura non basta da sola: si guarda nel gioco, alla
  misura vera, accanto a un aereo dei piloti.

## Misure
- 1 unità = 1 pixel logico (campo largo 360). Gli sprite si cuociono a **4 px per unità** (`w` = lato logico del riquadro).
  I boss e le navi oltre 150 unità a 3 px per unità.
- Fogli orizzontali: N fotogrammi affiancati, tutti w×w (o w×h) uguali.
- **Rollio** degli aerei: 9 fotogrammi, da −40° a +40° (indice 4 = livellato; indice 0 = ala sinistra giù, cioè virata a sinistra).
- File in `assets/<categoria>/<nome>.png`; ogni cartella ha `manifest.json`:
  `{"nome": {"file": "...", "w": 52, "h": 52, "scale": 4, "frames": 9, "note": "..."}}`.
- Nessuna immagine oltre **4096 px per lato** (limite di molti telefoni).
- Campi in più per aerei e boss, tutti facoltativi: `normal` (normali per le luci), `roll` (giro completo, 60°…300°), `debris`
  (pezzi che si staccano), `damaged` (stesso foglio, danneggiato), `turret` (la torretta di una nave; per i boss quella distrutta è `<nome>_dead`),
  `engines` (dove mettere la gondola bruciata), `exhausts` (fiamme di notte), `smoke` (fumaiolo della locomotiva). Li legge `SpriteLibrary`; regole di stile in `docs/ART-BIBLE-2D.md`.
- Gli script che cuociono stanno in `strumenti/arte/` e `strumenti/sprite/` (aerei) e si possono rilanciare; ogni risorsa esterna si scrive in `docs/CREDITI.md`
  (autore, licenza, link, modifica), copiando la riga da `CREDITS.md` del repository `dvdtornese-eng/aurora-pacific` se arriva dal gioco 3D. Mai licenze NC o ND.
