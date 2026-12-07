#!/usr/bin/env bash
# Builds texframe/demo/ into build/demo/STYLE/ without touching paper/:
# texframe/tools/demo.sh [STYLE|all] (default: the active style)
#
# For each style, the demo's code/gen/ runs and the demo is built, then the
# generators run again (figures need that style's layout) and it is rebuilt
# With "all", every style is built even when one fails, and the exit status
# says whether any did
# Each style's line counts the problems texframe/tools/report.py finds in its log;
# with one style, the problems are listed too
set -euo pipefail
cd "$(dirname "$0")/../.."
source texframe/tools/stylelib.sh

demo=texframe/demo
[[ -d $demo/paper ]] || { echo "error: $demo/paper not found" >&2; exit 1; }

build() {
    local style=$1
    local out=$PWD/build/demo/$style
    local log=$out/demo.log
    local dir
    dir=$(style_dir "$style") || {
        echo "FAIL  $style (no such style)"
        return 1
    }
    mkdir -p "$out"
    # The demo's paper/style is ignored by git, so switching it changes
    # nothing tracked; ../../.. from there is the repo root
    ln -sfn "../../../$dir" $demo/paper/style
    # Generating before the first build too means the files exist when it
    # runs, so latexmk records them and rebuilds when the second run changes them
    if {
        TEXFRAME_BUILD=$out texframe/tools/gen.sh $demo &&
        TEXFRAME_PROJECT=$demo TEXFRAME_BUILD=$out latexmk &&
        TEXFRAME_BUILD=$out texframe/tools/gen.sh $demo &&
        TEXFRAME_PROJECT=$demo TEXFRAME_BUILD=$out latexmk
    } >"$log" 2>&1; then
        local n
        n=$(texframe/tools/report.py --count "$out/main.log")
        echo "ok    $style ($n problem$( (( n == 1 )) || echo s)) -> ${out#"$PWD"/}/main.pdf"
        # One style: the problems themselves (all: just the counts)
        if [[ -z ${quiet:-} ]]; then
            texframe/tools/report.py "$out/main.log" $demo/paper | sed 's/^/      /'
        fi
    else
        echo "FAIL  $style (log: ${log#"$PWD"/})"
        # -file-line-error lines (file:line: message) point at the cause
        grep -m5 -E '^[^ ]+:[0-9]+: ' "$out/main.log" 2>/dev/null | sed 's/^/      /' || true
        return 1
    fi
}

if [[ ${1:-} == all ]]; then
    failed=0 quiet=1
    # Read first: a build reading standard input mustn't swallow the list
    mapfile -t styles < <(style_names)
    for style in "${styles[@]}"; do
        build "$style" || failed=$((failed + 1))
    done
    (( failed == 0 )) || { echo "$failed style(s) failed"; exit 1; }
else
    build "${1:-$(basename "$(readlink paper/style)")}"
fi
