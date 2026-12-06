#!/usr/bin/env bash
# Builds a PDF marking the changes since a git ref: deleted text struck
# through in red, added text underlined in blue: tools/diff.sh REF
#
# Compares the paper at REF (a tag, branch or commit) with the paper as it is
# now, uncommitted changes included. Both are flattened to one file, compared
# with latexdiff, and the result is built with the current style into
# build/diff/, in a scratch copy: paper/ and build/main.pdf are never touched
set -euo pipefail
cd "$(dirname "$0")/.."

ref=${1:-}
[[ -n $ref ]] || { echo "usage: just diff REF (a tag, branch or commit)" >&2; exit 1; }
git rev-parse --verify --quiet "$ref^{commit}" >/dev/null ||
    { echo "error: '$ref' is not a commit, tag or branch" >&2; exit 1; }

root=$PWD
out=$root/build/diff
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# The old paper (and its style), as committed at REF
mkdir -p "$tmp/old"
git archive "$ref" paper styles | tar -x -C "$tmp/old"
# The current one, with everything needed to build it
mkdir -p "$tmp/new"
tar -c --exclude=./build --exclude=./.git --exclude='*/_minted' . | tar -x -C "$tmp/new"

tools/order.sh "$tmp/old" 2>/dev/null
tools/order.sh "$tmp/new"
tools/flatten.py "$tmp/old/paper" > "$tmp/old.tex"
tools/flatten.py "$tmp/new/paper" > "$tmp/new.tex"

# Changes inside texframe's own commands (\genValue keys, \inputCode paths,
# ...) aren't marked: only their text is compared
latexdiff --encoding=utf8 --type=UNDERLINE \
    --append-safecmd='abbr,abbrShort,abbrLong,abbrFull,code' \
    --append-textcmd='hOne,hTwo,hThree' \
    "$tmp/old.tex" "$tmp/new.tex" > "$tmp/new/paper/diff.tex" 2>"$tmp/latexdiff.log" ||
    { cat "$tmp/latexdiff.log" >&2; exit 1; }

mkdir -p "$out"
(cd "$tmp/new" && TEXFRAME_BUILD=$out latexmk paper/diff.tex) >"$out/latexmk.log" 2>&1 || {
    echo "error: the diff didn't build (log: ${out#"$root"/}/diff.log)" >&2
    exit 1
}
echo "changes since $ref: ${out#"$root"/}/diff.pdf"
