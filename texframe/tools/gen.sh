#!/usr/bin/env bash
# Runs every executable file in code/gen/ in name order, from the repo root,
# then converts generated values for LaTeX: texframe/tools/gen.sh [PROJECT]
#
# PROJECT is a folder holding paper/ and code/ (default: the repo root);
# its LaTeX build folder comes from $TEXFRAME_BUILD (default: build/)
#
# Generators get the output folder in $TEXFRAME_GENERATED,
# so they never need to hardcode paths, and texframe/tools/ on PYTHONPATH,
# so Python generators can `import texframe`
set -euo pipefail
cd "$(dirname "$0")/../.."

project=${1:-.}
[[ -d $project/paper ]] || { echo "error: $project/paper not found" >&2; exit 1; }
project=$(cd "$project" && pwd)

export TEXFRAME_GENERATED="$project/paper/generated"
export TEXFRAME_BUILD="${TEXFRAME_BUILD:-$PWD/build}"
export PYTHONPATH="$PWD/texframe/tools${PYTHONPATH:+:$PYTHONPATH}"
mkdir -p "$TEXFRAME_GENERATED"/{values,tables,figures}
shopt -s nullglob

for f in "$project"/code/gen/*; do
    [[ -f $f ]] || continue
    if [[ ! -x $f ]]; then
        echo "--- skipping $f (not executable)"
        continue
    fi
    if [[ $(head -c2 "$f") != '#!' ]]; then
        echo "error: $f has no shebang line (e.g. #!/usr/bin/env python3)" >&2
        exit 1
    fi
    echo "==> $f"
    "$f"
done

texframe/tools/texvals.py
texframe/tools/textables.py
