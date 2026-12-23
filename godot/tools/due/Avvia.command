#!/bin/bash
# Doppio clic: apre il gioco a due sulla rete di casa. Gli indirizzi da aprire sui telefoni compaiono qui.
cd "$(dirname "$0")" && exec python3 server.py
