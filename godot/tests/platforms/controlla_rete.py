#!/usr/bin/env python3
"""Il gioco installato (App Store) non chiama nessuno in rete: lo dicono la schermata Privacy, l'informativa e le risposte date ad Apple. Le chiamate al sito
stanno solo in SiteAccount, che fuori dal browser resta spento. Il secondo telefono (lan_duo.gd) apre una porta sulla rete di casa quando si invita, e
può soltanto ricevere: chi si collega a un altro apparecchio fa comparire la richiesta di permesso dell'iPhone. Il pulsante dell'informativa completa (credits_screen.gd) apre il browser del telefono. Un altro punto che apre la rete, un collegamento esterno o un permesso nuovo fa
fallire questa prova. Di codice nativo sono ammessi la fascia d'età di Apple (platforms/ios/eta.swift), se della risposta tiene solo una parola in memoria, l'iCloud di chi gioca (icloud.swift) e il puntatore sul Mac (puntatore.swift). Prima si aggiornano docs/LIBRERIE.md, credits_screen.gd e l'informativa. Si lancia da solo, dura un attimo.
Nemmeno il nome del sito sta nel gioco: nel browser si legge dall'indirizzo (SiteAccount.title)."""
import pathlib
import re
import sys

QUI = pathlib.Path(__file__).resolve().parents[2]
RETE = re.compile(r"\b(HTTPRequest|HTTPClient|StreamPeerTCP|StreamPeerTLS|PacketPeerUDP|TCPServer|UDPServer|WebSocketPeer|WebSocketMultiplayerPeer"
	r"|WebRTC\w+|ENet\w+|UPNP|IP\.resolve\w*|shell_open|get_unique_id|CameraServer|AudioStreamMicrophone|request_permissions?)\b")
SOLO_WEB = "scripts/services/site_account.gd"
SOLO_CASA = "scripts/native/lan_duo.gd"
# Il pulsante dell'informativa apre il browser del telefono, a un indirizzo scritto nel codice.
INFORMATIVA = ("scripts/ui/credits_screen.gd", "OS.shell_open(policy)")
RICEVE = {"TCPServer", "StreamPeerTCP", "WebSocketPeer"}
CHIAMA = re.compile(r"\b(connect_to_\w+|set_broadcast_enabled|join_multicast_group|create_client)\b")

difetti = []
for cartella in ("scripts", "scenes", "resources", "data"):
	for file in sorted((QUI / cartella).rglob("*")):
		if file.suffix not in (".gd", ".tscn", ".tres"):
			continue
		difetti += [f"{file.relative_to(QUI)}:{n}: il nome del sito" for n, riga in enumerate(file.read_text(encoding="utf-8").splitlines(), 1)
			if "tornil" in riga.split("# ")[0].lower()]
		if file.relative_to(QUI).as_posix() == SOLO_WEB:
			continue
		for n, riga in enumerate(file.read_text(encoding="utf-8").splitlines(), 1):
			for cosa in RETE.findall(riga.split("##")[0]) + CHIAMA.findall(riga.split("##")[0]):
				if file.relative_to(QUI).as_posix() == SOLO_CASA and cosa in RICEVE:
					continue
				if file.relative_to(QUI).as_posix() == INFORMATIVA[0] and INFORMATIVA[1] in riga:
					continue
				difetti.append(f"{file.relative_to(QUI)}:{n}: {cosa}")
if 'if from == "" and OS.has_feature("web"):' not in (QUI / SOLO_WEB).read_text(encoding="utf-8"):
	difetti.append(f"{SOLO_WEB}: l'indirizzo del sito non è più preso solo nel browser")
if not re.search(r'^const POLICY := "(https://[^"]+)?"$', (QUI / INFORMATIVA[0]).read_text(encoding="utf-8"), re.M):
	difetti.append(f"{INFORMATIVA[0]}: l'indirizzo dell'informativa va scritto in POLICY, in https")
if list(QUI.glob("addons/*")) or list(QUI.glob("ios/plugins/*")):
	difetti.append("c'è un'estensione: va censita in docs/LIBRERIE.md (dati, manifesto della privacy, licenza)")
# La fascia d'età: una sola domanda ad Apple, con la sola soglia dei 13 anni, e fuori di lì passano solo quattro parole fisse.
ETA = "platforms/ios/eta.swift"
swift = re.sub(r"//.*", "", (QUI / ETA).read_text(encoding="utf-8"))
if re.findall(r"import (\w+)", swift) != ["DeclaredAgeRange", "UIKit"]:
	difetti.append(f"{ETA}: importa altro")
parole = re.findall(r'segna\((?!_ )([^)]*)\)|parola = ([^ ;}\n]+)', swift)
if swift.count("requestAgeRange(ageGates: 13, in:") != 1 or swift.count("requestAgeRange") != 1 or swift.count("setenv(") != 1 \
		or not {a or b for a, b in parole} <= {'"wait"', '"ok"', '"under"', '"ask"', "parola"}:
	difetti.append(f"{ETA}: dalla risposta di Apple deve uscire solo una parola")
for cosa in re.findall(r"\b(UserDefaults|FileManager|URL\w*|NW\w+|Data|Keychain\w*|SecItem\w*|UIPasteboard|NotificationCenter|Logger|OSLog|os_log|NSLog|print|dump|write)\b", swift):
	difetti.append(f"{ETA}: {cosa}")
# iCloud: solo lo spazio privato di chi gioca, mai un indirizzo in rete, e il codice del dispositivo resta sul dispositivo.
ICLOUD = "platforms/ios/icloud.swift"
swift = re.sub(r"//.*", "", (QUI / ICLOUD).read_text(encoding="utf-8"))
if re.findall(r"import (\w+)", swift) != ["Foundation", "UIKit"] or 'copia["here"] = nil' not in swift or swift.count("nube.set(") != 1:
	difetti.append(f"{ICLOUD}: importa altro o manda il codice del dispositivo")
for cosa in re.findall(r"\b(UserDefaults|URLSession|URLRequest|URL\(string|NW\w+|CK\w+|Keychain\w*|SecItem\w*|UIPasteboard|NSLog|print)\b", swift):
	difetti.append(f"{ICLOUD}: {cosa}")
# Il puntatore dell'app per iPad sul Mac: dice al gioco dov'è, e basta.
PUNTATORE = "platforms/ios/puntatore.swift"
swift = re.sub(r"//.*", "", (QUI / PUNTATORE).read_text(encoding="utf-8"))
if set(re.findall(r"import ([\w.]+)", swift)) != {"UIKit", "UIKit.UIGestureRecognizerSubclass"} or set(re.findall(r'setenv\("(\w+)"', swift)) != {"AURORA_POINTER"}:
	difetti.append(f"{PUNTATORE}: importa altro")
for cosa in re.findall(r"\b(UserDefaults|FileManager|URL\w*|NW\w+|Data|Keychain\w*|SecItem\w*|UIPasteboard|NotificationCenter|NSLog|print|write)\b", swift):
	difetti.append(f"{PUNTATORE}: {cosa}")
for file in (QUI / "platforms/ios").rglob("*"):
	if file.is_file() and file.relative_to(QUI).as_posix() not in (ETA, ICLOUD, PUNTATORE):
		difetti.append(f"{file.relative_to(QUI)}: codice nativo non previsto")
print("\n".join(difetti) or "TUTTO BENE: fuori dal browser niente chiamate in rete, permessi o codici del dispositivo; la fascia d'età si chiede e non si tiene, iCloud è solo di chi gioca")
sys.exit(bool(difetti))
