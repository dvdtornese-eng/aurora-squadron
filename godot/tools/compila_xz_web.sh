#!/bin/bash
# Ricompila il decompressore .xz dentro platforms/web/xz.js (11 kB): tools/compila_xz_web.sh <cartella di lavoro>
# La cartella può essere la stessa di tools/compila_motore_web.sh, che ha già Emscripten. Da rifare solo se cambia tools/xz/apri.c.
set -euo pipefail
qui="$(cd "$(dirname "$0")/.." && pwd)"
lavoro="$(mkdir -p "$1" && cd "$1" && pwd)"
cd "$lavoro"
[ -d emsdk ] || { git clone --depth 1 https://github.com/emscripten-core/emsdk.git; emsdk/emsdk install 6.0.12; emsdk/emsdk activate 6.0.12; }
if [ ! -d xz-embedded ]; then
	git init -q xz-embedded
	git -C xz-embedded fetch -q --depth 1 https://github.com/tukaani-project/xz-embedded.git 52f2742ffcc8e19ad8fed94c03b8b16337b28bd0
	git -C xz-embedded checkout -q FETCH_HEAD
fi
source emsdk/emsdk_env.sh
emcc -Oz -flto -sSTANDALONE_WASM --no-entry -sMALLOC=emmalloc -sINITIAL_MEMORY=6MB -sSTACK_SIZE=65536 -sFILESYSTEM=0 \
	-Ixz-embedded/userspace -Ixz-embedded/linux/include/linux -Ixz-embedded/linux/lib/xz "$qui/tools/xz/apri.c" -o apri.wasm
python3 - apri.wasm "$qui/platforms/web/xz.js" <<'PY'
import base64, re, sys
codice = base64.b64encode(open(sys.argv[1], "rb").read()).decode()
testo, n = re.subn(r"const CODICE = '[^']*'", "const CODICE = '%s'" % codice, open(sys.argv[2], encoding="utf-8").read())
assert n == 1
open(sys.argv[2], "w", encoding="utf-8").write(testo)
PY
