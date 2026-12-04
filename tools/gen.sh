#!/usr/bin/env bash
# Runs every executable file in code/gen/ in name order, from the repo root,
# then converts generated values for LaTeX
#
# Generators get the output folder in $TEXFRAME_GENERATED,
# so they never need to hardcode paths, and tools/ on PYTHONPATH,
# so Python generators can `import texframe`
set -euo pipefail
cd "$(dirname "$0")/.."

export TEXFRAME_GENERATED="$PWD/paper/generated"
export PYTHONPATH="$PWD/tools${PYTHONPATH:+:$PYTHONPATH}"
mkdir -p "$TEXFRAME_GENERATED"/{values,tables,figures}
shopt -s nullglob

for f in code/gen/*; do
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

tools/texvals.py
tools/textables.py
