#!/usr/bin/env bash
# Lists open todos: \todo{...} notes in paper/ and TODO comments in code/
# texframe/tools/todo.sh [PROJECT]: PROJECT holds paper/ and code/ (default: the repo root)
set -euo pipefail
cd "$(dirname "$0")/../.."

project=${1:-.}
root=${project#./}; root=${root%/}; [[ $root == . ]] && root= || root=$root/

# file:line:text -> "  file:line  text", in file and line order (sections
# and appendices are numbered, so this follows the document)
show() { sort -t: -k1,1 -k2,2n | sed -E 's/^([^:]+):([0-9]+):(.*)$/  \1:\2  \3/'; }

# \todo{text}: the note's first line (a note can span lines)
paper=$(grep -rnE '\\todo\{' --include='*.tex' "${root}paper" 2>/dev/null |
    grep -v '/_order\.tex:' |
    grep -vE '^[^:]+:[0-9]+:[[:space:]]*%' |  # commented out: not in the PDF
    sed -E 's/^([^:]+:[0-9]+:).*\\todo\{(.*)$/\1\2/; s/\}[^}]*$//' || true)

# TODO as a whole word, in any comment syntax: drop what comes before it
code=$(grep -rnw --exclude-dir=__pycache__ TODO "${root}code" 2>/dev/null |
    sed -E 's/^([^:]+:[0-9]+:).*\bTODO\b:?[[:space:]]*/\1/' || true)

if [[ -z $paper && -z $code ]]; then
    echo "no open todos"
    exit 0
fi
if [[ -n $paper ]]; then
    echo "paper: $(wc -l <<< "$paper")"
    show <<< "$paper"
fi
if [[ -n $code ]]; then
    echo "code: $(wc -l <<< "$code")"
    show <<< "$code"
fi
