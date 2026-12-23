#!/usr/bin/env python3
"""Aurora Squadron a due, in prova: serve il gioco sulla rete di casa e fa conoscere i due telefoni.

Si lancia dalla cartella preparata da tools/due/prepara.sh:  python3 server.py [porta]
Il primo telefono apre l'indirizzo stampato e gioca; il secondo apre lo stesso indirizzo con /joy e fa da levetta.
I due si collegano fra loro (WebRTC). Se la rete non lo permette, la levetta passa da qui. Solo libreria standard.
"""
import json
import os
import socket
import sys
import threading
import time
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "gioco")
EXTRA = os.path.join(HERE, "due")
INJECT = b'<link rel="stylesheet" href="due/gioco.css">\n<script src="due/gioco.js" defer></script>\n</head>'
# L'ultima richiesta di collegamento, la risposta del gioco e l'ultima posizione della levetta.
state = {"offer": None, "answer": None, "stick": None, "at": 0.0}
lock = threading.Lock()
address = ""


def local_ip():
    probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        probe.connect(("10.255.255.255", 1))     # non parte nessun pacchetto: serve solo a scegliere la scheda di rete
        return probe.getsockname()[0]
    except OSError:
        return "127.0.0.1"
    finally:
        probe.close()


class Handler(SimpleHTTPRequestHandler):
    extensions_map = {**SimpleHTTPRequestHandler.extensions_map, ".js": "text/javascript", ".wasm": "application/wasm",
                      ".bin": "application/octet-stream", ".webp": "image/webp"}

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=GAME, **kwargs)

    def log_message(self, *args):
        pass

    def send(self, body, kind="application/json"):
        self.send_response(200)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def reply(self, value):
        self.send(json.dumps(value).encode())

    def do_GET(self):
        path = self.path.split("?")[0]
        if path in ("/", "/index.html"):
            with open(os.path.join(GAME, "index.html"), "rb") as page:
                self.send(page.read().replace(b"</head>", INJECT, 1), "text/html; charset=utf-8")
        elif path in ("/joy", "/joy/"):
            with open(os.path.join(EXTRA, "telefono.html"), "rb") as page:
                self.send(page.read(), "text/html; charset=utf-8")
        elif path == "/due/info":
            self.reply({"join": address + "/joy"})
        elif path == "/due/offer":
            with lock:
                self.reply(state["offer"])
        elif path == "/due/answer":
            with lock:
                self.reply(state["answer"])
        elif path == "/due/stick":
            with lock:
                fresh = state["stick"] is not None and time.monotonic() - state["at"] < 1.5
                self.reply(state["stick"] if fresh else None)
        elif path.startswith("/due/"):
            name = os.path.join(EXTRA, os.path.basename(path))
            if not os.path.isfile(name):
                self.send_error(404)
                return
            with open(name, "rb") as part:
                self.send(part.read(), self.guess_type(name))
        else:
            super().do_GET()

    def do_POST(self):
        key = self.path.removeprefix("/due/")
        length = int(self.headers.get("Content-Length") or 0)
        if key not in ("offer", "answer", "stick") or not 0 < length < 20000:
            self.send_error(400)
            return
        try:
            value = json.loads(self.rfile.read(length))
        except ValueError:
            self.send_error(400)
            return
        with lock:
            state[key] = value
            if key == "stick":
                state["at"] = time.monotonic()
        self.reply(True)


def main():
    global address
    first = int(sys.argv[1]) if len(sys.argv) > 1 else 8000
    for port in range(first, first + 10):
        try:
            server = ThreadingHTTPServer(("0.0.0.0", port), Handler)
            break
        except OSError:
            continue
    else:
        sys.exit("Nessuna porta libera.")
    address = "http://%s:%d" % (local_ip(), port)
    print("\n  AURORA SQUADRON A DUE (prova)\n")
    print("  I due telefoni devono stare sulla stessa rete Wi-Fi del computer.")
    print("  Telefono di chi gioca:       %s" % address)
    print("  Telefono dell'amico (levetta): %s/joy\n" % address)
    print("  Per chiudere: chiudi questa finestra.\n", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
