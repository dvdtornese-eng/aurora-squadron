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
| esperienza di ogni aereo (`xp`, versione 6) | si somma, come le monete |
| esperienza avuta senza volare (`xp_gifts`, versione 6) | vale la più alta, aereo per aereo |
| esperienza spesa in poteri | il prezzo dei gradi che si hanno (`Powers.spent`): non si salva |
| primo grado avuto in regalo (`power_gifts`, versione 4) | basta che ce l'abbia uno dei due |
| aerei speciali | quelli di tutti e due |
| monete spese | il prezzo dei potenziamenti e degli aerei speciali che si hanno, tolto ciò che è avuto senza monete: lo stesso acquisto fatto su due dispositivi si paga una volta |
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
- Il gioco scaricato (Windows, Mac, Linux, Android) salva solo sul dispositivo: lì non ci sono né l'accesso al sito né iCloud.

## iPhone e iPad: iCloud
Al posto del sito c'è l'iCloud di chi gioca (`NSUbiquitousKeyValueStore`): nessun pulsante, nessun server nostro, e chi fa il gioco non vede niente.
Le regole per unire sono quelle qui sopra. Senza rete o senza iCloud si gioca e si salva sul dispositivo come sempre.
- Ogni dispositivo scrive solo la sua copia e legge quelle degli altri, quindi un telefono nuovo e vuoto non può cancellare i progressi. Una copia
  dice quali copie degli altri contiene già (`seen`); se due hanno giocato senza sapere l'uno dell'altro si unisce come al primo incontro.
- `ICloudAccount` parla come `SiteAccount`; `platforms/ios/icloud.swift` porta avanti e indietro `icloud_mine.json` e `icloud_theirs.json`.
- Un telefono riempito dal backup di un altro prende un nome suo: lo capisce da un codice del dispositivo che non va in iCloud.
- «Erase Progress» azzera anche la copia in iCloud, toglie quelle degli altri dispositivi e li azzera quando si aprono. Togliendo l'app la copia in iCloud resta.
- Chi cambia account Apple sullo stesso dispositivo porta con sé i progressi che ci sono sopra: si uniscono a quelli del nuovo account.
- iCloud decide quando portare le copie: di solito secondi, a volte minuti. Ogni copia pesa pochi KB, il limite di Apple è 1 MB in tutto.
- Permesso: `com.apple.developer.ubiquity-kvstore-identifier`, nel profilo «iOS» e acceso sull'identificativo dell'app. Prova: `tests/prova_icloud.gd`.
