#!/bin/bash
# Conta gli shader che la scheda grafica deve ancora compilare a volo iniziato: ognuno è uno scatto. Vedi scripts/view/shader_warmup.gd.
# tests/platforms/prova_shader.sh [quadro] [secondi] [qualità, 3 alta o 2 telefoni]      serve Linux con xvfb e Mesa (il disegno lo fa il processore)
set -euo pipefail
qui="$(cd "$(dirname "$0")/../.." && pwd)"; lavoro="$(mktemp -d)"
trap 'rm -rf "$lavoro" "$qui/override.cfg"' EXIT
printf '[rendering]\nshader_compiler/shader_cache/enabled=false\n' > "$qui/override.cfg"
HOME="$lavoro" MESA_SHADER_CACHE_DISABLE=true MESA_GLSL=dump xvfb-run -a "$(command -v "${GODOT:-godot}")" --path "$qui" --audio-driver Dummy --fixed-fps 10 \
	--script res://tests/platforms/prova_shader.gd -- quadro="${1:-1}" secondi="${2:-110}" qualita="${3:-3}" > "$lavoro/registro.txt" 2>&1
awk '/^@@/ { dove = $0; voli[$3] = 1; next }
	/declare .* gl_Position\)/ { if (dove) { print "compilato dopo", substr(dove, 4); n++ } else prima++ }
	END { print prima + 0, "shader compilati prima del volo,", n + 0, "dopo"; exit !(length(voli) == 2 && prima && !n) }' "$lavoro/registro.txt" && echo "TUTTO BENE" || { echo "ERRORI"; exit 1; }
