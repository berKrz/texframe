#!/usr/bin/env bash
# Lists the styles in styles/ (marking the active one), or switches
# paper/style to another one: tools/style.sh [NAME]
set -euo pipefail
cd "$(dirname "$0")/.."

active=$(basename "$(readlink paper/style 2>/dev/null || true)")

if (( $# == 0 )); then
    for dir in styles/*/; do
        name=$(basename "$dir")
        if [[ $name == "$active" ]]; then
            echo "* $name"
        else
            echo "  $name"
        fi
    done
    exit 0
fi

name=$1
[[ -f styles/$name/frame.tex ]] || {
    echo "error: no style '$name' (styles/$name/frame.tex not found)" >&2
    echo "available:" >&2
    for dir in styles/*/; do echo "  $(basename "$dir")" >&2; done
    exit 1
}

ln -sfn "../styles/$name" paper/style
echo "style: $active -> $name"
# Auxiliary files from another class can break the next build
rm -rf build
