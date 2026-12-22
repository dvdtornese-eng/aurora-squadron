# Aurora Squadron

Sparatutto verticale 2D ambientato nel Pacifico del 1942: undici quadri, sei piloti, un boss per quadro.

| Cartella | Che cos'è | Dove si gioca |
|---|---|---|
| `godot/` | L'edizione nuova, in Godot 4.8. **Lo sviluppo continua qui.** Regole in [`godot/CLAUDE.md`](godot/CLAUDE.md) | `/apps/aurora-squadron-2d/gioco/` su tornil.it |
| `js/` | La prima edizione, in JavaScript (Vite, Canvas, Three.js): resta come riferimento finché quella in Godot non è approvata, qui solo correzioni. Dentro c'è anche `js/volo/`, una prova di volo | `/apps/aurora-squadron/` su tornil.it |

I due giochi si aprono dal sito solo dopo l'accesso. Il gioco 3D, Aurora Pacific, è un altro repository: `dvdtornese-eng/aurora-pacific`.

## Provare

```bash
# Godot: installa la versione 4.8 ufficiale (Linux), importa e gioca
godot/tools/installa_godot.sh ~/godot web_nothreads_release.zip
~/godot/godot --headless --path godot --import
~/godot/godot --path godot
GODOT=~/godot/godot godot/tools/esporta_web.sh /tmp/gioco-web     # versione web pronta da servire

# JavaScript
cd js && npm ci && npm run dev
```

Su Mac e Windows basta aprire `godot/project.godot` con l'editor di Godot 4.8.

## Controlli e pubblicazione

- `.github/workflows/godot.yml`: a ogni modifica di `godot/` prova il gioco (partita intera, interfaccia, copioni, scenari, effetti) ed
  esporta la versione web. Su `main` la carica anche su Aruba, in `_privato/apps/aurora-squadron-2d/gioco/`.
- `.github/workflows/js.yml`: a ogni modifica di `js/` controlla e compila. Su `main` carica in `_privato/apps/aurora-squadron/`,
  senza toccare la sottocartella `pacifico/`, che è del gioco 3D.

Per pubblicare servono i Secrets `FTP_SERVER`, `FTP_USERNAME` e `FTP_PASSWORD`: finché mancano i flussi controllano soltanto e lo
scrivono in un avviso. Dopo il caricamento rileggono dal server la versione pubblicata. Se una pubblicazione va male si legge il passo
in errore in Actions, si corregge e si fa un nuovo push; per tornare indietro si annulla il commit con `git revert`.

## Storia

La storia di `js/` arriva dal repository del sito, senza le parti del gioco 3D. L'edizione Godot è entrata in un solo commit il
22 dicembre 2026.

## Licenza

Il codice e la grafica di questo progetto non hanno ancora una licenza: si possono guardare, ma tutti i diritti sono riservati. Risorse di
altri, con le loro licenze: [`godot/docs/CREDITI.md`](godot/docs/CREDITI.md), [`godot/assets/audio/CREDITI.md`](godot/assets/audio/CREDITI.md),
`js/public/LICENZA-three.txt`, `js/public/font/` e [`.claude/superpowers/LICENSE`](.claude/superpowers/LICENSE).
