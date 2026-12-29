#!/usr/bin/env python3
"""Prova di tools/piattaforme/controlla_ios.py: costruisce app finte, una buona e tante con un difetto solo, e guarda che venga trovato quello.
Uso: python3 tests/platforms/prova_controlla_ios.py   (un attimo, senza Mac e senza Godot)"""
import plistlib, struct, subprocess, sys, tempfile, zipfile
from pathlib import Path

CONTROLLO = Path(__file__).resolve().parents[2] / "tools/piattaforme/controlla_ios.py"
INFO = {"CFBundleIdentifier": "com.strangeskies.aurorasquadron", "CFBundleShortVersionString": "1.0.0", "CFBundleVersion": "1", "MinimumOSVersion": "15.0",
	"UIDeviceFamily": [1, 2], "ITSAppUsesNonExemptEncryption": False, "DTSDKName": "iphoneos27.3", "UILaunchStoryboardName": "Launch Screen",
	"NSMicrophoneUsageDescription": "Aurora Squadron does not use the microphone."}
DATE = {"NSPrivacyAccessedAPIType": "NSPrivacyAccessedAPICategoryFileTimestamp", "NSPrivacyAccessedAPITypeReasons": ["C617.1"]}
PRIVACY = {"NSPrivacyTracking": False, "NSPrivacyAccessedAPITypes": [DATE]}
MOTORE = b"\0_fstat\0requestRecordPermissionWithCompletionHandler:\0"


def stringa(testo): return struct.pack("<I", len(testo)) + testo.encode()


def pacco(chiavi, files=("scripts/a.gdc",)):
	"""Un .pck come quelli di Godot 4.8, con le sole cose che il controllo legge."""
	voci = b""
	for nome, valore in chiavi.items():
		dato = struct.pack("<II", 1, valore) if isinstance(valore, bool) else struct.pack("<I", 4) + stringa(valore) + b"\0" * (-len(valore) % 4)
		voci += stringa(nome) + struct.pack("<I", len(dato)) + dato
	progetto = b"ECFG" + struct.pack("<I", len(chiavi)) + voci
	voci, dati = [("project.binary", 0, len(progetto))], progetto
	for f in files:
		nome, dentro = f if isinstance(f, tuple) else (f, b"")
		voci.append((nome, len(dati), len(dentro)))
		dati += dentro
	elenco = struct.pack("<I", len(voci))
	for nome, inizio, peso in voci:
		elenco += stringa(nome) + struct.pack("<QQ", inizio, peso) + b"\0" * 20
	return b"GDPC" + struct.pack("<IIIII", 4, 4, 8, 0, 2) + struct.pack("<QQ", 112, 112 + len(dati)) + b"\0" * 72 + dati + elenco


CHIUSO = {"game/everything_open": True, "game/everything_open.store": False, "_custom_features": "store"}


def esegui(cartella, info=None, privacy=PRIVACY, chiavi=CHIUSO, files=("scripts/a.gdc",), motore=MOTORE, extra=(), ipa=False, parole=None):
	app = Path(cartella) / "Payload/AuroraSquadron.app"
	app.mkdir(parents=True)
	(app / "Info.plist").write_bytes(plistlib.dumps({k: v for k, v in {**INFO, **(info or {})}.items() if v is not None}))
	if privacy is not None: (app / "PrivacyInfo.xcprivacy").write_bytes(plistlib.dumps(privacy))
	(app / "AuroraSquadron").write_bytes(motore)
	(app / "AuroraSquadron.pck").write_bytes(pacco(chiavi, files))
	for nome in extra:
		(app / nome).parent.mkdir(parents=True, exist_ok=True)
		(app / nome).write_bytes(b"x")
	dove = app
	if ipa:
		dove = Path(cartella) / "gioco.ipa"
		with zipfile.ZipFile(dove, "w") as z:
			for f in app.rglob("*"): z.write(f, f.relative_to(cartella))
	vietate = []
	if parole:
		vietate = [str(Path(cartella) / "parole")]
		Path(vietate[0]).write_text(parole)
	r = subprocess.run([sys.executable, str(CONTROLLO), str(dove), *vietate], capture_output=True, text=True)
	return r.returncode, [riga for riga in r.stdout.splitlines() if riga.startswith("NON PASSA")], r.stdout + r.stderr


CASI = [  # nome, difetto, parola che deve stare nell'unica riga «NON PASSA» (None = deve passare)
	("app a posto", {}, None),
	("app a posto dentro un .ipa", {"ipa": True}, None),
	("chiuso anche nel valore di base", {"chiavi": {"game/everything_open": False}}, None),
	("tutto sbloccato", {"chiavi": {"game/everything_open": True}}, "Contenuti"),
	("chiuso solo per una parola che il pacco non ha", {"chiavi": {"game/everything_open": True, "game/everything_open.store": False}}, "Contenuti"),
	("motivo di un permesso vuoto", {"info": {"NSCameraUsageDescription": ""}}, "Permessi"),
	("permesso non previsto", {"info": {"NSContactsUsageDescription": "To find friends."}}, "Permessi"),
	("microfono nominato senza motivo", {"info": {"NSMicrophoneUsageDescription": None}}, "Permessi"),
	("privacy manifest assente", {"privacy": None}, "Privacy manifest"),
	("tracciamento acceso", {"privacy": {**PRIVACY, "NSPrivacyTracking": True}}, "Privacy manifest"),
	("API usata e non dichiarata", {"motore": MOTORE + b"_OBJC_CLASS_$_NSUserDefaults\0"}, "API con motivo"),
	("motivo che Apple non prevede", {"privacy": {**PRIVACY, "NSPrivacyAccessedAPITypes": [{**DATE, "NSPrivacyAccessedAPITypeReasons": ["CA92.1"]}]}}, "API con motivo"),
	("libreria in più", {"extra": ("Frameworks/Pubblica.framework/Pubblica",)}, "Librerie"),
	("crittografia senza risposta", {"info": {"ITSAppUsesNonExemptEncryption": None}}, "Crittografia"),
	("nome del pacco di prova", {"info": {"CFBundleIdentifier": "com.strangeskies.aurorasquadron.prova"}}, "Bundle ID"),
	("SDK vecchio", {"info": {"DTSDKName": "iphoneos18.5"}}, "SDK"),
	("prove dentro il pacco", {"files": ("tests/prova.gdc",)}, "File di lavoro"),
	("scena di lavoro dentro il pacco", {"files": ("scenes/effects/vfx_lab.gdc",)}, "File di lavoro"),
	("nota di lavoro in un elenco", {"files": (("assets/a.json", b'{"note": "da rifare"}'),)}, "Note di lavoro"),
	("commento nella pagina del secondo telefono", {"files": (("data/joy/joy.js", b"let a = 1;   // da rifare\n"),)}, "Note di lavoro"),
	("indirizzo che non è un commento", {"files": (("data/joy/joy.js", b"const a = 'ws://' + b;\n"),)}, None),
	("percorso di un computer", {"files": (("data/a.json", b'{"da": "/Users/mario/gioco"}'),)}, "Dati di persone"),
	("email", {"motore": MOTORE + b"mario@example.com\0"}, "Dati di persone"),
	("nome vietato", {"files": (("data/a.json", b'{"di": "Mario"}'),), "parole": "mario\n"}, "Dati di persone"),
	("parola che contiene un nome vietato", {"files": (("data/a.json", b'{"di": "marionetta"}'),), "parole": "mario\n"}, None),
	("traffico in chiaro permesso", {"info": {"NSAppTransportSecurity": {"NSAllowsArbitraryLoads": True}}}, "Rete"),
]

errori = 0
for nome, difetto, parola in CASI:
	with tempfile.TemporaryDirectory() as cartella:
		codice, righe, tutto = esegui(cartella, **difetto)
	bene = codice == 0 and not righe if parola is None else codice == 1 and len(righe) == 1 and parola in righe[0]
	print(("bene     " if bene else "SBAGLIATO"), nome)
	if not bene:
		errori += 1
		print("   " + "\n   ".join(tutto.splitlines()[-12:]))
print(f"{len(CASI) - errori} su {len(CASI)}")
sys.exit(1 if errori else 0)
