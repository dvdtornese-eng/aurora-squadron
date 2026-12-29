// Il gioco è vietato ai minori di 13 anni (docs/ETA.md): all'apertura si chiede ad Apple se chi gioca ne ha almeno 13.
// Della risposta resta solo una parola nella memoria del gioco aperto, che scripts/ui/age_screen.gd legge: mai su disco, mai in rete.
// tools/piattaforme/esporta.sh mette questo file nel progetto di Xcode e lo fa partire col gioco.
import DeclaredAgeRange
import UIKit

/// "wait" si aspetta Apple, "ok" almeno 13 anni, "under" meno, "ask" Apple non lo dice e, se non l'ha già chiesto, lo chiede il gioco.
private func segna(_ parola: String) { setenv("AURORA_AGE", parola, 1) }

@_cdecl("aurora_eta")
public func auroraEta() {
	guard #available(iOS 26.0, *) else { return segna("ask") }
	segna("wait")
	Task { @MainActor in
		var parola = "ask"      // rifiuto, errore o niente rete
		do {
			var vista: UIViewController?
			while vista == nil {      // il gioco parte prima della sua finestra
				try await Task.sleep(nanoseconds: 200_000_000)
				vista = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
					.first { $0.activationState == .foregroundActive }?.keyWindow?.rootViewController
			}
			let attesa = Task { @MainActor in      // Apple tace e non mostra niente: non si resta fermi
				try await Task.sleep(nanoseconds: 8_000_000_000)
				if vista?.presentedViewController == nil { segna("ask") }
			}
			defer { attesa.cancel() }
			// Dove una legge fissa le fasce Apple risponde con le sue (sotto i 13, 13-15, 16-17, 18): se una fosse a cavallo, lo chiede il gioco.
			// Il limite di sopra per Apple a volte è compreso (12) e a volte no (13).
			if case let .sharing(fascia) = try await AgeRangeService.shared.requestAgeRange(ageGates: 13, in: vista!) {
				if let sotto = fascia.lowerBound, sotto >= 13 { parola = "ok" }
				else if fascia.upperBound ?? (fascia.lowerBound == nil ? 13 : 99) <= 13 { parola = "under" }
			}
		} catch {}
		segna(parola)
	}
}
