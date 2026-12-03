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
