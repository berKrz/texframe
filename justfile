# Your recipes go here, texframe's (build, count, demo, ...) come from
# texframe/recipes.just, which `just update` manages; `just --list` shows all
import 'texframe/recipes.just'

# `just` alone lists every recipe (the default must be in this file)
default:
    @just --list

# Add your own recipes below, e.g.
# figures:
#     inkscape paper/figures/diagram.svg -o paper/figures/diagram.pdf
