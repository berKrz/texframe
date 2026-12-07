#!/usr/bin/env bash
# Lists the styles (marking the active one), or switches paper/style to
# another one: texframe/tools/style.sh [NAME]
# texframe's styles are in texframe/styles/, yours in styles/ (see stylelib.sh)
set -euo pipefail
cd "$(dirname "$0")/../.."
source texframe/tools/stylelib.sh

active=$(basename "$(readlink paper/style 2>/dev/null || true)")

if (( $# == 0 )); then
    while read -r name; do
        mark=" "; [[ $name == "$active" ]] && mark="*"
        note=""; [[ $(style_dir "$name") == styles/* ]] && note="  (yours)"
        echo "$mark $name$note"
    done < <(style_names)
    exit 0
fi

name=$1
dir=$(style_dir "$name") || {
    echo "error: no style '$name' (no frame.tex in styles/$name/ or texframe/styles/$name/)" >&2
    echo "available:" >&2
    style_names | sed 's/^/  /' >&2
    exit 1
}

ln -sfn "../$dir" paper/style
echo "style: $active -> $name"
# Auxiliary files from another class can break the next build
rm -rf build
