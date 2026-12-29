#!/usr/bin/env python3
"""Legge la versione per iPhone e iPad già costruita e dice se si può mandare allo store: tools/piattaforme/controlla_ios.py <percorso> [parole]
Il percorso è un .ipa, un .xcarchive, una .app o la cartella del progetto esportato da esporta.sh. Non cambia niente e non usa la rete.
Guarda il pacco e non il codice: di Swift qui c'è solo platforms/ios/.
«parole» è un file, tenuto fuori dal repository, con una parola per riga (nomi, indirizzi) che nel pacco non deve comparire.
Esce con 1 se una riga dice «NON PASSA». «DA VEDERE» è ciò che da qui non si può sapere. Non stampa Team ID né nomi: il registro si può pubblicare."""
import hashlib, plistlib, re, shutil, struct, subprocess, sys, tempfile, zipfile
from pathlib import Path

BUNDLE = "com.strangeskies.aurorasquadron"
SDK_MINIMO = 26                       # developer.apple.com/news/upcoming-requirements, dal 28/4/2026
PERMESSI = {"NSMicrophoneUsageDescription", "NSLocalNetworkUsageDescription"}     # gli altri vanno prima decisi nella matrice dei requisiti
LIBRERIE = {"libgodot", "MoltenVK", "AccessKit"}      # nel progetto esportato; nella .app finiscono dentro l'eseguibile
ETA = "com.apple.developer.declared-age-range"      # docs/ETA.md
ICLOUD = "com.apple.developer.ubiquity-kvstore-identifier"      # docs/SALVATAGGI.md
ENTITLEMENTS = {ETA, ICLOUD, "application-identifier", "com.apple.developer.team-identifier", "beta-reports-active", "get-task-allow", "keychain-access-groups"}
# Categoria: come si riconosce nell'eseguibile, motivi che Apple ammette (documentazione «Describing use of required reason API»)
API = {
	"FileTimestamp": (rb"\0_(?:f|l)?stat(?:at)?\0|\0_getattrlist\0|NSFileModificationDate|NSFileCreationDate", {"DDA9.1", "C617.1", "3B52.1", "0A2A.1"}),
	"SystemBootTime": (rb"\0_mach_absolute_time\0|\0systemUptime\0", {"35F9.1", "8FFB.1", "3D61.1"}),
	"DiskSpace": (rb"\0_f?statv?fs\0|NSFileSystemFreeSize|NSURLVolumeAvailableCapacity", {"85F4.1", "E174.1", "7D9E.1", "B728.1"}),
	"ActiveKeyboards": (rb"\0activeInputModes\0", {"3EC4.1", "54BD.1"}),
	"UserDefaults": (rb"_OBJC_CLASS_\$_NSUserDefaults", {"CA92.1", "1C8F.1", "C56D.1", "AC6B.1"}),
}
DI_LAVORO = ("scenes/effects/vfx_lab", "tests/", "docs/", "tools/", "strumenti/", "platforms/")
# Ciò che non deve uscire da casa: percorsi del computer, chiavi, indirizzi email. runner è il computer di chi compila AccessKit, nongnu la lista di FreeType.
PRIVATO = re.compile(rb"/Users/(?!runner\b)\w+|/home/(?!runner\b)[a-z]\w*/|-----BEGIN [A-Z ]*PRIVATE KEY-----\s+[\w+/]{20}|\bgh[pousr]_\w{20,}|\bAKIA[0-9A-Z]{16}\b"
	rb"|[\w.+-]+@(?!nongnu)[a-z\d-]+\.(?:com|it|net|me|org|dev)\b", re.I)
righe = []


def esito(voce, bene, testo):
	righe.append(bene)
	print(f"{ {True: 'PASSA', False: 'NON PASSA', None: 'DA VEDERE'}[bene]:10}{voce}: {testo}")


def impronta(file):
	somma = hashlib.sha256()
	with open(file, "rb") as f:
		while pezzo := f.read(1 << 20): somma.update(pezzo)
	return somma.hexdigest()


def leggi_pacco(file):
	"""Impostazioni del progetto ed elenco dei file di un .pck di Godot."""
	b = file.read_bytes()
	if b[:4] != b"GDPC": raise ValueError("non è un pacco di Godot")
	versione = struct.unpack_from("<I", b, 4)[0]
	if versione != 4: raise ValueError(f"formato {versione} del pacco non conosciuto: Godot è cambiato, va aggiornato questo controllo")
	base, elenco = struct.unpack_from("<QQ", b, 24)
	quanti, qui = struct.unpack_from("<I", b, elenco)[0], elenco + 4
	files = {}
	for _ in range(quanti):
		lungo = struct.unpack_from("<I", b, qui)[0]
		nome = b[qui + 4:qui + 4 + lungo].rstrip(b"\0").decode().removeprefix("res://")
		files[nome] = struct.unpack_from("<QQ", b, qui + 4 + lungo)
		qui += 4 + lungo + 36
	inizio, peso = files["project.binary"]
	p, chiavi, qui = b[base + inizio:base + inizio + peso], {}, 8
	for _ in range(struct.unpack_from("<I", p, 4)[0]):
		lungo = struct.unpack_from("<I", p, qui)[0]
		nome, qui = p[qui + 4:qui + 4 + lungo].decode(), qui + 4 + lungo
		lungo, qui = struct.unpack_from("<I", p, qui)[0], qui + 4
		tipo = struct.unpack_from("<I", p, qui)[0] & 0xFF
		if tipo == 1: chiavi[nome] = bool(struct.unpack_from("<I", p, qui + 4)[0])
		elif tipo == 4: chiavi[nome] = p[qui + 8:qui + 8 + struct.unpack_from("<I", p, qui + 4)[0]].decode()
		qui += lungo
	return chiavi, files


def testo_del(file, byte):
	"""Il testo di un file del pacco: gli script compilati sono compressi e coi nomi mascherati, li apre solo chi ha `zstandard` (pip)."""
	if byte[:4] not in (b"GDSC", b"RSCC"): return byte
	import zstandard
	apri = zstandard.ZstdDecompressor().decompress
	if byte[:4] == b"GDSC":
		grande = struct.unpack_from("<I", byte, 8)[0]
		dentro = apri(byte[12:], max_output_size=grande) if grande else byte[12:]
		quanti, qui, nomi = struct.unpack_from("<I", dentro, 0)[0], 16, []
		for _ in range(quanti):
			lungo = struct.unpack_from("<I", dentro, qui)[0]
			nomi.append(bytes(b ^ 0xB6 for b in dentro[qui + 4:qui + 4 + 4 * lungo:4]))
			qui += 4 + 4 * lungo
		return b" ".join(nomi) + b"\0" + dentro[qui:]
	pezzo, tutto = struct.unpack_from("<II", byte, 8)
	misure, qui, dentro = struct.unpack_from(f"<{tutto // pezzo + 1}I", byte, 16), 16 + 4 * (tutto // pezzo + 1), b""
	for lungo in misure:
		dentro += apri(byte[qui:qui + lungo], max_output_size=pezzo)
		qui += lungo
	return dentro


def riservatezza(pacco, files, radice, parole):
	"""Note di lavoro e dati di persone: nel pacco, file per file, e in tutto ciò che sta accanto."""
	intero = pacco.read_bytes()
	base, vietate = struct.unpack_from("<Q", intero, 24)[0], re.compile(rb"\b(?:" + b"|".join(re.escape(p.encode()) for p in parole) + rb")\b", re.I) if parole else None
	note, privati, chiusi = [], [], 0
	def cerca(nome, testo):
		for segno in filter(None, (PRIVATO, vietate)):
			if segno.search(testo): privati.append(nome)
	for nome, (inizio, peso) in files.items():
		if nome.endswith((".ctex", ".sample", ".oggvorbisstr", ".fontdata", ".image", ".ctexarray")): continue
		try: testo = testo_del(nome, intero[base + inizio:base + inizio + peso])
		except ImportError:
			chiusi += 1
			continue
		cerca(nome, testo)
		if nome.endswith(".json") and b'"note"' in testo or nome.startswith("data/joy/") and re.search(rb"(?m)/\*|<!--|(?:^|\s)// ", testo): note.append(nome)
	for file in radice.rglob("*"):
		if file.is_file() and file != pacco and "simulator" not in str(file): cerca(file.name, file.read_bytes())
	esito("Note di lavoro", not note, ", ".join(note[:5]) or "nessuna")
	if chiusi and not privati: esito("Dati di persone", None, f"{chiusi} file compressi non letti: pip install zstandard")
	else: esito("Dati di persone", not privati, ", ".join(sorted(set(privati))[:5]) or "nessun nome, indirizzo, chiave o percorso di un computer" + ("" if parole else " (nomi non cercati: manca il file delle parole)"))


def controlla(radice, sorgente, parole):
	progetto = (radice / "AuroraSquadron.xcodeproj").is_dir()
	info_file = next(radice.glob("*/*-Info.plist")) if progetto else radice / "Info.plist"
	info = plistlib.loads(info_file.read_bytes())
	pacco = next(radice.glob("*.pck"))
	motore = radice / "AuroraSquadron.xcframework/ios-arm64/libgodot.a" if progetto else radice / info.get("CFBundleExecutable", "AuroraSquadron")
	codice = motore.read_bytes()
	if not progetto:
		print(f"Versione {info.get('CFBundleShortVersionString')} ({info.get('CFBundleVersion')}), iOS {info.get('MinimumOSVersion')} o successivo")
	for file in ([sorgente] if sorgente.is_file() else [motore, pacco]): print(f"SHA-256 {impronta(file)}  {file.name}")

	chiavi, files = leggi_pacco(pacco)
	etichette = {e.strip() for e in chiavi.get("_custom_features", "").split(",")} | {"ios", "mobile"}
	valori = [v for k, v in chiavi.items() if k.startswith("game/everything_open.") and k.rsplit(".", 1)[1] in etichette]
	aperto = any(valori) if valori else chiavi.get("game/everything_open", False)
	esito("Contenuti", not aperto, "tutto sbloccato, versione di prova" if aperto else "chiusi, si aprono giocando")
	intrusi = [f for f in files if f.startswith(DI_LAVORO)]
	esito("File di lavoro", not intrusi, ", ".join(intrusi[:5]) or f"nessuno fra i {len(files)} del pacco")

	riservatezza(pacco, files, radice, parole)

	manifesti = [radice / "PrivacyInfo.xcprivacy"]
	if not manifesti[0].is_file():
		esito("Privacy manifest", False, "PrivacyInfo.xcprivacy non c'è")
	else:
		m = plistlib.loads(manifesti[0].read_bytes())
		male = [k for k in ("NSPrivacyTracking", "NSPrivacyTrackingDomains", "NSPrivacyCollectedDataTypes") if m.get(k)]
		esito("Privacy manifest", not male, "dichiara " + ", ".join(male) + ": il gioco non lo fa" if male else "nessun tracciamento, nessun dato raccolto")
		detti = {a["NSPrivacyAccessedAPIType"].removeprefix("NSPrivacyAccessedAPICategory"): set(a["NSPrivacyAccessedAPITypeReasons"])
			for a in m.get("NSPrivacyAccessedAPITypes", [])}
		male = [f"{n} usata e non dichiarata" for n, (segno, _) in API.items() if n not in detti and re.search(segno, codice)]
		male += [f"{n} con motivi non ammessi" for n, motivi in detti.items() if not motivi or not motivi <= API.get(n, (b"", set()))[1]]
		esito("API con motivo", not male, "; ".join(male) or "dichiarate: " + ", ".join(sorted(detti)))

	permessi = {k: v for k, v in info.items() if k.endswith("UsageDescription")}
	male = [f"{k} vuoto" for k, v in permessi.items() if not str(v).strip()] + [f"{k} non previsto" for k, v in permessi.items() if str(v).strip() and k not in PERMESSI]
	if b"requestRecordPermission" in codice and "NSMicrophoneUsageDescription" not in permessi: male.append("il motore nomina il microfono e manca il motivo")
	esito("Permessi", not male, "; ".join(male) or ", ".join(sorted(permessi)) or "nessuno")
	esito("Rete", not info.get("NSAppTransportSecurity", {}).get("NSAllowsArbitraryLoads"), "NSAllowsArbitraryLoads" if "NSAppTransportSecurity" in info else "nessuna eccezione")
	cifra = info.get("ITSAppUsesNonExemptEncryption")
	esito("Crittografia", cifra is False, "ITSAppUsesNonExemptEncryption = no" if cifra is False else f"ITSAppUsesNonExemptEncryption = {cifra}")

	if progetto:
		trovate = {x.stem for x in radice.glob("*.xcframework") if (x / "ios-arm64").is_dir()} - LIBRERIE - {"AuroraSquadron"}
	else:
		trovate = {x.name for x in (radice / "Frameworks").glob("*")} | {x.name for x in (radice / "PlugIns").glob("*")} if radice.is_dir() else set()
	esito("Librerie", not trovate, "non previste: " + ", ".join(sorted(trovate)) if trovate else "nessuna oltre al motore")
	if progetto:
		esito("SDK e firma", None, "si leggono sulla .app o sull'archivio")
		return

	esito("Bundle ID", info.get("CFBundleIdentifier") == BUNDLE, str(info.get("CFBundleIdentifier")))
	sdk = re.search(r"\d+", info.get("DTSDKName", ""))
	esito("SDK", bool(sdk) and int(sdk[0]) >= SDK_MINIMO, info.get("DTSDKName", "sconosciuto"))
	if not (radice / "_CodeSignature").is_dir() or not shutil.which("codesign"):
		esito("Firma", None, "l'app non è firmata" if shutil.which("codesign") else "si legge solo su un Mac")
		return
	valida = subprocess.run(["codesign", "--verify", "--deep", "--strict", str(radice)], capture_output=True).returncode == 0
	uscita = subprocess.run(["codesign", "-d", "--entitlements", "-", "--xml", str(radice)], capture_output=True).stdout
	diritti = plistlib.loads(uscita) if uscita.strip() else {}
	male = ([] if valida else ["firma non valida"]) + ([] if diritti.get(ETA) else ["manca il permesso per la fascia d'età"]) + ([] if diritti.get(ICLOUD) else ["manca il permesso per iCloud"]) + sorted(set(diritti) - ENTITLEMENTS) + (["è una firma di sviluppo"] if diritti.get("get-task-allow") else [])
	esito("Firma", not male, "; ".join(male) or "valida, per la distribuzione, coi soli diritti in più della fascia d'età e di iCloud")


def main():
	if len(sys.argv) not in (2, 3): sys.exit(__doc__)
	parole = [p.strip() for p in Path(sys.argv[2]).read_text().splitlines() if p.strip()] if len(sys.argv) == 3 else []
	sorgente = Path(sys.argv[1])
	with tempfile.TemporaryDirectory() as cartella:
		radice = sorgente
		if sorgente.suffix == ".ipa":
			# Su un Mac `ditto` conserva la firma; altrove basta aprirlo
			if shutil.which("ditto"): subprocess.run(["ditto", "-xk", str(sorgente), cartella], check=True)
			else: zipfile.ZipFile(sorgente).extractall(cartella)
			radice = next(Path(cartella).glob("Payload/*.app"))
		elif sorgente.suffix == ".xcarchive":
			radice = next(sorgente.glob("Products/Applications/*.app"))
		controlla(radice, sorgente, parole)
	male, manca = righe.count(False), righe.count(None)
	print(f"{'NON VA MANDATA' if male else 'CONTROLLO INCOMPLETO' if manca else 'A POSTO'}: {righe.count(True)} passano, {male} non passano, {manca} da vedere")
	sys.exit(1 if male else 0)


main()
