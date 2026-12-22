# Le sortite: voli brevi con un obiettivo solo

Davide, 22/12/2026: adattare Candy Crush Saga «come filosofia di gioco», senza caramelle. Il gioco resta uno sparatutto verticale: cambia il giro.
Si vola circa un minuto, con un obiettivo detto prima di decollare; si torna sulla mappa con le stelle; si riprova o si va avanti.
Questa è la **prova sul capitolo 1** (15 sortite). La campagna di prima, un volo lungo di fila, resta nel menu e non cambia.

## Come si gioca
- **Un obiettivo.** Squadriglie intere, monete, un nemico preciso, abbattimenti, gabbie o un boss. Il contatore sta sotto la rotta.
- **Raggiunto l'obiettivo il volo finisce subito.** La strada e la corazza risparmiate diventano punti; poi il **gran finale**: bombe e missili
  rimasti scoppiano da soli, uno dopo l'altro, e i punti salgono.
- **Stelle.** La prima è l'obiettivo, la seconda e la terza sono soglie di punti. Non si perdono mai e non bloccano la storia: per aprire
  la sortita dopo ne basta una. Le soglie si leggono senza il moltiplicatore della difficoltà, così in facile valgono uguale.
- **Finita la strada senza obiettivo** l'aereo torna a casa e si legge quanto mancava. Si rifà subito, senza attese, vite a tempo o acquisti.
- **Cinque per posto**, l'ultima è il boss. Dopo una difficile ne viene una facile, e ognuna presenta al massimo un nemico nuovo.
- Le monete e i potenziamenti dell'hangar valgono come sempre. Primati, registro, «Continue» e classifica del sito non si toccano.

## Dove sta
| Cosa | Dove |
|---|---|
| Elenco: obiettivi, quantità, durata, difficoltà, soglie, copioni | `scripts/sorties/sorties.gd` (`INFO`) |
| Volo: contatore, vittoria, gran finale, stelle | `scripts/sorties/sortie.gd` (`sim.sortie`, nullo altrove) |
| Scheda di volo | `Sorties.card(id)`: la scheda del quadro del posto (1, 2 o 3) con copione, durata e grado suoi; `number` resta quello del posto |
| Salvataggio | `Profile.sortie_stars` e `sortie_best`, con chiave il numero della sortita: i numeri non si cambiano |
| Mappa, risultato, contatore in volo | `scripts/ui/sorties_screen.gd` e `sortie_map.gd`, `sortie_result_screen.gd`, `hud/hud_sortie.gd` |

Non servono immagini nuove né altri pacchi per il web.

## Regolare
`res://tests/collaudo/prova_sortite.gd` controlla le regole. Con `-- misura=16 livello=medio solo=4,9` fa volare un giocatore simulato e dice
quante ne vince, in quanto, con quali punti e quanto gli manca. La seconda stella sta poco sotto la mediana del giocatore medio, la terza vicino
al suo quarto migliore. Il giocatore simulato mira meglio di una persona: gli obiettivi vanno confermati da chi gioca davvero.
