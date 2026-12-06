#!/usr/bin/env bash
# Builds demo/ into build/demo/STYLE/ without touching paper/:
# tools/demo.sh [STYLE|all] (default: the active style)
#
# For each style, demo/code/gen/ runs and the demo is built, then the
# generators run again (figures need that style's layout) and it is rebuilt
# With "all", every style is built even when one fails, and the exit status
# says whether any did
# Each style's line counts the problems tools/report.py finds in its log;
# with one style, the problems are listed too
set -euo pipefail
cd "$(dirname "$0")/.."

[[ -d demo/paper ]] || { echo "error: demo/paper not found" >&2; exit 1; }

build() {
    local style=$1
    local out=$PWD/build/demo/$style
    local log=$out/demo.log
    if [[ ! -f styles/$style/frame.tex ]]; then
        echo "FAIL  $style (no styles/$style/frame.tex)"
        return 1
    fi
    mkdir -p "$out"
    # demo/paper/style is ignored by git, so switching it changes nothing tracked
    ln -sfn "../../styles/$style" demo/paper/style
    # Generating before the first build too means the files exist when it
    # runs, so latexmk records them and rebuilds when the second run changes them
    if {
        TEXFRAME_BUILD=$out tools/gen.sh demo &&
        TEXFRAME_PROJECT=demo TEXFRAME_BUILD=$out latexmk &&
        TEXFRAME_BUILD=$out tools/gen.sh demo &&
        TEXFRAME_PROJECT=demo TEXFRAME_BUILD=$out latexmk
    } >"$log" 2>&1; then
        local n
        n=$(tools/report.py --count "$out/main.log")
        echo "ok    $style ($n problem$( (( n == 1 )) || echo s)) -> ${out#"$PWD"/}/main.pdf"
        # One style: the problems themselves (all: just the counts)
        if [[ -z ${quiet:-} ]]; then
            tools/report.py "$out/main.log" demo/paper | sed 's/^/      /'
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
    for dir in styles/*/; do
        build "$(basename "$dir")" || failed=$((failed + 1))
    done
    (( failed == 0 )) || { echo "$failed style(s) failed"; exit 1; }
else
    build "${1:-$(basename "$(readlink paper/style)")}"
fi
