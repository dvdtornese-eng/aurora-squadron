# Aurora Squadron — regole del repository

Repository **pubblico**: niente password, chiavi, certificati, indirizzi privati o dati di persone, neanche nei commit.

- `godot/` è il gioco su cui si lavora: leggere `godot/CLAUDE.md` prima di toccarlo. `js/` è la vecchia edizione: solo correzioni, regole in `js/CLAUDE.md`.
- Il gioco 3D sta in `dvdtornese-eng/aurora-pacific`. Non va copiato qui.
- Il sito che ospita i giochi è `dvdtornese-eng/tornil` (privato). Lì restano le voci del catalogo (`apps/apps.json`: nome, descrizione, chi vede il
  gioco, regole di sicurezza della pagina), la copertina e il passaggio `apps/aurora-squadron-2d/`, il cancello `server/gate.php` e, per la vecchia
  edizione, i trofei. Le copie dei sorgenti che si trovano ancora in tornil sono ferme: non si modificano e non si pubblicano.

## La squadra
Ogni lavoro sul gioco segue il giro di `godot/docs/SQUADRA.md`: scheda, lavoro, collaudo, pubblicazione, consegna. Davide ha chiesto agenti fissi:
la sessione fa il direttore e si serve di quelli di `.claude/agents/` (`aurora-autore`, `aurora-programmatore`, `aurora-grafico`, `aurora-fonico`,
`aurora-collaudatore`), solo dei ruoli che servono. A Davide si dice «fatto» dopo che `godot/tools/pubblicata.sh` ha risposto «ONLINE», con la
sigla della versione, che è la stessa su computer e iPhone.

## Superpowers
Le skill di Superpowers (`.claude/skills/`; origine e aggiornamento in `.claude/superpowers/LEGGIMI.md`) valgono in ogni sessione su questo
repository. Prima di iniziare un lavoro si carica con lo strumento Skill quella adatta. Un subagente con un compito già assegnato salta questo passo.

| Lavoro | Skill |
|---|---|
| Errore, prova fallita, comportamento strano | `systematic-debugging` |
| Funzione nuova o comportamento da cambiare | `brainstorming`, poi `writing-plans` se i passi sono molti |
| Piano già scritto | `executing-plans` o `subagent-driven-development` |
| Scrivere codice | `test-driven-development` |
| Prima di dire «fatto», di un commit o di una pull request | `verification-before-completion` |
| Revisione, chiesta o ricevuta | `requesting-code-review`, `receiving-code-review` |

- Nei testi delle skill `superpowers:nome` qui è `nome`.
- Questo file, `godot/CLAUDE.md`, `js/CLAUDE.md` e le richieste di Davide vengono prima delle skill. Un lavoro che Davide ha chiesto è già
  approvato: dove una skill aspetta un sì si va avanti con la scelta consigliata e la si scrive nella pull request. Si chiede solo
  prima di un passo che non si può annullare o che pubblica in repository di altri. Il lavoro si chiude come dice «Pubblicazione».
- La pagina nel browser di `brainstorming` si avvia con `SUPERPOWERS_DISABLE_TELEMETRY=1`.

## Avvio
- Godot: `godot/tools/installa_godot.sh ~/godot web_nothreads_release.zip`, poi `~/godot/godot --headless --path godot --import` e `~/godot/godot --path godot`.
- JavaScript: `cd js && npm ci && npm run dev`; compilazione `npm run build` in `js/dist/`.

## Verifica
- Godot: le prove elencate in `godot/CLAUDE.md`. Quelle che girano a ogni modifica sono in `.github/workflows/godot.yml`.
- JavaScript: `npm run build` deve passare, poi si prova nel browser.
- Pagina web dentro il sito: niente script o stili scritti nell'HTML e niente risorse esterne, altrimenti il sito li blocca.

## Pubblicazione
- Si lavora su un ramo e si apre una pull request: i controlli partono da soli. Quando entra in `main`, il flusso prova di nuovo, esporta e carica.
- `godot.yml` scrive solo in `_privato/apps/aurora-squadron-2d/gioco/`, `js.yml` solo in `_privato/apps/aurora-squadron/` (mai in `pacifico/`).
- Se il gioco cambia nome, copertina, visibilità o ha bisogno di nuovi permessi nella pagina, la modifica si fa in tornil, in `apps/apps.json`.

## Quando qualcosa si rompe
Riprodurre, trovare la causa, correggere il minimo, rilanciare la prova fallita e poi le altre. Mai togliere una prova per farla passare.
