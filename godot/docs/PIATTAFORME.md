# Piattaforme: esportazione, firma e negozi

Requisiti letti dalle pagine ufficiali il 22 dicembre 2026: ricontrollarli prima di pubblicare. Nessuna chiave, password o certificato
entra nel repository.

## Stato
| Piattaforma | Esportazione di prova da Linux | Provato su un dispositivo vero | Che cosa manca |
|---|---|---|---|
| Web | sì, 67 MB per iniziare e 66 mentre si gioca | no (solo Chromium senza scheda grafica, anche con la CSP del sito) | telefono vero, Safari |
| Windows | sì | no | prova, firma facoltativa |
| macOS | sì (zip) | no | Developer ID e notarizzazione |
| Linux, Steam Deck | sì, si avvia | no | prova sul Deck |
| Android | sì, APK di prova da 107 MB con una chiave usa e getta | no | chiave vera, AAB |
| iOS, iPadOS | solo il progetto Xcode, con un Team ID finto | no | Mac con Xcode, Team ID `[DA VERIFICARE]` |

## Android (Google Play)
- L'APK di prova dichiara Android 16 (API 36) come versione di riferimento, minimo API 24, solo `arm64-v8a`. Unico permesso: la vibrazione.
- Dal 31 agosto 2026 Google Play accetta app nuove e aggiornamenti solo con API 36 o superiore: a posto.
- Le librerie del gioco sono allineate a 16 KB, richiesti sui dispositivi a 64 bit: a posto (letto dall'APK).
- Play vuole un AAB, non un APK: in Godot serve `gradle_build/use_gradle_build=true`, con l'SDK Android completo. Non ancora provato.
- Conto sviluppatore: 25 dollari una volta sola. Con un conto personale nuovo serve una prova chiusa con almeno 12 persone per 14 giorni di fila.
- Per esportare: percorso dell'SDK (`build-tools`, `platform-tools`, `cmdline-tools`) e di Java nelle impostazioni dell'editor; chiave nelle
  variabili `GODOT_ANDROID_KEYSTORE_{DEBUG,RELEASE}_{PATH,USER,PASSWORD}`.

## iPhone e iPad (App Store)
- Dal 28 aprile 2026 serve Xcode 26 o successivo con l'SDK di iOS 26. L'esportazione definitiva si fa su un Mac.
- Servono l'Apple Developer Program (99 dollari l'anno) e il Team ID, da mettere in `application/app_store_team_id` solo al momento di esportare.

## macOS
- Fuori dal Mac App Store: firma Developer ID, hardened runtime e notarizzazione, compresi nell'Apple Developer Program.
- Anche Steam chiede le app per Mac a 64 bit e notarizzate.

## Steam
- 100 dollari per ogni gioco. Almeno 21 giorni fra il pagamento e l'uscita, pagina «prossimamente» visibile da almeno due settimane, controllo di
  Valve in 1-5 giorni.
- Steam Deck: tutto raggiungibile con il controller, simboli dei tasti giusti, 1280×800, almeno 30 fotogrammi al secondo, testi mai sotto i 9
  pixel (meglio 12). Il campo di gioco è verticale: ai lati restano le fasce scure.
- Traguardi e salvataggi su Steam Cloud richiedono un'estensione Steamworks: non c'è ancora.

## Fonti
support.google.com/googleplay/android-developer (11926878, 14151465, 6112435), developer.android.com/guide/practices/page-sizes,
developer.apple.com/news/upcoming-requirements, developer.apple.com/help/account, partner.steamgames.com (onboarding, steamdeck/compat, platforms)
