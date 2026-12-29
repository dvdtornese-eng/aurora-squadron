# Partite per due (TWO PLAYERS)

Una campagna breve di dieci partite fatte apposta per due. Si aprono dal menu; con la campagna non hanno in comune né stelle né primati.
Sullo schermo sono missioni come le altre: stessa mappa, stessi nomi, stessi pulsanti (`INTERFACCIA.md`, «Nomi comuni»).

## Le dieci partite
| N. | Nome | Che cosa si fa in due |
|---|---|---|
| 1 | LIVE WIRE | vicini, un filo elettrico unisce gli aerei: chi ci finisce contro cade |
| 2 | TWO KEYS | un anello blu e uno arancione, uno a testa: tenuti insieme aprono la serratura |
| 3 | TREASURE RACE | gara di monete: il più ricco ha la corona, chi è dietro guadagna doppio |
| 4 | HOT POTATO | una bomba accesa che raddoppia i colpi: ci si tocca per passarla; ogni quattro passaggi parte da sola |
| 5 | SWORD AND SHIELD | uno spara per due, l'altro para e rimanda i colpi; poi ci si scambia |
| 6 | YOUR COLOR, MY COLOR | i bersagli blu cadono sotto al blu, gli arancioni sotto all'arancione |
| 7 | THE NET | una rete fra i due aerei prende i marinai che scendono col paracadute |
| 8 | ONE LANTERN | al buio, uno fa luce e l'altro spara; la lanterna si passa toccandosi |
| 9 | THE TWINS | due assi, Castor e Pollux: vanno abbattuti entro sette secondi l'uno dall'altro |
| 10 | TOGETHER | il Kraken: da soli lo si graffia; coi due anelli si accende il filo e lo si colpisce davvero |

Durano un minuto e mezzo circa (la 9 meno di uno). Ognuna ha un luogo e una luce diversi.

## Regole comuni
- Tre tacche di corazza a testa. Chi cade resta in una bolla: l'altro la tocca e lo libera (+punti). Si perde solo se si cade in due.
- Tre stelle: arrivare in fondo, l'ordine della partita, poche cadute. Alla fine i numeri di P1 e di P2 e le medaglie:
  SHARPSHOOTER, COIN KING, GUARDIAN ANGEL, e UNSINKABLE PAIR se non cade nessuno.
- Senza un amico collegato P2 lo guida il computer (`copilot.gd`), che conosce la regola di ogni partita. Se l'amico si collega in
  volo il computer gli lascia l'aereo; se si scollega lo riprende.
- Monete ed esperienza restano. Voli, missioni, primati, gradi e classifica del sito non cambiano.
- Ogni partita si apre vincendo quella prima; finché il gioco è in prova (`game/everything_open`) sono tutte aperte.

## Difficoltà
`DuoBook.MATCHES` ha il grado di ognuna (da 1,6 a 7,8, la stessa scala dei quadri). Il passo che impara da chi gioca è suo
(`Profile.pace.duo`): si vola in un altro modo. `Duo.HEAT` è quanto fuoco in più arriva perché gli aerei sono due.
Misura con due giocatori simulati: `prova_duo.gd -- misura=4 abile=1 partite=901,909` (abile 0 principiante, 1 medio, 2 esperto;
`umano=1` lascia a P2 il pilota del computer). I simulati schivano meglio delle persone: i numeri vanno presi larghi.

## Com'è fatto
- `scripts/duo/duo_book.gd` le schede (numeri 901-910, `Sorties` li gira qui); `duo.gd` è la `Sortie` con cadute, bolle, conti e medaglie;
  `scripts/duo/rules/` una regola per file (`DuoRule`), `duo_wire.gd` e `duo_keys.gd` sono i pezzi usati da due partite.
- `duo_layer.gd` disegna in volo tutto quello che è solo delle partite per due; `duo_demo.gd` lo riusa per la scenetta della mappa.
- Schermate: `scripts/ui/duo_screen.gd` e `duo_result_screen.gd`, che estendono mappa e risultato della campagna. La mappa ha due scene da cinque
  (`SortieTrail.DUO_TURNS`); il pulsante della scena apre la scenetta di `duo_demo.gd` sopra la mappa. INVITE apre `invite_screen.gd`, il codice di `platforms/web/due.js`
  dentro ai menu del gioco (`docs/DUE_GIOCATORI.md`), e compare solo dove il collegamento c'è.
- Partita nuova: una riga in fondo a `MATCHES`, la sua `DuoRule`, il suo ramo in `DuoRule.of`, `DuoDemo._play` e `Copilot`, la sua prova.

## Prove
`tests/collaudo/prova_duo.gd` (regole, pochi secondi), «Partite per due» in `prova_interfaccia.gd`, i loro voli in `prova_pacchi.sh`.
Fotografie: `partita_fotografata.gd -- sortita=904 insieme=1`, `foto_schermate.gd -- viste=duo,how,duet,apart coppia=904`.
