#!/usr/bin/env python3
"""
Reports the problems in a LaTeX log, grouped, with file and line

    texframe/tools/report.py LOG [PAPER]        full report (nothing when clean)
    texframe/tools/report.py --count LOG        just the number of problems

PAPER is the folder the build ran in (default: paper), used to show paths
like paper/sections/01-intro.tex

Always exits 0: the report informs, it doesn't fail the build

.latexmkrc keeps log lines unwrapped, which is what makes them parseable
"""
import re
import sys
from pathlib import Path

# Lines at most this much too wide are invisible, so not reported
OVERFULL_MIN_PT = 1.0

FILE_START = re.compile(r"\(([^\s()]+\.[A-Za-z]+)")
ON_LINE = re.compile(r"on input line (\d+)")

# (category, regex on a log line); the first group is what to show
WARNINGS = [
    ("undefined references", re.compile(r"LaTeX Warning: Reference `(.+?)' on page")),
    ("undefined references", re.compile(r"LaTeX Warning: (cref reference format for label type `.+?') undefined")),
    ("undefined citations", re.compile(r"Warning: Citation `(.+?)' on page")),
    ("missing content", re.compile(r"Package texframe Warning: ((?:Value|Table|Figure|Code|Abbreviation) `.+?') undefined")),
    # Reported at the end of the document, so without a line; cleveref's
    # hidden twin of each label (NAME@cref) is skipped
    ("duplicate labels", re.compile(r"LaTeX Warning: Label `((?:(?!@cref').)+?)' multiply defined")),
]
ORDER = [
    "undefined references", "undefined citations", "missing content",
    "duplicate labels", "lines too wide", "badly stretched lines",
    "other warnings",
]
# Summaries of the above, or messages that only say a rerun was needed
IGNORED = re.compile(
    r"There were (undefined|multiply-defined)|Label\(s\) may have changed"
    r"|Package texframe Warning: Region|Rerun to get|undefined references"
    r"|@cref' multiply defined"
    # No citations yet: not a problem, just an empty reference list
    r"|Empty `thebibliography' environment"
)
OTHER = re.compile(r"(?:LaTeX|Package|Class) [A-Za-z0-9-]* ?Warning: .*|LaTeX Warning: .*")
OVERFULL = re.compile(r"Overfull \\hbox \(([\d.]+)pt too wide\) .*?lines? (\d+(?:--\d+)?)")
UNDERFULL = re.compile(r"Underfull \\hbox \(badness 10000\) .*?lines? (\d+(?:--\d+)?)")
TODO = re.compile(r"Package texframe Info: TODO on input line (\d+)")


def parse(log_text, paper):
    problems = {}  # category -> list of (what, where)
    todos = []
    stack = []
    skipping_box = False

    def where(line=None):
        if line and "-" in line:
            first, last = line.split("-")
            line = first if first == last else line
        # Innermost file of this project (not a package)
        for f in reversed(stack):
            if f and f.startswith("./"):
                path = f"{paper}/{f[2:]}"
                return f"{path}:{line}" if line else path
        return "?"

    for raw in log_text.splitlines():
        # The box contents printed after an over/underfull warning hold
        # arbitrary text (and parentheses); they end with an empty line
        if skipping_box:
            if raw.strip() == "":
                skipping_box = False
            continue

        m = OVERFULL.search(raw)
        if m:
            if float(m.group(1)) > OVERFULL_MIN_PT:
                problems.setdefault("lines too wide", []).append(
                    (f"{float(m.group(1)):.1f}pt", where(m.group(2).replace("--", "-"))))
            skipping_box = True
            continue
        m = UNDERFULL.search(raw)
        if m:
            problems.setdefault("badly stretched lines", []).append(
                ("", where(m.group(1).replace("--", "-"))))
            skipping_box = True
            continue
        if raw.startswith(("Overfull", "Underfull")):
            skipping_box = True
            continue

        m = TODO.search(raw)
        if m:
            todos.append(where(m.group(1)))
        elif not IGNORED.search(raw):
            for category, regex in WARNINGS:
                m = regex.search(raw)
                if m:
                    line = ON_LINE.search(raw)
                    at = where(line.group(1)) if line else ""
                    problems.setdefault(category, []).append((m.group(1), at))
                    break
            else:
                m = OTHER.search(raw)
                if m:
                    problems.setdefault("other warnings", []).append((m.group(0), ""))

        # Track which file is being read: "(file" opens, ")" closes
        i = 0
        while i < len(raw):
            c = raw[i]
            if c == "(":
                m = FILE_START.match(raw, i)
                stack.append(m.group(1) if m else None)
                i = m.end() if m else i + 1
                continue
            if c == ")" and stack:
                stack.pop()
            i += 1

    # The same warning can repeat (one per pass that wasn't overwritten)
    for category in problems:
        problems[category] = list(dict.fromkeys(problems[category]))
    return problems, list(dict.fromkeys(todos))


def main():
    args = sys.argv[1:]
    count_only = bool(args) and args[0] == "--count"
    if count_only:
        args = args[1:]
    if not args:
        sys.exit(__doc__)
    log = Path(args[0])
    paper = args[1] if len(args) > 1 else "paper"
    if not log.exists():
        return
    problems, todos = parse(log.read_text(errors="replace"), paper)

    if count_only:
        print(sum(len(v) for v in problems.values()))
        return
    for category in ORDER:
        items = problems.get(category)
        if not items:
            continue
        print(f"{category}: {len(items)}")
        for what, at in items:
            print(f"  {what}  {at}".rstrip() if what else f"  {at}")
    if todos:
        print(f"todos: {len(todos)} open (just todo lists them)")


if __name__ == "__main__":
    main()
