#!/usr/bin/env python3
"""
Prints a paper's main.tex as one file, every input expanded

    texframe/tools/flatten.py PAPER      (PAPER: the folder holding main.tex)

Expands \\input{...} like latexpand, plus texframe's own inputs, which
latexpand doesn't know: \\inputAppendices, \\inputAnnexes and \\inputExtra{...}

It also resolves the frames' conditions on those files (\\ifHasExtra,
\\ifHasAppendices, \\ifHasAnnexes, \\ifHasApproval), keeping only the branch
that applies, so what they hold is plain text to latexdiff

Inputs that don't exist are left as they are (generated content is read by 
texframe.sty itself)

Lines that are only a comment are dropped, so a commented-out
\\input stays out
"""
import re
import sys
from pathlib import Path

INPUT = re.compile(
    r"\\input\s*\{([^}]+)\}"
    r"|\\inputExtra\s*\{([^}]+)\}"
    r"|\\input(Appendices|Annexes)(?![A-Za-z])"
)

CONDITION = re.compile(r"\\ifHas(Extra|Appendices|Annexes|Approval)(?![A-Za-z])")

def groups(text, pos, n):
    """The next n {...} groups from pos (whitespace between them allowed),
    and where they end; None if they aren't there."""
    found = []
    for _ in range(n):
        while pos < len(text) and text[pos].isspace():
            pos += 1
        if pos >= len(text) or text[pos] != "{":
            return None
        depth, start = 0, pos
        while pos < len(text):
            if text[pos] == "\\":
                pos += 2
                continue
            depth += {"{": 1, "}": -1}.get(text[pos], 0)
            pos += 1
            if depth == 0:
                break
        found.append(text[start + 1:pos - 1])
    return found, pos

def conditions(paper, text):
    """Replaces each frame condition on texframe's files by its branch."""
    out, pos = [], 0
    for m in CONDITION.finditer(text):
        if m.start() < pos:
            continue
        kind = m.group(1)
        n = {"Extra": 3, "Approval": 3}.get(kind, 2)
        parsed = groups(text, m.end(), n)
        if not parsed:
            continue
        args, end = parsed
        extras = paper / "extras"
        if kind == "Extra":
            branch = args[1] if (extras / args[0]).exists() else args[2]
        elif kind == "Approval":
            # texframe.sty reads approval.tex before the typeset branch
            if (extras / "approval.pdf").exists():
                branch = args[0]
            elif (extras / "approval.tex").exists():
                branch = "\\inputExtra{approval}" + args[1]
            else:
                branch = args[2]
        else:
            has = (extras / kind.lower() / "_order.tex").exists()
            branch = args[0] if has else args[1]
        out += [text[pos:m.start()], conditions(paper, branch)]
        pos = end
    return "".join(out) + text[pos:]

def resolve(paper, name):
    path = paper / name
    return path if path.suffix == ".tex" else path.with_name(path.name + ".tex")

def flatten(paper, path, depth=0):
    if depth > 30:
        sys.exit(f"error: inputs nested too deep at {path}")
    text = "".join(l for l in path.read_text().splitlines(keepends=True)
                   if not l.lstrip().startswith("%"))
    text = conditions(paper, text)

    def expand(m):
        if m.group(1):
            target = resolve(paper, m.group(1))
        elif m.group(2):
            target = resolve(paper, "extras/" + m.group(2))
        else:
            target = paper / "extras" / m.group(3).lower() / "_order.tex"
        if not target.exists():
            return m.group(0)
        return flatten(paper, target, depth + 1).rstrip("\n") + "\n"

    return INPUT.sub(expand, text)

def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    paper = Path(sys.argv[1])
    sys.stdout.write(flatten(paper, paper / "main.tex"))

if __name__ == "__main__":
    main()
