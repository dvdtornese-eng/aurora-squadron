# Aurora Squadron — regole del repository

Repository **pubblico**: niente password, chiavi, certificati, indirizzi privati o dati di persone, neanche nei commit.

- `godot/` è il gioco su cui si lavora: leggere `godot/CLAUDE.md` prima di toccarlo. `js/` è la vecchia edizione: solo correzioni, regole in `js/CLAUDE.md`.
- Il gioco 3D sta in `dvdtornese-eng/aurora-pacific`. Non va copiato qui.
- Il sito che ospita i giochi è `dvdtornese-eng/tornil` (privato). Lì restano le voci del catalogo (`apps/apps.json`: nome, descrizione, chi vede il
  gioco, regole di sicurezza della pagina), la copertina e il passaggio `apps/aurora-squadron-2d/`, il cancello `server/gate.php` e, per la vecchia
  edizione, i trofei. Le copie dei sorgenti che si trovano ancora in tornil sono ferme: non si modificano e non si pubblicano.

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
