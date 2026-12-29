# Aurora Squadron — regole del repository

Repository **pubblico**: niente password, chiavi, certificati, indirizzi privati o dati di persone, neanche nei commit.

- `godot/` è il gioco su cui si lavora: leggere `godot/CLAUDE.md` prima di toccarlo. `js/` è la vecchia edizione: solo correzioni, regole in `js/CLAUDE.md`.
- Il gioco 3D, Aurora Pacific, è un altro repository. Non va copiato qui.
- Il sito che ospita i giochi è un repository a parte, privato: lì stanno la scheda del catalogo, la copertina e i permessi della pagina.
- Niente note di lavoro o conversazioni, né nei file né in commit, rami, pull request e commenti.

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
- App Store: `godot/docs/PIATTAFORME.md`. Caricare o inviare una build vuole ogni volta un via libera esplicito.
- Una versione è pubblicata quando `godot/tools/pubblicata.sh` risponde «ONLINE», con la sua sigla.
- Se il gioco cambia nome, copertina, visibilità o ha bisogno di nuovi permessi nella pagina, la modifica si fa nel repository del sito.

## Quando qualcosa si rompe
Riprodurre, trovare la causa, correggere il minimo, rilanciare la prova fallita e poi le altre. Mai togliere una prova per farla passare.
