# Componenti di altri e dati

Codice di altri che finisce nell'app per iPhone e iPad. Musiche, immagini e caratteri stanno in [`CREDITI.md`](CREDITI.md).

**SDK di terze parti: nessuno.** Niente pubblicità, analisi, resoconti di errori, accesso, acquisti o estensioni di altri; nessuna cartella `addons/` né
`ios/plugins/`. Lo ricontrolla `tests/platforms/controlla_rete.py` a ogni modifica.

## Dentro l'app
| Componente | Licenza | A che serve |
|---|---|---|
| Godot Engine 4.8 stable | MIT | motore, dentro l'eseguibile |
| AccessKit | MIT | accessibilità, libreria a parte |
| MoltenVK | Apache-2.0 | traduce Vulkan in Metal, libreria a parte |
| FreeType, HarfBuzz, Graphite, ICU | FTL, HarfBuzz, MIT, Unicode | testo |
| libpng, libjpeg-turbo, WebP, Basis Universal | zlib, BSD-3 e IJG, BSD-3, Apache-2.0 | immagini |
| Ogg e Vorbis, dr_libs | BSD-3, Unlicense o MIT-0 | suono |
| zlib, Zstandard, Brotli | zlib, BSD-3, MIT | compressione |
| Mbed TLS e certificati CA | Apache-2.0, MPL-2.0 | cifratura del motore: il gioco la usa solo per le lettere a caso del codice d'invito |

L'elenco completo, con autori e testi, lo dà il motore stesso (`Engine.get_copyright_info()`) e il giocatore lo legge in Settings → SOFTWARE LICENSES.
MoltenVK, che quell'elenco non nomina, è aggiunto a mano in `credits_screen.gd`.

## Dati
Il gioco installato non chiama nessuno in rete e non chiede permessi.

- Sul dispositivo: `user://profile.json` (progressi), `settings.cfg`, `controls.cfg`, `audio.cfg`; su iPhone e iPad `icloud_mine.json` e `icloud_theirs.json`.
- Nell'iCloud privato di chi gioca: progressi, primati e quattro preferenze (`docs/SALVATAGGI.md`).
- Fra i due telefoni, solo se si invita un amico: movimenti del dito e tasti, sulla stessa rete (`docs/DUE_GIOCATORI.md`).
- L'età: solo «controllo superato» (`docs/ETA.md`).

Il motore dichiara in `PrivacyInfo.xcprivacy` tre API con ragione obbligatoria:

| API | Ragioni | Perché |
|---|---|---|
| Data e ora dei file | DDA9.1, C617.1 | il motore legge i propri file |
| Tempo dall'avvio | 35F9.1 | il motore misura i fotogrammi |
| Spazio su disco | E174.1, 85F4.1 | il motore controlla prima di scrivere |

## Se cambia qualcosa
Per un componente nuovo si scrivono qui nome, versione, licenza, dati trattati e manifesto della privacy. Per una chiamata in rete, un'estensione o un
permesso si aggiornano questo file, il foglio PRIVACY del gioco (`credits_screen.gd`) e l'informativa pubblicata, poi `controlla_rete.py`.
