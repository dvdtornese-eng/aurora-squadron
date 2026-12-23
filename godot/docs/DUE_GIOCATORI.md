# Secondo giocatore col telefono (in prova)

Richiesta di Davide del 23/12/2026: un amico usa il proprio telefono come secondo joystick nella stessa partita. Ramo
`claude/project-thread-3xzspf`, **non unito in main**: prima la prova Davide.

## Come si prova
`tools/due/prepara.sh <cartella>` esporta il gioco e ci mette il server; sul Mac, doppio clic su `Avvia.command`. Telefoni sulla
stessa Wi-Fi del computer: chi gioca apre l'indirizzo stampato, l'amico lo stesso con `/joy`.

## Com'è fatto
- Niente Bluetooth: Safari su iPhone non ha Web Bluetooth. I telefoni si parlano con WebRTC (canale dati, solo l'ultima
  posizione); se la rete lo impedisce la levetta passa dal server.
- Nel gioco: `scripts/gameplay/wingman.gd` (regole) e `scripts/services/remote_pad.gd`, che legge `window.auroraDue`. Senza quella
  pagina non succede niente: la partita a uno è quella di sempre.
- Il secondo aereo ha tre vite sue (rientra dopo 6 s), spara da solo al 60% della forza. Colpi e speronamenti lo feriscono.

## Prima di unire in main
- Sul sito serve un punto d'incontro per i due telefoni e una pagina della levetta che l'amico apra senza accesso: è una porta
  nuova in tornil, la decide Davide. Fuori dalla Wi-Fi di casa il collegamento diretto può richiedere un server d'appoggio.
- Ancora solo del primo giocatore: raccolte e monete, bersagli dei nemici, urti e raggi dei boss. Nessun tasto bomba o missili.
- Decidere se un volo in due vale per primati e classifica (oggi varrebbe).
