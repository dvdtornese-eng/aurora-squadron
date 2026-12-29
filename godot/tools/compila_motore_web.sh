#!/bin/bash
# Ricompila il motore ridotto della versione web, platforms/web/motore.zip (usato dal profilo «Web» di export_presets.cfg).
# È Godot 4.8 stabile senza le parti che un gioco 2D non usa: da scaricare pesa 4,1 MB invece di 9,5. Le classi tolte una per una
# sono in platforms/web/motore.json; tools/controlla_motore_web.py ferma l'esportazione se il gioco ne usa una.
#     tools/compila_motore_web.sh <cartella di lavoro vuota>        circa 10 minuti e 6 GB di disco
# Servono git, python3 e un compilatore C++. Da rifare solo se cambia la versione di Godot o se il gioco usa una parte esclusa
# (fisica, navigazione, 3D, video, OpenType avanzato, SVG, rete WebSocket…): in quel caso si aggiunge il modulo qui sotto.
set -euo pipefail
qui="$(cd "$(dirname "$0")/.." && pwd)"
lavoro="$(mkdir -p "$1" && cd "$1" && pwd)"
cd "$lavoro"
[ -d src ] || git clone --depth 1 --branch 4.8-stable https://github.com/godotengine/godot.git src
[ -d emsdk ] || git clone --depth 1 https://github.com/emscripten-core/emsdk.git
emsdk/emsdk install 6.0.12 && emsdk/emsdk activate 6.0.12
[ -d venv ] || python3 -m venv venv
venv/bin/pip -q install scons zstandard
cd src
for p in "$qui"/tools/motore/*.patch; do git apply --check "$p" 2>/dev/null && git apply "$p"; done      # correzioni nostre: il perché è in cima a ogni file
source ../emsdk/emsdk_env.sh
../venv/bin/scons platform=web target=template_release arch=wasm32 threads=no production=yes lto=full scu_build=yes \
	disable_3d=yes disable_physics_2d=yes disable_physics_3d=yes disable_navigation_2d=yes disable_navigation_3d=yes disable_xr=yes \
	disable_advanced_gui=yes build_profile="$qui/platforms/web/motore.json" \
	deprecated=no minizip=no vulkan=no forward_plus_renderer=no forward_mobile_renderer=no accesskit=no sdl=no \
	modules_enabled_by_default=no module_gdscript_enabled=yes module_freetype_enabled=yes module_text_server_fb_enabled=yes \
	module_ogg_enabled=yes module_vorbis_enabled=yes module_interactive_music_enabled=yes module_webp_enabled=yes \
	module_noise_enabled=yes -j"$(nproc)"
cp bin/godot.web.template_release.wasm32.nothreads.zip "$qui/platforms/web/motore.zip"
