#!/usr/bin/env bash
# Numbered NN-name.tex files: new / add / renumber (see justfile for usage)
set -euo pipefail
cd "$(dirname "$0")/.."

dir=paper/sections
mkdir -p "$dir"
shopt -s nullglob

die() { echo "error: $*" >&2; exit 1; }

files()  { local f=("$dir"/[0-9][0-9]-*.tex); printf '%s\n' "${f[@]}"; }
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
    (( ${#existing[@]} == 0 )) || die "section '$1' already exists"
}

stub() {
    local n=$1 name=$2 title
    (( n <= 99 )) || die "section numbers go up to 99"
    title=${name//[-_]/ }
    title=${title^}
    printf '\\hOne{%s}\n\\label{sec:%s}\n\n' "$title" "$name" > "$(path "$n" "$name")"
    echo "created $(path "$n" "$name")"
}

last_num() {
    local last=0 f
    while read -r f; do [[ -n $f ]] && last=$(num "$f"); done < <(files)
    echo "$last"
}

cmd_list() {
    local f
    while read -r f; do [[ -n $f ]] && printf '%02d  %s\n' "$(num "$f")" "$(name "$f")"; done < <(files)
}

cmd_new() {
    (( $# > 0 )) || { cmd_list; return; }
    local n name
    n=$(last_num)
    for name in "$@"; do
        check_name "$name"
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
        [[ -n ${fs[i]} ]] || continue
        n=$(num "${fs[i]}")
        (( n >= at )) && move "${fs[i]}" "$(path $((n + 1)) "$(name "${fs[i]}")")"
    done
    stub "$at" "$name"
}

cmd_renumber() {
    # Ascending order is safe: each file only ever moves to a lower (free) number
    local k=1 f
    while read -r f; do
        [[ -n $f ]] || continue
        move "$f" "$(path "$k" "$(name "$f")")"
        k=$((k + 1))
    done < <(files)
    cmd_list
}

cmd=${1:-}; shift || true
case $cmd in
    new)      cmd_new "$@" ;;
    add)      cmd_add "$@" ;;
    renumber) cmd_renumber "$@" ;;
    *)        die "usage: tools/numbered.sh {new|add|renumber} ..." ;;
esac

tools/order.sh
