#!/usr/bin/env bash
# Numbered NN-name.tex files in paper/sections/, paper/extras/appendices/
# and paper/extras/annexes/: texframe/tools/numbered.sh KIND {new|add|renumber} ...
#   KIND      sections | appendices | annexes (all: renumber only)
#   new       list the files, or append new ones: new NAME...
#   add       insert one, shifting later ones: add NAME POSITION
#   renumber  close numbering gaps (01, 02, 03, ...)
# The appendices and annexes folders are optional, created on first use
set -euo pipefail
cd "$(dirname "$0")/../.."

die() { echo "error: $*" >&2; exit 1; }

kind=${1:-}; shift || true
case $kind in
    sections)   noun=section;  label=sec; dir=paper/sections ;;
    appendices) noun=appendix; label=apx; dir=paper/extras/appendices ;;
    annexes)    noun=annex;    label=anx; dir=paper/extras/annexes ;;
    all)        ;;
    *)          die "usage: texframe/tools/numbered.sh {sections|appendices|annexes|all} {new|add|renumber} ..." ;;
esac
shopt -s nullglob

files()  { local f=("$dir"/[0-9][0-9]-*.tex); (( ${#f[@]} == 0 )) || printf '%s\n' "${f[@]}"; }
num()    { local b; b=$(basename "$1"); echo $((10#${b:0:2})); }
name()   { local b; b=$(basename "$1" .tex); echo "${b:3}"; }
path()   { printf '%s/%02d-%s.tex' "$dir" "$1" "$2"; }

# Moves via git when the file is tracked, so history follows the rename
move() {
    [[ $1 == "$2" ]] && return
    if git ls-files --error-unmatch -- "$1" >/dev/null 2>&1; then
        git mv -- "$1" "$2"
    else
        mv -- "$1" "$2"
    fi
}

check_name() {
    [[ $1 =~ ^[a-z0-9][a-z0-9_-]*$ ]] || die "invalid name '$1' (use a-z, 0-9, - and _)"
    local existing=("$dir"/[0-9][0-9]-"$1".tex)
    (( ${#existing[@]} == 0 )) || die "$noun '$1' already exists"
}

stub() {
    local n=$1 name=$2 title
    (( n <= 99 )) || die "$noun numbers go up to 99"
    title=${name//[-_]/ }
    title=${title^}
    mkdir -p "$dir"
    printf '\\hOne{%s}\n\\label{%s:%s}\n\n' "$title" "$label" "$name" > "$(path "$n" "$name")"
    echo "created $(path "$n" "$name")"
}

last_num() {
    local last=0 f
    while read -r f; do last=$(num "$f"); done < <(files)
    echo "$last"
}

cmd_list() {
    local f
    while read -r f; do printf '%02d  %s\n' "$(num "$f")" "$(name "$f")"; done < <(files)
}

cmd_new() {
    (( $# > 0 )) || { cmd_list; return; }
    local n name seen=" "
    # Check every name first, so a bad one creates nothing
    for name in "$@"; do
        check_name "$name"
        [[ $seen == *" $name "* ]] && die "'$name' given twice"
        seen+="$name "
    done
    n=$(last_num)
    for name in "$@"; do
        n=$((n + 1))
        stub "$n" "$name"
    done
}

cmd_add() {
    (( $# == 2 )) || die "usage: add NAME POSITION"
    local name=$1 at=$2 i n
    [[ $at =~ ^[0-9]+$ ]] && (( at >= 1 )) || die "position must be a positive integer"
    check_name "$name"

    # Shift from the end so renames never collide
    mapfile -t fs < <(files)
    for (( i = ${#fs[@]} - 1; i >= 0; i-- )); do
        n=$(num "${fs[i]}")
        (( n >= at )) && move "${fs[i]}" "$(path $((n + 1)) "$(name "${fs[i]}")")"
    done
    stub "$at" "$name"
}

cmd_renumber() {
    # Ascending order is safe: each file only ever moves to a lower (free) number
    local k=1 f
    while read -r f; do
        move "$f" "$(path "$k" "$(name "$f")")"
        k=$((k + 1))
    done < <(files)
    cmd_list
}

cmd=${1:-}; shift || true
if [[ $kind == all ]]; then
    [[ $cmd == renumber ]] || die "'all' only works with renumber"
    for k in sections appendices annexes; do
        # Folders without files print nothing
        out=$("$0" "$k" renumber)
        [[ -z $out ]] || { echo "$k:"; echo "$out" | sed 's/^/  /'; }
    done
    texframe/tools/order.sh
    exit
fi

case $cmd in
    new)      cmd_new "$@" ;;
    add)      cmd_add "$@" ;;
    renumber) cmd_renumber "$@" ;;
    *)        die "usage: texframe/tools/numbered.sh $kind {new|add|renumber} ..." ;;
esac

texframe/tools/order.sh
