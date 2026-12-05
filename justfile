pdf := "build/main.pdf"

# List available recipes
default:
    @just --list

# Compile the paper
build:
    latexmk

# Recompile on every save
watch:
    latexmk -pvc -view=none

# Remove all build output
clean:
    rm -rf build

# Open the compiled PDF
open: build
    {{ if os() == "macos" { "open" } else { "setsid -f xdg-open" } }} {{ pdf }} >/dev/null 2>&1

# List sections, or append new ones: just sections intro method results
sections *names:
    tools/section.sh new {{ names }}

# Insert a section at a position, shifting later ones (e.g. "just section-add discussion 4")
section-add name position:
    tools/section.sh add {{ name }} {{ position }}

# Close numbering gaps (01, 02, 03, ...)
section-renumber:
    tools/section.sh renumber

# Run code/gen/ generators in order, then convert their values for LaTeX
gen:
    tools/gen.sh

# List styles (* marks the active one), or switch to one: just style abnt-thesis
style *name:
    tools/style.sh {{ name }}

# Build demo/ into build/demo/STYLE/ (default: the active style; all: every style)
demo style="":
    tools/demo.sh {{ style }}
