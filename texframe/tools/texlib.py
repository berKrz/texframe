"""Helpers shared by texframe/tools/texvals.py and texframe/tools/textables.py"""
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]  # the repo root
# texframe/tools/gen.sh sets this to the generated/ folder of the project it runs
GENERATED = Path(os.environ.get("TEXFRAME_GENERATED", ROOT / "paper" / "generated"))

_ESCAPES = {
    "\\": r"\textbackslash{}",
    "{": r"\{",
    "}": r"\}",
    "$": r"\$",
    "&": r"\&",
    "#": r"\#",
    "^": r"\textasciicircum{}",
    "_": r"\_",
    "%": r"\%",
    "~": r"\textasciitilde{}",
}


def escape(text):
    """Escape LaTeX special characters in plain text"""
    return "".join(_ESCAPES.get(c, c) for c in text)


def fail(tool, msg):
    print(f"{tool}: error: {msg}", file=sys.stderr)
    sys.exit(1)


def write_if_changed(path, text):
    """Write only when contents differ, so latexmk doesn't rebuild for nothing"""
    if path.exists() and path.read_text(encoding="utf-8") == text:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")
