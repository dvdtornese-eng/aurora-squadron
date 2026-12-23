#!/bin/bash
# La versione di main è davvero sul sito? Da lanciare prima di dire «fatto»:  godot/tools/pubblicata.sh
# Computer e telefono aprono la stessa pagina: se è pubblicata, la sigla qui sotto è quella che si legge sulla copertina di tutti e due.
# Esce con 0 se è online, 1 se non lo è, 2 se il flusso sta ancora lavorando. Serve gh, o un GH_TOKEN che legga le Actions.
set -euo pipefail
cd "$(dirname "$0")/../.."
repo="${GITHUB_REPOSITORY:-dvdtornese-eng/aurora-squadron}"
git fetch -q origin main
testa="$(git rev-parse origin/main)"
# L'ultimo giro partito da main: i commit che toccano solo i documenti non ne fanno partire uno
read -r giro sha stato esito < <(gh api "repos/$repo/actions/workflows/godot.yml/runs?branch=main&event=push&per_page=1" \
	--jq '.workflow_runs[0] | [.id, .head_sha, .status, (.conclusion // "-")] | @tsv')
git cat-file -e "$sha^{commit}" 2>/dev/null || git fetch -q origin "$sha"
if ! git diff --quiet "$sha" "$testa" -- godot ':(exclude,glob)godot/**/*.md' .github/workflows/godot.yml; then
	echo "NON ANCORA: main (${testa:0:7}) ha modifiche al gioco dopo l'ultimo giro (${sha:0:7})"; exit 2
fi
if [ "$stato" != completed ]; then echo "NON ANCORA: il giro di ${sha:0:7} è in corso, https://github.com/$repo/actions/runs/$giro"; exit 2; fi
# Senza credenziali il giro finisce bene lo stesso ma salta il caricamento: conta il passo che rilegge la versione dal server
letta="$(gh api "repos/$repo/actions/runs/$giro/jobs" --jq '[.jobs[].steps[] | select(.name == "Controlla che sul server ci sia questa versione") | .conclusion][0] // "assente"')"
if [ "$esito" != success ] || [ "$letta" != success ]; then
	echo "NON PUBBLICATA: giro $esito, controllo sul server $letta, https://github.com/$repo/actions/runs/$giro"; exit 1
fi
echo "ONLINE, computer e telefono: «$(git log -1 --format=%cd --date=format:'%d/%m %H:%M' "$sha") · ${sha:0:7}»"
