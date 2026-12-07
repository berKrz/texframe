# texframe's recipes, imported by the project's justfile. `just update`
# manages this file: put your own recipes in the justfile instead

# Imported recipes start in this file's folder (in some just versions), so
# every recipe moves to the project root first
root := justfile_directory()
pdf := "build/main.pdf"
opener := if os() == "macos" { "open" } else { "setsid -f xdg-open" }

# Compile the paper, then report its problems (undefined references, ...)
build:
    @cd "{{ root }}" && latexmk
    @cd "{{ root }}" && texframe/tools/report.py build/main.log

# Recompile on every save, reporting problems after each build
watch:
    @cd "{{ root }}" && latexmk -pvc -view=none -e '$success_cmd = q("{{ root }}/texframe/tools/report.py" "{{ root }}/build/main.log")'

# Remove all build output, including minted's cache of highlighted code
clean:
    @cd "{{ root }}" && rm -rf build paper/_minted texframe/demo/paper/_minted

# Open the compiled PDF
open: build
    @cd "{{ root }}" && {{ opener }} {{ pdf }} >/dev/null 2>&1

# List sections, or append new ones: just sections intro method results
sections *names:
    @cd "{{ root }}" && texframe/tools/numbered.sh sections new {{ names }}

# Insert a section at a position, shifting later ones (e.g. "just section-add discussion 4")
section-add name position:
    @cd "{{ root }}" && texframe/tools/numbered.sh sections add {{ name }} {{ position }}

# List appendices, or append new ones (optional; printed after the references)
appendices *names:
    @cd "{{ root }}" && texframe/tools/numbered.sh appendices new {{ names }}

# Insert an appendix at a position, shifting later ones
appendix-add name position:
    @cd "{{ root }}" && texframe/tools/numbered.sh appendices add {{ name }} {{ position }}

# List annexes, or append new ones (optional; material by others, after the appendices)
annexes *names:
    @cd "{{ root }}" && texframe/tools/numbered.sh annexes new {{ names }}

# Insert an annex at a position, shifting later ones
annex-add name position:
    @cd "{{ root }}" && texframe/tools/numbered.sh annexes add {{ name }} {{ position }}

# Count words, PDF lines, pages, figures, tables, code, references and todos
count: build
    @cd "{{ root }}" && texframe/tools/count.py

# Mark the changes since REF (a tag, branch or commit) in build/diff/diff.pdf
diff ref:
    @cd "{{ root }}" && texframe/tools/diff.sh {{ ref }}

# List open todos: \todo{...} notes in paper/ and TODO comments in code/
todo:
    @cd "{{ root }}" && texframe/tools/todo.sh

# Update texframe/ from the template repository (staged for review, not committed)
update:
    @cd "{{ root }}" && texframe/tools/update.sh

# List the optional extras (dedication, acknowledgments, ...), marking those present
extras:
    @cd "{{ root }}" && texframe/tools/extras.sh

# Close numbering gaps (01, 02, 03, ...) in sections, appendices and annexes
renumber:
    @cd "{{ root }}" && texframe/tools/numbered.sh all renumber

# Run code/gen/ generators in order, then convert their values for LaTeX
gen:
    @cd "{{ root }}" && texframe/tools/gen.sh

# List styles (* marks the active one), or switch to one: just style abnt-thesis
style *name:
    @cd "{{ root }}" && texframe/tools/style.sh {{ name }}

# Build texframe's demo into build/demo/STYLE/ (default: the active style; all: every style)
demo style="":
    @cd "{{ root }}" && texframe/tools/demo.sh {{ style }}

# Build the demo and open its PDF (all: every style that built)
demo-open style="":
    #!/usr/bin/env bash
    set -uo pipefail
    cd "{{ root }}"
    # Progress goes to the terminal; the PDFs of styles that built are kept
    pdfs=$(texframe/tools/demo.sh {{ style }} | tee /dev/stderr | sed -n 's/^ok .* -> //p')
    status=$?
    while read -r pdf; do
        [[ -n $pdf ]] && {{ opener }} "$pdf" >/dev/null 2>&1
    done <<< "$pdfs"
    exit $status
