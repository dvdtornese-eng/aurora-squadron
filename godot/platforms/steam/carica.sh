#!/bin/bash
# Manda a Steam le versioni per Windows, macOS e Linux: platforms/steam/carica.sh <AppID> <utente Steam> [ramo, di norma «beta»]
# Prima: tools/piattaforme/esporta.sh build/versioni Windows macOS Linux, e steamcmd installato. La password la chiede steamcmd.
# I tre depositi si creano sul sito di Steamworks con i numeri AppID+1 (Windows), +2 (macOS), +3 (Linux).
set -euo pipefail
app="$1"; utente="$2"; ramo="${3:-beta}"
qui="$(cd "$(dirname "$0")/../.." && pwd)"; lavoro="$qui/build/steam"
rm -rf "$lavoro"; mkdir -p "$lavoro/windows" "$lavoro/mac" "$lavoro/linux"
unzip -q "$qui/build/versioni/AuroraSquadron-Windows.zip" -d "$lavoro/windows"
unzip -q "$qui/build/versioni/AuroraSquadron-Mac.zip" -d "$lavoro/mac"
unzip -q "$qui/build/versioni/AuroraSquadron-Linux.zip" -d "$lavoro/linux"
deposito() { printf '\t\t"%s" { "FileMapping" { "LocalPath" "%s/*" "DepotPath" "." "recursive" "1" } }\n' "$1" "$2"; }
{
	printf '"AppBuild"\n{\n\t"AppID" "%s"\n\t"Desc" "%s"\n\t"SetLive" "%s"\n' "$app" "$(git -C "$qui" rev-parse --short HEAD)" "$ramo"
	printf '\t"ContentRoot" "%s"\n\t"BuildOutput" "%s/registro"\n\t"Depots"\n\t{\n' "$lavoro" "$lavoro"
	deposito $((app + 1)) windows; deposito $((app + 2)) mac; deposito $((app + 3)) linux
	printf '\t}\n}\n'
} > "$lavoro/app_build.vdf"
if [ "${PROVA:-}" = 1 ]; then cat "$lavoro/app_build.vdf"; exit; fi      # PROVA=1: prepara tutto senza mandare nulla
"${STEAMCMD:-steamcmd}" +login "$utente" +run_app_build "$lavoro/app_build.vdf" +quit
