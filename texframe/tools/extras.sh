#!/usr/bin/env bash
# Optional files with fixed names in paper/extras/:
#   texframe/tools/extras.sh [PROJECT]          list them, marking the ones present
#   texframe/tools/extras.sh --check [PROJECT]  warn about files with other names
# PROJECT holds paper/ (default: the repo root). Each style decides where
# each extra goes, and may leave some out (see its frame.tex)
set -euo pipefail
cd "$(dirname "$0")/../.."

# name, then what it is
known=(
    "dedication.tex"       "dedication (theses)"
    "acknowledgments.tex"  "acknowledgments (theses: front matter; articles: before the references)"
    "epigraph.tex"         "epigraph (theses)"
    "approval.tex"         "approval page data: \\approvalDate, \\committeeMember (theses)"
    "approval.pdf"         "signed approval page scan, used instead of approval.tex (theses)"
)
# Folders inside extras/, managed by `just appendices` and `just annexes`
folders=(appendices annexes)

check=false
if [[ ${1:-} == --check ]]; then check=true; shift; fi
dir=${1:-.}/paper/extras

if $check; then
    [[ -d $dir ]] || exit 0
    for path in "$dir"/*; do
        [[ -e $path ]] || continue
        entry=$(basename "$path")
        ok=false
        for (( i = 0; i < ${#known[@]}; i += 2 )); do
            [[ $entry == "${known[i]}" ]] && ok=true
        done
        for folder in "${folders[@]}"; do
            [[ $entry == "$folder" && -d $path ]] && ok=true
        done
        $ok || echo "warning: ${path#./} is not a known extra and is ignored (just extras lists them)" >&2
    done
    exit 0
fi

for (( i = 0; i < ${#known[@]}; i += 2 )); do
    if [[ -e $dir/${known[i]} ]]; then mark='*'; else mark=' '; fi
    printf '%s %-20s %s\n' "$mark" "${known[i]}" "${known[i + 1]}"
done
echo "(* = present in ${dir#./}/; appendices/ and annexes/ also live there)"
