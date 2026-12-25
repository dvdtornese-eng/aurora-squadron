# La campagna

Davide, 22/12/2026: Candy Crush Saga «come filosofia di gioco», senza caramelle. 23/12, dopo averla provata con 220 voli da un minuto: «bisogna
fare i quadri un po' più difficili», «più varietà all'interno della stessa campagna», «tanti tipi di stage diversi» e «pochi quadri per ogni stage
che però abbiano un loro significato nel gioco e nella storia», «non è detto che devi esserci un mostro in ogni quadro», «un crescendo lento e
delicato» deciso da un algoritmo «autonomo per il gioco». I quadri che finiscono appena cominciati «non hanno molto senso».

Nel codice un quadro si chiama ancora `sortie`; chi gioca legge **MISSION**. Nel menu i modi sono **CAMPAIGN** e **ZOMBIE**; la campagna a capitoli non si
apre più dai menu (24/12/2026).

## Come si gioca
- **50 quadri in 22 posti**, due o tre per posto, ognuno di due minuti e mezzo circa. Ogni quadro ha un nome, un tipo e un pezzo di storia; quelli
  di un posto si leggono di seguito. Il boss c'è in 13 quadri su 50, solo dove la storia lo porta.
- **Un quadro non si interrompe mai prima della fine**: l'obiettivo è arrivare in fondo (o abbattere il boss, o salvare qualcuno).
- **Tre stelle**, ognuna con il suo perché, lette prima del decollo e seguite in volo: il quadro finito, gli ordini compiuti, pochi colpi presi.
  Non si perdono mai: per aprire il quadro dopo basta la prima.
- **Tipi** (`SortieBook.TYPES`): pattuglia, incursione, salvataggio, corsa al tesoro, scorta, difesa, tempesta di massi, tutta manetta, incursione al
  buio, armi mute, temporale, caccia all'asso, il percorso di guerra, resa dei conti. Due quadri vicini non hanno mai lo stesso tipo.
- **Svolte** (`Twist`): per un tratto cambia una regola del volo. La strada corre, si spengono le luci, il cannone si inceppa e va piano (mai muto), cadono fulmini.
- **L'asso** arriva una volta sola, resta mezzo minuto e se ne va: ha nome, vita e una sua voce. Prenderlo vale l'ordine.
- **Aerei.** Dodici quadri portano un aereo nuovo (`Garage.FLEET_AT`). Monete e potenziamenti valgono come sempre.
- **Tutto aperto finché il gioco è in prova** (`game/everything_open` in `project.godot`): ogni quadro, bonus, aereo e pezzo d'officina si apre
  dall'avvio, e i progressi si salvano lo stesso. Si mette a falso quando Davide dice che il gioco è pubblicabile, insieme alla prima regola di
  `_prova` in `tests/collaudo/prova_sortite.gd`.

## La scala (`scripts/campaign/ladder.gd`)
Davide, 24/12/2026: «la varietà delle armi avversarie va aggiunta quadro dopo quadro capitolo dopo capitolo altrimenti diventa una zuppa senza
senso», e le sue armi e i bonus «sono premi per ogni capitolo che arrivano e si sommano a quelli di prima in un crescendo graduale e misurato».
Tutto sta in una tabella sola, `Ladder`; `n` è il «MISSION n» che si legge.

| Capitolo | I nemici imparano (dal quadro) | Chi gioca vince (finendo il quadro) |
|---|---|---|
| Pacific, 1-15 | solo puntini rossi (1), bolidi che accelerano (3), razzetti che curvano (6), mine che si spaccano (8), raggi (13) | THUNDER ROCKETS (5), WINGMEN (15) |
| Mutation, 16-28 | melma che ondeggia (16), pungiglioni (18), colpi che svaniscono (22), palle di cannone (24) | DRAGON FLAME (23), TESLA COIL (28) |
| Machines, 29-39 | seghe che curvano (29), saette che accelerano (31), raggi che girano (34) | SOLAR LASER (35), LONGER WEAPONS (39): ogni arma dura un terzo in più |
| Invasion, 40-50 | plasma che ondeggia (40), cristalli che si spaccano (44) | FOUR WINGMEN (45): i gregari diventano quattro |

- **Il puntino rosso resta la base**, per tutti e fino alla fine: è di forma diversa una scarica su quattro nel primo capitolo, su tre nel secondo e nel
  terzo, su due nell'ultimo (`ONE_IN`). In un quadro si incontrano al massimo tre o quattro forme oltre al puntino, le più nuove (`AT_ONCE`).
- **Le casse** prima del quadro 6 non arrivano; poi sono sempre più fitte (`CRATE_EVERY`). Nel quadro dopo un premio la prima cassa è quella nuova.
- Conta **il posto del quadro**, non i progressi di chi gioca: così col gioco tutto aperto un quadro avanzato ha già i premi che lo precedono.
- Il premio si legge prima di partire, sulla scheda del quadro, e nel risultato. NON-STOP segue la stessa scala, posto per posto; gli zombie no.
- Bonus lasciati dai nemici, bombe, missili e mosse speciali ci sono dal primo quadro.

Le regole le controllano `prova_fuoco.gd` e `prova_arsenale.gd`. Spostare un gradino cambia la difficoltà: si rifà il taglio.

## La difficoltà
La decide il gioco, in gradi da 1 a 11 (`Pacer`). Tre pezzi che si sommano:

| Pezzo | Che cosa fa | Dove |
|---|---|---|
| Il disegno | una curva che sale piano dal primo all'ultimo quadro, con un respiro all'inizio di ogni posto | `Pacer.authored` |
| Il taglio | corregge ogni quadro finché un giocatore medio simulato fa la fatica prevista in quel punto | `SortieTuning.TRIM`, scritto da `tools/tara_voli.py` |
| Il passo | si sposta con chi gioca, dopo ogni volo, e resta nel profilo (uno per facile, normale e asso) | `Pacer.learn`, `Profile.pace` |

**Il voto.** Ogni volo prende un voto da 0 a 1: 1 senza un graffio, 0,55 vinto per un soffio, sotto 0,45 perso, secondo la strada fatta
(`Pacer.read`). A ogni punto della campagna se ne aspetta uno (`Pacer.target`): da 0,88 all'inizio a 0,64 alla fine. È lo stesso metro per il taglio
e per il passo: voto più alto, il gioco si fa più duro; più basso, più dolce. Mai più di 0,8 gradi in un volo, e dal disegno al massimo 5 gradi in su e 5 in giù.
Le prime volte impara in fretta, poi si muove piano; chi perde di fila lo stesso quadro trova sollievo in più.
Campagna intera simulata il 24/12/2026, con la scala di armi e colpi (4 partite, 50 quadri, giocatore finto): principiante, medio ed esperto vincono
93, 95 e 98 tentativi su 100. Non è una persona vera: serve a confrontare una taratura con la prossima.
Sotto il primo grado la difficoltà interna si ferma a zero: fino al 24/12 diventava negativa, la pausa fra due colpi non era più un numero e a chi
perdeva spesso il cielo si riempiva di colpi (lo controlla `prova_sortite`, «col passo più dolce»).

**Che cosa cambia con il grado.** Cadenza dei colpi (`HEAT`), quanto reggono i nemici (`HIDE`), quante riserve entrano a dare man forte (`CROWD`), più
velocità e andatura come nei capitoli. Contro i boss: vita e furia. Copione, ordini e posto dei nemici non cambiano: chi riprova ritrova il suo quadro.
Le riserve (`Screenplay`, azione `reserve`) sono sempre le stesse e non contano negli ordini.

**Niente cielo vuoto** (`Filler`). Quando non c'è nessuno in campo e il copione non porta nessuno a breve entra una squadriglia leggera di aerei già
conosciuti: arriva a chi ripulisce in fretta e, come le riserve, non conta nelle quantità degli ordini. I silenzi voluti restano: `lull`, le corse,
il respiro dopo una svolta, gli ultimi secondi prima dell'allarme. Prima si arrivava a 15 secondi senza nessuno. Lo misura `tests/collaudo/prova_ritmo.gd`.

**Si combatte dove si vede** (`Combat.REACH_TOP`). I colpi del giocatore si fermano sotto la striscia di punti e ordini: nei primi quadri metà dei
nemici cadeva lì dietro, senza che nessuno li vedesse. Con un boss arrivano ovunque. Se la striscia cambia altezza si cambia quella riga.

**Facile, normale, asso** si applicano sopra a tutto questo.

## Dove sta
| Cosa | Dove |
|---|---|
| I quadri, scritti a mano: nome, tipo, storia, ordini, luce, copione | `scripts/sorties/sortie_book.gd` |
| Taglio e punto di partenza sulla mappa, misurati | `scripts/sorties/sortie_tuning.gd`, **scritto da `tools/tara_voli.py`** |
| Quantità degli ordini, contate sul copione; scheda di volo (`Sorties.card`) | `scripts/sorties/sorties.gd` |
| Volo: contatori, asso, vittoria, stelle | `scripts/sorties/sortie.gd` (`sim.sortie`, nullo altrove) |
| Difficoltà | `scripts/campaign/pacer.gd` |
| Svolte: regole e disegno | `Twist`, `TwistLayer` |
| Ordine dei posti | `places` nelle schede di `data/chapters/` |
| Le luci: alba, giorno, tramonto, notte, tempesta | `scripts/environments/scenery_light.gd` |
| Salvataggio | `Profile.sortie_stars` e `sortie_best`, con chiave il numero del quadro |
| Scelta del quadro, risultato, contatori in volo | `scripts/ui/sorties_screen.gd` e `sortie_trail.gd`, `sortie_result_screen.gd`, `hud/hud_sortie.gd` |
| I luoghi dall'alto, per le scene fra un posto e l'altro | `assets/ui/saga/`, fotografati dal terreno vero con `tools/mappa_luoghi.gd` |

## Scrivere un quadro
Il numero è **posto × 10 + posizione nella lista** (21, 22, 23) ed è la chiave dei salvataggi: un quadro nuovo va in coda al suo posto. La posizione
sulla mappa è un'altra cosa: `number(id)` è il «MISSION n» che si legge, `at`, `before`, `after` e `last` camminano sulla mappa.
Campi in `SortieBook.PLACES`: `name`, `type`, `brief`, `calls` (chi parla e quando), `orders` (uno o due), `main` se non è «arriva in fondo», `script`.
Le parole ammesse sono in testa al file; `debut:nome` presenta un nemico, `foe:nome:3` ne chiede tre, `@dark … @clear` è una svolta, `@ace` l'asso.
Poi, su una **copia** del progetto già importata:

```bash
export GODOT=~/godot/godot
python3 tools/tara_voli.py /percorso/copia tratti --voli 21,22,23     # da dove far partire ognuno: strade per i camion, mare per le navi
python3 tools/tara_voli.py /percorso/copia taglio                     # la fatica giusta per tutti, una quindicina di minuti
python3 tools/tara_voli.py /percorso/copia misura --voli 21,22,23     # com'è: vittorie, colpi presi, ordini finiti
python3 tools/tara_voli.py /percorso/copia campagna --partite 4       # la campagna intera, con il passo che impara
```
`tratti` e `taglio` scrivono `sortie_tuning.gd` nella copia: si riporta nel repository. Il taglio si rifà anche quando cambiano nemici, armi o comandi.
Un **posto** nuovo vuole anche la sua scena (`docs/CAMPAGNA.md`, «Le scene»), `places` nel suo capitolo e la miniatura `place_NN` nel pacco `saga`.

`res://tests/collaudo/prova_sortite.gd` controlla le regole; con `-- passo=1` vola tutti i quadri.

## Quello che le misure non dicono
Il giocatore simulato schiva e mira in modo regolare: serve a mettere i quadri in fila e a scoprire gli scalini, non a sapere se ci si diverte. Il
giudizio è di chi gioca; il passo serve proprio a correggere la differenza.

## La schermata della campagna
Davide ha voluto un'illustrazione a tutto schermo con i quadri in diagonale, non una mappa che sale. `SortieTrail` divide ogni capitolo in **scene**:
posti vicini, al massimo cinque quadri (`PAGES`). Ogni scena è un'inquadratura della stessa illustrazione (`LOOKS_TALL` per il telefono dritto,
`LOOKS_WIDE` per gli schermi larghi): passando da un quadro all'altro l'immagine si sposta e rimbalza, a fine scena scivola nella prossima, a fine
capitolo cambia. Avanti e indietro: frecce accanto a LAUNCH, sinistra e destra con LAUNCH scelto, L1 e R1, Pag su e Pag giù, strisciata, rotella, i
numeri romani per i capitoli. In pausa e nel risultato le stesse frecce fanno partire subito il quadro prima o quello dopo. Un posto in più entra da solo in una
scena; se un capitolo passa da tre scene a quattro serve una quarta inquadratura, altrimenti si ripete l'ultima.

## Il web
L'illustrazione del capitolo 1 sta nel pacco `saga`, che arriva subito dopo quello del menu; le altre in `charts`, e finché non arrivano si vede il
cielo del menu. I luoghi dall'alto (`assets/ui/saga/place_NN`), usati dalle scene, stanno nei pacchi dei loro capitoli, tranne i due della
prima scena, in `saga`. I quadri del
primo posto partono prima che `chapter_1` arrivi: quello che usano sta nel pacco comune. `tests/platforms/prova_pacchi.sh` vola tutti i quadri con i
soli pacchi del loro capitolo.
