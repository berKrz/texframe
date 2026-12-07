"""
Python helpers for generators in code/gen/

Figures are drawn at their final printed size, with fonts matching the
paper, so LaTeX includes them without scaling:

    import texframe as tf

    fig, ax = tf.figure()                  # column width, golden ratio
    ax.plot(x, y)
    tf.save(fig, "accuracy")               # generated/figures/accuracy.pdf

and in the paper: \\genFigure{accuracy}

Sizes come from build/layout.json, written by every LaTeX build; run
`just build` once before generating figures. texframe/tools/gen.sh puts this
module on PYTHONPATH
"""
import json
import logging
import os
import sys
from pathlib import Path

import matplotlib

matplotlib.use("pdf")
import matplotlib.pyplot as plt  # noqa: E402

# fontTools complains about the bundled cmr10's zero timestamps while embedding it
logging.getLogger("fontTools").setLevel(logging.ERROR)

ROOT = Path(__file__).resolve().parents[2]  # the repo root
# texframe/tools/gen.sh sets these to the folders of the project it runs
BUILD = Path(os.environ.get("TEXFRAME_BUILD", ROOT / "build"))
LAYOUT = BUILD / "layout.json"
GENERATED = Path(os.environ.get("TEXFRAME_GENERATED", ROOT / "paper" / "generated"))

PT_PER_INCH = 72.27  # TeX points
GOLDEN = (5**0.5 - 1) / 2

# Used when the paper hasn't been built yet: article class, 10pt
DEFAULT_LAYOUT = {
    "textwidth_pt": 345.0,
    "columnwidth_pt": 345.0,
    "fontsize_pt": 10.0,
    "font": "computer-modern",
}

# Fonts bundled with matplotlib that resemble each family a frame can declare
FONTS = {
    "computer-modern": {
        "font.family": "serif",
        "font.serif": ["cmr10"],
        "mathtext.fontset": "cm",
        "axes.formatter.use_mathtext": True,
        # cmr10 lacks many Unicode glyphs (e.g. the minus sign): write math
        # like $-x$ in labels instead of typing the characters
        "axes.unicode_minus": False,
    },
    "times": {
        "font.family": "serif",
        "font.serif": ["STIXGeneral"],
        "mathtext.fontset": "stix",
    },
    "sans": {
        "font.family": "sans-serif",
        "font.sans-serif": ["DejaVu Sans"],
        "mathtext.fontset": "dejavusans",
    },
}

_layout = None


def layout():
    """The paper's layout: widths in points, font size and font family"""
    global _layout
    if _layout is None:
        if LAYOUT.exists():
            _layout = {**DEFAULT_LAYOUT, **json.loads(LAYOUT.read_text())}
        else:
            print(f"texframe: {LAYOUT} not found, using default sizes "
                  "(run `just build` first for exact ones)", file=sys.stderr)
            _layout = dict(DEFAULT_LAYOUT)
        _apply_style(_layout)
    return _layout


def _apply_style(lay):
    size = lay["fontsize_pt"]
    plt.rcParams.update(FONTS.get(lay["font"], FONTS["computer-modern"]))
    plt.rcParams.update({
        "font.size": size,
        "axes.labelsize": size,
        "axes.titlesize": size,
        "legend.fontsize": 0.9 * size,
        "xtick.labelsize": 0.9 * size,
        "ytick.labelsize": 0.9 * size,
        "axes.linewidth": 0.6,
        "lines.linewidth": 1.2,
        "pdf.fonttype": 42,  # embed TrueType, keeps text selectable
    })


def width(which="column"):
    """Width in inches: "column", "text", or a fraction of the text width"""
    lay = layout()
    if which == "column":
        pt = lay["columnwidth_pt"]
    elif which == "text":
        pt = lay["textwidth_pt"]
    elif isinstance(which, (int, float)) and 0 < which <= 1:
        pt = which * lay["textwidth_pt"]
    else:
        raise ValueError(f'width must be "column", "text" or a fraction, got {which!r}')
    return pt / PT_PER_INCH


def figure(width="column", ratio=GOLDEN, height=None, **kwargs):
    """
    Create a figure at its final printed size

    width:  "column", "text", or a fraction of the text width (e.g. 0.5)
    ratio:  height / width; ignored when height (inches) is given
    Other keyword arguments go to plt.subplots (nrows, ncols, sharex...)
    """
    w = globals()["width"](width)
    h = height if height is not None else w * ratio
    return plt.subplots(figsize=(w, h), layout="constrained", **kwargs)


def save(fig, name):
    """Save as generated/figures/NAME.pdf, keeping the exact figure size"""
    out = GENERATED / "figures" / f"{name}.pdf"
    out.parent.mkdir(parents=True, exist_ok=True)
    # No creation date, so regenerating an unchanged figure gives an
    # identical file and git sees no change
    fig.savefig(out, metadata={"CreationDate": None})
    plt.close(fig)
    return out
