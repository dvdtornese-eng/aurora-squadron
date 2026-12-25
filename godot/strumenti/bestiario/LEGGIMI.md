# Bestiario: nemici e boss inventati

Macchine dei predoni, mutanti, robot e alieni si costruiscono con forme semplici in Blender (modulo `bpy`, gratuito, solo CPU) e si cuociono in
immagini 2D. Le parti che si muovono (rotori, ali, zampe, tentacoli, torrette, luci) sono immagini a parte: le muove il gioco, così un nemico
vive senza fogli pesanti. Tutto è nostro, nessun modello di altri.

```bash
python3 -m venv /tmp/spr/venv && /tmp/spr/venv/bin/pip install bpy numpy pillow scipy OpenEXR      # Python 3.13
P=/tmp/spr/venv/bin/python
SPRITE_THREAD=1 $P cuoci.py marea hornet --prova     # pochi secondi: /tmp/bestiario/hornet.png, col rig montato e girato come in gioco
SPRITE_THREAD=1 $P cuoci.py marea hornet             # immagini finali e voce del manifest in assets/
```

- `kit.py` vernici (`Vernici`, `vernice`, `metallo`, `pelle`, `velo`, `lucido`, `acceso`) e forme (`scafo`, `piastra`, `scatola`, `cil`, `palla`,
  `tubo`, `ala`, `carne`, `ventola`, `emblema`, `spina`, `bozzi`), più le figure piatte `rotore` e `alone`. `spec=True` fa anche il gemello a sinistra.
- `cuoci.py` in testa al file: voci di `@soggetto` e `@figura`, uso, prova.
- `piastra` non è mai piatta: cima a cuscino e orlo tondo (`gonfio < 0` = a conca, per le membrane). Forme e tubi messi dopo, sopra
  una lastra, salgono con la sua pancia (`alza`), così occhi e canne restano in vista.
- `rilievo.py` dopo ogni cottura (regola «mai più cartone», `docs/CONTRATTO-ASSET.md`).
- `prigionieri.py` gabbie, zattera, piazzola e chi chiama aiuto (`assets/enemies/rescue`).
- `armi.py` casse e razzi, `poteri.py` drago, ghiaccio e petalo delle mosse speciali (`assets/effects/armory`).
- `stracci.py` la stoffa e la corda che sventolano dagli zombie (`assets/zombies`, disegnate da `scripts/view/rags_layer.gd`).
- `pezzi.py` pezzi comuni: `rotor3`, `rotor5` (40 unità di diametro), `rotor_big` (100), `glow_orange/green/red/cyan/violet` (16).
- `marea.py` capitolo 1, `mutazione.py` capitolo 2, `macchine.py` capitolo 3, `invasione.py` capitolo 4. Prima cuoci `pezzi`, una volta sola.
- Dopo la cottura: `godot --headless --path <copia> --import`, poi `../sprite/importa.py`, poi di nuovo `--import`.

## Misure
Unità di gioco: il campo è largo 360, un caccia è largo 40. Nel kit x va a destra, **y verso l'alto dell'immagine**, z verso chi guarda.
- **Nemici** (`verso=-1`, di base): muso verso +y. Il gioco li gira col muso verso il basso; la luce è già cotta per quel verso.
- **Boss** (`verso=1`): si disegnano come si vedono, col muso verso −y (il giocatore è in basso). `pxu=3`.
- Il soggetto non deve toccare il bordo del riquadro `w` × `h`, che è centrato sull'origine. Nessun foglio oltre 4096 pixel.
- Rollio: 5 pose (−34, −17, 0, 17, 34) per chi vola inclinandosi; `virate=(0,)` per chi non si inclina (sfere, dischi, meduse, mezzi a terra, boss).

## Parti che si muovono (`rig`)
Lista di pezzi. Coordinate del gioco: x a destra, **y verso il basso**, origine al centro del soggetto col muso in alto (nei boss: come si vede).
Comuni: `sprite`, `x`, `y`, `z` (altezza: chi sta in alto si sposta quando il corpo rolla), `scala`, `angolo` (gradi, orari), `specchio=True` (gemello
a sinistra: ribalta disegno e rotazioni), `sotto=True` (disegnato sotto il corpo), `somma=True` (luce che si aggiunge), `ritmo` (giri o battiti al
secondo), `fase` (0–1), `ampiezza`.

| `moto` | Che fa |
|---|---|
| `fermo` | resta dov'è |
| `gira` | gira su sé stesso: rotori, dischi, anelli, lame |
| `batte` | si accorcia in larghezza e torna: ali che battono (`ampiezza` 0–0,9) |
| `ondeggia` | oscilla di ±`ampiezza` gradi attorno al perno: code, antenne, chele, pinne |
| `pulsa` | cresce e cala di `ampiezza`: cuori, sacche, luci |
| `passo` | come `ondeggia`, ma segue la strada fatta: zampe. Zampe vicine con `fase` 0 e 0,5 |
| `mira` | punta il giocatore: torrette e occhi (disegnate con la canna verso +y del kit) |
| `scorre` | striscia che si ripete e avanza con la strada fatta: cingoli. `lungo` in unità, `ritmo` = quanto corre |
| `spara` | si accende quando spara, poi si spegne: vampe, occhi, bobine |
| `frusta` | striscia flessibile: tentacoli, code. Lo sprite è orizzontale, **radice a sinistra e punta a destra**; `lungo` in unità, `angolo` 0 = verso destra, 90 = verso il basso |

Il pezzo che gira attorno a un punto diverso dal suo centro ha `perno=(x, y)` nella sua scheda: è il punto dell'immagine (y verso il basso, dal centro)
che si aggancia a `x, y` del rig. Nei boss `parte=i` lega un pezzo alla parte i del boss: quando si rompe, il pezzo sparisce (o diventa `morto`).

## Stile
- Prima la sagoma: si deve riconoscere a 40 pixel, scura, su mare, sabbia e giungla. Poi due o tre segni grandi, poi la grana.
- Una tinta di famiglia e **un solo** colore acceso: Black Tide antracite e arancio; mutanti verde bile e viola livido con luci verde acido;
  macchine bianco sporco e grigio con luci rosse; alieni nero-viola iridescente con luci ciano e viola.
- I colpi nemici sono arancio e rosso: niente grandi superfici accese dove passano.
- Niente nazioni, stemmi, sigle o reparti veri. Niente sangue o budella: i mutanti sono strani e belli, non splatter.
