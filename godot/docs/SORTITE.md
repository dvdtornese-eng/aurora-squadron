# La campagna lunga: i voli brevi

Davide, 22/12/2026: adattare Candy Crush Saga «come filosofia di gioco», senza caramelle. 23/12: «una campagna lunghissima di quadri (modello
candy crush saga e metal slug)». Il gioco resta uno sparatutto verticale: cambia il giro. Il quadro completo è in `SPECIFICA.md`.
Nel codice un volo si chiama ancora `sortie`; chi gioca legge **MISSION**. Nel menu i modi sono due, **CAMPAIGN** (questi voli) e **ZOMBIE**; la campagna di prima si apre da dentro CAMPAIGN, pulsante **CHAPTERS**.

## Come si gioca
- **Ogni posto ha dieci voli**, e ogni capitolo almeno cinque posti (220 voli, 22 posti). Ognuno dura circa un minuto e dice l'obiettivo prima di
  decollare. I posti aggiunti stanno in coda a `Sorties.NUMBERING` (Sakura Castle, voli 201-210; Black Sail Reef, pirati e Kraken, 211-220): in
  mappa stanno dove dice il loro capitolo.
- **Raggiunto l'obiettivo il volo finisce subito.** La strada e la corazza risparmiate diventano punti; poi il **gran finale**: bombe e missili
  rimasti scoppiano da soli, uno dopo l'altro, e i punti salgono.
- **Stelle.** La prima è l'obiettivo, la seconda e la terza sono soglie di punti. Non si perdono mai: per aprire il volo dopo ne basta una.
  Le soglie si leggono senza il moltiplicatore della difficoltà, così in facile valgono uguale.
- **Finita la strada senza obiettivo** l'aereo torna a casa e si legge quanto mancava. Si rifà subito: niente attese, vite a tempo o acquisti.
- **La decina di ogni posto** ha sempre lo stesso respiro (`SPECIFICA.md`, 6.3): si comincia facile, un mezzo boss al quinto, il volo più duro al
  nono, il boss del posto al decimo. Dopo uno difficile ne viene uno facile, e ognuno presenta al massimo un nemico nuovo.
- **Due voli dello stesso posto** non hanno mai insieme lo stesso tratto di mappa, la stessa luce e lo stesso obiettivo.
- Il primo volo di un capitolo comincia con la storia, finché non lo si vince. L'ultimo volo della mappa finisce con il telegramma del comando.
- **Aerei.** Dodici voli portano un aereo nuovo (`Garage.FLEET_AT`): la mappa mostra il ritratto del pilota accanto al volo, la scheda e il
  risultato dicono quale aereo è. Chi giocava già prima dell'officina li ha tutti e non vede premi.
- Monete e potenziamenti valgono come sempre. Primati, registro, ripresa e classifica del sito del volo lungo non si toccano.
- **Tutto aperto finché il gioco è in prova** (`game/everything_open` in `project.godot`): ogni volo, quadro, bonus, aereo e pezzo d'officina si apre dall'avvio, senza lucchetti, e la mappa ha i salti di dieci. I progressi si salvano lo stesso. Si mette a falso quando Davide dice che il gioco è pubblicabile (insieme alla prima regola di `_prova` in `tests/collaudo/prova_sortite.gd`).
  Finché è acceso nei progressi non si scrive niente. **Prima di aprire il gioco a tutti va tolto**: oggi entrano solo gli amministratori.

## Dove sta
| Cosa | Dove |
|---|---|
| I voli, scritti a mano: obiettivo, impegno, luce, regola speciale, copione | `scripts/sorties/sortie_book.gd` |
| Quantità, soglie delle stelle, punto di partenza e grado, misurati | `scripts/sorties/sortie_tuning.gd`, **scritto da `tools/tara_voli.py`** |
| Regole comuni, obiettivi, scheda di volo (`Sorties.card`) | `scripts/sorties/sorties.gd` |
| Volo: contatori, regola speciale, vittoria, gran finale, stelle | `scripts/sorties/sortie.gd` (`sim.sortie`, nullo altrove) |
| Ordine dei posti | `places` nelle schede di `data/chapters/` |
| I posti che il volo lungo non ha | `data/stages/stage_21.tres` … `stage_26.tres` |
| Le luci: alba, giorno, tramonto, notte, tempesta | `scripts/environments/scenery_light.gd` |
| Salvataggio | `Profile.sortie_stars` e `sortie_best`, con chiave il numero del volo: i numeri non si cambiano |
| Mappa, risultato, contatori in volo | `scripts/ui/sorties_screen.gd` e `sortie_map.gd`, `sortie_result_screen.gd`, `hud/hud_sortie.gd` |
| I quadretti della mappa | `assets/ui/saga/`, fotografati dal terreno vero con `tools/mappa_luoghi.gd` |

## Aggiungere un posto
Il numero di un volo è la chiave dei salvataggi; la sua posizione sulla mappa è un'altra cosa.
- `Sorties.NUMBERING` elenca i posti nell'ordine degli id, dieci per riga: un posto nuovo si aggiunge **in fondo** (i suoi voli prendono gli id dopo).
- Dove sta sulla mappa lo dice `places` nel capitolo. `number(id)` è il «MISSION n» che si legge; `at`, `before`, `after` e `last` camminano sulla mappa.
  Chi scorre i voli in ordine di gioco usa questi, non `id + 1`.
- La riga in `SortieBook.PLACES` va in fondo anche lì, la miniatura `place_NN` nel pacco `saga`, poi `tara_voli.py --voli`.
- Un posto aggiunto in mezzo non toglie niente a chi era già più avanti: non pesa sui gradi né sugli aerei, che si contano sui posti di prima.

## Scrivere un volo
Una riga di `SortieBook.PLACES`: `[obiettivo, impegno, luce, regola, copione]`.
- **Obiettivo**: `squads`, `coins`, `any`, `rocks`, `combo`, `cages`, `escort`, `defend`, `end`, `down:nemico`, `boss` (quello del posto),
  `boss:nome` (uno che ritorna con meno vita), `duel` (i due del posto uno dopo l'altro). Due parole separate da uno spazio: servono tutt'e due.
- **Impegno**: `E`, `M`, `H`. **Luce**: una di `SceneryLight.ALL`. **Regola**: `guns`, `bombs`, `missiles` o niente.
- **Copione**: le azioni di `Screenplay`, come nelle schede dei quadri. `debut:nome` presenta un nemico, `foe:nome:3` ne chiede uno preciso.
Poi si tara e si lancia la prova.

## Tarare
Le quantità non si scrivono a occhio. Su una **copia** del progetto già importata:

```bash
GODOT=~/godot/godot python3 tools/tara_voli.py /percorso/copia tratti conta prova prova --voli 31-40
```
`tratti` cerca da dove far partire ogni volo, `conta` misura quante cose si riescono a fare, `prova` fa volare un principiante e un giocatore medio,
scrive le soglie delle stelle e corregge chi è fuori misura: quantità, gradino di difficoltà o vita del boss, che deve cadere in un volo breve.
Ogni `prova` in più rifà solo i voli corretti; `--solo-stelle` misura senza correggere. Alla fine si riporta nel repository `sortie_tuning.gd`.
Bersagli: un volo facile lo vince un principiante almeno 9 volte su 10; uno difficile un giocatore medio da 5 a 8; la terza stella 1 volta su 4 circa.
Il giocatore simulato mira meglio di una persona: gli obiettivi vanno confermati da chi gioca davvero.

`res://tests/collaudo/prova_sortite.gd` controlla le regole; con `-- passo=1` li vola tutti, senza un campione.

## Il web
La mappa e i posti del capitolo 1 stanno nel pacco `saga`, che arriva subito dopo quello del menu; gli altri posti nei pacchi dei capitoli. Se un
posto non è ancora arrivato al suo posto si vedono il colore del capitolo e le nuvole. `tests/platforms/prova_pacchi.sh` li vola tutti con i soli
pacchi del loro capitolo.
