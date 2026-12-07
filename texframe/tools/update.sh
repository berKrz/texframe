#!/usr/bin/env bash
# Updates texframe/ from the template repository: texframe/tools/update.sh
#
# Applies the template's changes to texframe/ since the version this
# project is on (texframe/source) as a three-way merge: your own edits in
# texframe/ are kept, and lines both sides changed become git conflicts
#
# Nothing outside texframe/ is changed; template changes to files you own
# (justfile, flake.nix, ...) are listed for you to look at
#
# The result is staged, not committed, so you can review it first
set -euo pipefail
cd "$(dirname "$0")/../.."

die() { echo "error: $*" >&2; exit 1; }

source_file=texframe/source
[[ -f $source_file ]] || die "$source_file not found"
url=$(sed -n 's/^url=//p' "$source_file")
branch=$(sed -n 's/^branch=//p' "$source_file")
base=$(sed -n 's/^commit=//p' "$source_file")
[[ -n $url ]] || die "no url= line in $source_file"
branch=${branch:-main}

git rev-parse --git-dir >/dev/null 2>&1 || die "not a git repository"
git diff --quiet HEAD -- texframe && git diff --cached --quiet -- texframe ||
    die "texframe/ has uncommitted changes: commit or stash them first"

# The template's history goes in a private ref, not a remote, so remotes
# and pushes stay untouched
echo "fetching $url ($branch)"
git fetch --quiet --no-tags "$url" "+refs/heads/$branch:refs/texframe/$branch" ||
    die "could not fetch $url"
latest=$(git rev-parse "refs/texframe/$branch")

# The version this project is on: recorded by the last update, or else the
# template commit whose texframe/ matches this project's first commit
# ("Use this template" copies the template exactly)
if [[ -z $base ]]; then
    first=$(git rev-list --max-parents=0 HEAD | tail -1)
    tree=$(git rev-parse --quiet --verify "$first:texframe" || true)
    [[ -n $tree ]] || die "can't tell which texframe version this is: set commit= in $source_file"
    base=$(git log --format='%H %T' "$latest" -- texframe |
        while read -r commit _; do
            [[ $(git rev-parse "$commit:texframe" 2>/dev/null) == "$tree" ]] && { echo "$commit"; break; }
        done || true)
    [[ -n $base ]] || die "no template version matches this project's first commit: set commit= in $source_file"
    echo "this project started from texframe ${base:0:7}"
fi
git cat-file -e "$base^{commit}" 2>/dev/null || die "commit $base isn't in $url"

if [[ $(git rev-parse "$base:texframe") == $(git rev-parse "$latest:texframe") ]]; then
    echo "texframe is up to date (${latest:0:7})"
    exit 0
fi

echo
echo "texframe ${base:0:7} -> ${latest:0:7}:"
git log --format='  %h %s' "$base..$latest" -- texframe
if git log --format='%s' "$base..$latest" -- texframe | grep -qE '^[a-z]+(\([^)]*\))?!:'; then
    echo "  (! marks breaking changes: your text may need edits)"
fi

# The template's changes to texframe/, applied on top of yours; with
# --3way, lines both sides changed become conflict markers
echo
merged=true
git diff --binary "$base" "$latest" -- texframe |
    git apply --3way --index --whitespace=nowarn || merged=false
conflicts=$(git diff --name-only --diff-filter=U)
$merged || [[ -n $conflicts ]] ||
    die "the update couldn't be applied; nothing changed (see the messages above)"

# Record the new version (staged with the rest)
sed -i "s/^commit=.*/commit=$latest/" "$source_file"
git add "$source_file"

# Files you own that the template also changed: shown, never touched
owned=(justfile flake.nix .latexmkrc .gitignore .envrc.example)
changed=$(git diff --name-only "$base" "$latest" -- "${owned[@]}")
if [[ -n $changed ]]; then
    echo "the template also changed files you own (not applied):"
    for f in $changed; do
        echo "  $f   see: git diff ${base:0:7} ${latest:0:7} -- $f"
    done
    echo
fi

if [[ -n $conflicts ]]; then
    echo "conflicts (your edits and the template's touch the same lines):"
    echo "$conflicts" | sed 's/^/  /'
    echo "resolve them, then: git add <file> && git commit"
    exit 1
fi

echo "texframe updated and staged; review with: git diff --cached"
echo "commit with: git commit -m \"chore: update texframe to ${latest:0:7}\""
echo "or undo with: git restore --staged --worktree texframe"
