# Vietato ai minori di 13 anni

Il gioco è vietato ai minori di 13 anni in tutti i Paesi. Su iPhone e iPad lo controlla all'apertura (`platforms/ios/eta.swift`, `scripts/ui/age_screen.gd`).

## Che cosa fa il gioco
A ogni apertura, da iOS 26, chiede ad Apple se l'età dell'account è almeno 13 ([`requestAgeRange`](https://developer.apple.com/documentation/declaredagerange/requesting-people-share-their-age-range-with-your-app), una sola soglia: 13). La finestra è di Apple, che ricorda la risposta e di solito la ripropone dopo un anno.

| Risposta | Che cosa succede |
|---|---|
| almeno 13 | si gioca |
| meno di 13 | «You must be 13 or older to play»: niente menu, niente partite, nemmeno in due |
| fascia a cavallo dei 13 | lo chiede il gioco: «I AM 13 OR OLDER» / «I AM UNDER 13» |
| rifiuto, errore, niente rete, iOS prima del 26, otto secondi senza risposta né finestra | lo chiede il gioco |

- Il rifiuto non blocca: resta la domanda del gioco.
- Si salva solo «controllo superato» (`age_confirmed` in `user://settings.cfg`), sul dispositivo e non in iCloud. Mai la fascia, l'età o un «no». ERASE PROGRESS non lo tocca. Se poi Apple dice meno di 13 il gioco si ferma e lo toglie.
- Dal codice di Apple al gioco passa una parola sola, nella memoria del gioco aperto (`AURORA_AGE`): mai su disco, nei registri o in rete.
- Il limite di sopra della fascia per Apple è [compreso nella Sandbox](https://developer.apple.com/documentation/storekit/testing-age-assurance-in-sandbox) (12) e [non compreso nella descrizione del campo](https://developer.apple.com/documentation/declaredagerange/agerangeservice/agerange/upperbound) (13): il gioco regge tutti e due.
- La pagina del secondo giocatore dice che anche lui deve avere 13 anni. Fuori da iPhone e iPad il controllo non c'è.

## Che cosa serve
- `platforms/ios/eta.swift`: `esporta.sh` lo mette nel progetto di Xcode al posto del file Swift vuoto di Godot e lo fa partire col gioco.
  `DeclaredAgeRange` è collegata in modo facoltativo (`weak` in `otool -L`), perché il gioco parte da iOS 15.
- Il permesso `com.apple.developer.declared-age-range`: è nel profilo «iOS» di `export_presets.cfg` e va acceso anche nell'identificativo dell'app.
- `controlla_rete.py` ammette solo questo file e fallisce se dalla risposta esce altro che una parola; `controlla_ios.py` vuole il permesso nella firma.

## Prove
`tests/ui/prova_eta.gd`: ogni risposta, il blocco, la domanda del gioco, che cosa si salva. Le finestre di Apple si provano su un dispositivo, con il
permesso acceso e l'ambiente Sandbox: sotto i 13, 13-15, 16-17, adulto, rifiuto, consenso ritirato.
