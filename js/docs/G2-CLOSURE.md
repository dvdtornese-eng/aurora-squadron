# G2 — Chiusura motore grafico 2D nativo

Versione 1.0 — 15 dicembre 2026

## Decisione
**G2 SUPERATO — renderer Canvas 2D nativo isolato e verificato.**

La chiusura riguarda il perimetro del gate G2 (architettura e runtime grafico), non la qualità finale degli asset. La produzione e l'accettazione dell'arte appartengono a G3; la preview utente resta sospesa finché il vertical slice non raggiunge la qualità richiesta.

## Implementazione verificata
- Entry point dedicato native2d.html / src/main-2d.js.
- Configurazione Vite nativa con adapter compatibili per i moduli legacy.
- Bundle Canvas 2D indipendente dal renderer Three.js.
- Guardia sul grafo Rollup che impedisce l'inclusione di moduli Three.js, WebGL e paesaggio 3D.
- Nessuna creazione di contesto WebGL nel test browser nativo.
- La simulazione, il combattimento, le campagne e gli stati di gioco esistenti sono mantenuti come fonte di verità.
- Hangar nativo con aereo visibile anche senza WebGL; il disegno attuale è un fallback vettoriale temporaneo e sarà sostituito in G3.

## Evidenza CI conclusiva
GitHub Actions run #102:
- Run ID: 49498845481
- Commit verificato: 63133f38dc92378be8f1bc1dfbf12d73d74d07ed
- URL: https://github.com/dvdtornese-eng/tornil/actions/runs/49498845481
- Build principale: SUCCESS.
- Build nativa Canvas 2D: SUCCESS.
- Verifica grafo senza moduli 3D: SUCCESS.
- Installazione Chromium e avvio dei due server di preview: SUCCESS.
- Suite Playwright browser: SUCCESS.
- Acquisizione screenshot: SUCCESS.
- Artefatto browser: 16858737456.
- Artefatto build nativa: 16858294098.
- Artefatto build principale: 16858897272.

## Ispezione manuale degli screenshot
Le schermate del run #102 sono state aperte e controllate:
- Menu: composizione responsive corretta nella stage verticale; nessuna sovrapposizione evidente tra header, hero e pulsanti.
- Hangar: pannello pilota, aereo, statistiche e azioni sono visibili; la resa del velivolo resta provvisoria.
- Gameplay: fondale oceanico, isole, HUD, aereo, nemici/proiettili e controlli sono presenti.
- Mobile emulato: scena leggibile e controlli dentro lo stage. La verifica non equivale a test su dispositivo fisico.

## Limiti espliciti trasferiti a G3/G9/G10
- Aerei, piloti e ambientazioni non raggiungono ancora il benchmark premium dell'Art Bible.
- Il Hangar usa una silhouette vettoriale ponte.
- Il terreno e gli elementi ambientali richiedono un kit artistico coerente e storicamente fondato.
- Test fisici, prestazioni hardware e hosting reale non sono coperti da questa pipeline.

## Criteri di chiusura
Tutti i criteri tecnici del gate G2 sono soddisfatti: entry nativa, isolamento no-WebGL, build dedicata, test browser, flussi principali e ispezione visiva senza regressioni bloccanti del layout. I difetti di qualità artistica sono registrati come lavoro G3 e non vengono dichiarati risolti.

**G0 SUPERATO · G1 SUPERATO · G2 SUPERATO · G3 AUTORIZZATO E AVVIATO.**

La PR rimane Draft e non viene unita a main. Nessun deploy ad Aruba.