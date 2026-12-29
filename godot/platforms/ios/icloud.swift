// I progressi nell'iCloud di chi gioca (docs/SALVATAGGI.md): nessun server nostro, e nessuno tranne lui li vede.
// Qui si portano soltanto due file avanti e indietro; che cosa c'è dentro lo decide scripts/services/icloud_account.gd.
import Foundation
import UIKit

private let casa = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
private let nube = NSUbiquitousKeyValueStore.default
private var guardia: DispatchSourceFileSystemObject?

private func leggi(_ testo: String) -> [String: Any] {
	((try? JSONSerialization.jsonObject(with: Data(testo.utf8))) as? [String: Any]) ?? [:]
}

private func era(_ copia: [String: Any]) -> Double? { (copia["dati"] as? [String: Any])?["era"] as? Double }

private func spedisci() {
	guard let testo = try? String(contentsOf: casa.appendingPathComponent("icloud_mine.json"), encoding: .utf8) else { return }
	var copia = leggi(testo)
	guard let nome = copia["me"] as? String, let numero = copia["n"] as? Double else { return }
	let prima = nube.string(forKey: nome) ?? ""
	// Un telefono riportato a un backup vecchio non cancella ciò che aveva già mandato
	if let mandato = leggi(prima)["n"] as? Double, mandato > numero { return }
	// ERASE PROGRESS cambia era: le copie dell'era prima si tolgono, anche quelle di dispositivi che non si usano più
	if let mia = era(copia) {
		for (chiave, valore) in nube.dictionaryRepresentation {
			if let testo = valore as? String, let sua = era(leggi(testo)), sua < mia { nube.removeObject(forKey: chiave) }
		}
	}
	copia["here"] = nil      // riconosce questo dispositivo: resta qui
	guard let dati = try? JSONSerialization.data(withJSONObject: copia, options: .sortedKeys), let nuovo = String(data: dati, encoding: .utf8),
		prima != nuovo else { return }
	nube.set(nuovo, forKey: nome)
}

private func ritira() {
	let tutto: [String: Any] = ["here": UIDevice.current.identifierForVendor?.uuidString ?? "", "on": FileManager.default.ubiquityIdentityToken != nil,
		"copies": nube.dictionaryRepresentation.compactMapValues { $0 as? String }]
	try? JSONSerialization.data(withJSONObject: tutto, options: .sortedKeys).write(to: casa.appendingPathComponent("icloud_theirs.json"), options: .atomic)
}

@_cdecl("aurora_icloud")
public func auroraICloud() {
	let avvisi = NotificationCenter.default
	avvisi.addObserver(forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: nube, queue: .main) { _ in ritira(); spedisci() }
	avvisi.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { _ in nube.synchronize(); ritira() }
	nube.synchronize()
	ritira()
	spedisci()
	let cartella = open(casa.path, O_EVTONLY)
	guard cartella >= 0 else { return }
	guardia = DispatchSource.makeFileSystemObjectSource(fileDescriptor: cartella, eventMask: .write, queue: .main)      // il gioco ha salvato
	guardia?.setEventHandler { spedisci() }
	guardia?.resume()
}
