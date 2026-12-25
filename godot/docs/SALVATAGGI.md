# Progressi in comune fra i dispositivi

Chi apre il gioco da tornil.it con il suo accesso ritrova su ogni dispositivo gli stessi progressi: monete, potenziamenti, stelle, primati, punto
di ripresa, pilota, difficoltà, aerei dipinti e le preferenze che riguardano la persona (`Settings.SHARED`).

## Come funziona
- Il gioco salva sempre e prima di tutto sul dispositivo (`user://profile.json`). Senza rete o senza accesso non cambia niente: ciò che manca parte
  alla prima occasione.
- `CloudSave` fa un giro all'avvio, un attimo dopo ogni salvataggio, tornando alla pagina e, se il sito non ha risposto, ogni minuto: legge il
  salvataggio dell'account, lo unisce al proprio con `SaveMerge` e lo rimanda se è cambiato.
- In volo e nelle altre schermate ciò che si è fatto parte lo stesso; ciò che arriva da un altro dispositivo aspetta il menu principale.
- Il sito è `giochi.salvataggio` / `giochi.salva` di tornil (`/api/gestione.php`), che esisteva già: una riga per persona e un numero, il «giro».
  Chi scrive dice quale giro ha letto; se intanto ha scritto un altro dispositivo il sito rifiuta e si unisce di nuovo.

## Come si uniscono
| Che cosa | Regola |
|---|---|
| stelle, primati, quadro raggiunto, potenziamenti, poteri della stella | vale il più alto |
| monete, carriera, partite, zombie abbattuti | si sommano: ogni dispositivo tiene il conto della sua parte, quindi unire due volte non conta due volte |
| punti spesi in poteri | il prezzo dei gradi che si hanno (`Powers.spent`): non si salvano, e i punti di carriera non scendono mai |
| monete spese | il prezzo dei potenziamenti che si hanno: lo stesso acquisto fatto su due dispositivi si paga una volta |
| pilota, difficoltà, ogni pezzo dell'allestimento, preferenze | vince chi ha cambiato dall'ultima unione; se hanno cambiato tutti e due, il dispositivo che unisce |
| punto di ripresa | come sopra, ma se hanno giocato tutti e due resta il più lontano |
| scene della storia già viste | quelle viste su uno qualsiasi dei due |
| migliori partite | le dieci migliori di tutti |

- **Azzerare** vale su ogni dispositivo collegato («era»), anche per ciò che uno di loro aveva fatto senza rete. Un dispositivo mai collegato, se si
  azzera, non tocca l'account.
- **Due persone sullo stesso dispositivo**: i progressi di chi c'era prima restano da parte (`profile-<impronta>.json`) e tornano quando rientra.
- **Versioni diverse**: un salvataggio scritto da una versione più nuova non si tocca; un campo sconosciuto resta com'è.

## Limiti
- Due dispositivi che senza rete spendono le stesse monete in potenziamenti diversi li tengono tutti e due, e il borsellino resta a zero finché le
  monete nuove non hanno ripagato la differenza.
- Il gioco scaricato (Windows, Mac, Linux, Android) salva solo sul dispositivo: lì non c'è l'accesso al sito.
