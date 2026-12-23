# La squadra di Aurora Squadron 2D

Una squadra fissa, come in una casa di produzione di giochi. I ruoli stanno in `.claude/agents/` e valgono per ogni lavoro sul gioco.

| Ruolo | Agente | Modello | Che cosa fa |
|---|---|---|---|
| Direttore | la sessione che parla con Davide | Opus | scrive la scheda, sceglie chi lavora, unisce, pubblica, consegna |
| Autore | `aurora-autore` | Opus | campagna, stage, storia, difficoltà |
| Programmatore | `aurora-programmatore` | Sonnet | comandi, impostazioni, menu, pagina web |
| Grafico | `aurora-grafico` | Sonnet | aerei, nemici, scenari, effetti |
| Fonico | `aurora-fonico` | Sonnet | musiche, motore, suoni |
| Collaudatore | `aurora-collaudatore` | Haiku | prova ogni richiesta su computer e telefono; non corregge |

## Il giro di ogni lavoro
1. **Scheda.** Il direttore divide il messaggio di Davide in richieste numerate, ognuna con ciò che si deve vedere o misurare quando è fatta.
   La scheda è il testo della pull request (`.github/pull_request_template.md`).
2. **Lavoro.** Lo fa il ruolo a cui appartengono i file. Un lavoro piccolo in una parte sola lo fa il direttore, seguendo la scheda di quel ruolo.
   Due ruoli insieme solo se non toccano gli stessi file.
3. **Collaudo.** Il collaudatore riceve scheda e ramo, non le spiegazioni di chi ha lavorato. Ciò che non passa torna a chi l'ha fatto.
4. **Pubblicazione.** Pull request, controlli verdi, unione in `main`. Il flusso prova di nuovo e carica.
5. **Consegna.** `godot/tools/pubblicata.sh` deve rispondere «ONLINE». Solo allora il direttore scrive a Davide: che cosa è cambiato, la sigla
   della versione da leggere sulla copertina, uguale su computer e iPhone, e che cosa resta da provare su un telefono vero.

## Regole di tutti
- Computer e iPhone hanno lo stesso gioco. Le sole differenze ammesse stanno in `docs/PIATTAFORME.md`, «Browser: computer e telefono».
- Ogni impostazione ha un effetto vero nel gioco e una prova che lo misura.
- Una richiesta non fatta si scrive nella consegna. «Fatto» vale solo per ciò che il collaudo ha visto passare.
- Il repository è pubblico: niente password, chiavi o dati di persone.

## Pochi token
- A un agente si danno la scheda, il ramo e i file da cui partire, non la conversazione.
- Un agente risponde con: che cosa ha fatto, file cambiati, prove passate, che cosa resta. Niente registri interi.
- Si chiamano solo i ruoli che servono. Il collaudatore serve sempre, tranne quando cambiano solo i documenti.
- Se gli agenti con questi nomi non compaiono fra quelli disponibili, si usa un agente generico con lo stesso modello e la frase
  «Leggi `.claude/agents/<nome>.md` e lavora secondo quella scheda».
