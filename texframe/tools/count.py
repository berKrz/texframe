#!/usr/bin/env python3
"""
Counts words, PDF lines and elements of a built paper

    texframe/tools/count.py [PAPER [BUILD]]   (default: paper build)

Words come from texcount, with rules for texframe's commands: per section
(text, headings and captions apart), each abstract, appendices and annexes

Lines are non-empty lines of the PDF text, without page numbers and
running headers; the lines of a section run from its heading to the next

Needs a build: `just count` builds first
"""
import re
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path

# How texcount should treat texframe's commands (and \code, \todo, ...)
TEXCOUNT_RULES = r"""
%TC:macro \hOne [header]
%TC:macro \hTwo [header]
%TC:macro \hThree [header]
%TC:macro \genValue [ignore]
%TC:macroword \genValue 1
%TC:macro \genPercent [ignore]
%TC:macroword \genPercent 1
%TC:macro \genTable [ignore]
%TC:macro \genFigure [ignore]
%TC:macro \inputCode [ignore]
%TC:macro \code [ignore]
%TC:macroword \code 1
%TC:macro \cref [ignore]
%TC:macroword \cref 2
%TC:macro \Cref [ignore]
%TC:macroword \Cref 2
%TC:macro \todo [ignore]
%TC:envir listing [] float
"""

def texcount(paper, body):
    """(text, headings, captions) words of body, read from paper/."""
    with tempfile.NamedTemporaryFile("w", suffix=".tex", dir=paper, delete=False) as f:
        f.write(TEXCOUNT_RULES + body)
    try:
        out = subprocess.run(
            ["texcount", "-inc", "-brief", "-nocol", "-utf8", "-total", Path(f.name).name],
            cwd=paper, capture_output=True, text=True).stdout
    finally:
        Path(f.name).unlink()
    m = re.search(r"(\d+)\+(\d+)\+(\d+)", out)
    return tuple(int(x) for x in m.groups()) if m else (0, 0, 0)

def braced(text, start):
    """Content of the {...} group starting at text[start] == '{', and its end."""
    depth = 0
    for i in range(start, len(text)):
        if text[i] == "{" and text[i - 1] != "\\":
            depth += 1
        elif text[i] == "}" and text[i - 1] != "\\":
            depth -= 1
            if depth == 0:
                return text[start + 1:i], i + 1
    return text[start + 1:], len(text)

def abstracts(paper):
    """[(language, text)] from \\paperAbstract{lang}{text} in metadata.tex."""
    meta = (paper / "metadata.tex").read_text()
    meta = re.sub(r"(?<!\\)%.*", "", meta)
    found = []
    for m in re.finditer(r"\\paperAbstract\s*", meta):
        lang, end = braced(meta, meta.index("{", m.end()))
        text, _ = braced(meta, meta.index("{", end))
        found.append((lang.strip(), text))
    return found

def order(paper, folder):
    """Files listed in folder/_order.tex, in order."""
    f = paper / folder / "_order.tex"
    return re.findall(r"\\input\{([^}]+)\}", f.read_text()) if f.exists() else []

def plain(title):
    """A toc title as text: no commands, braces or extra spaces, lowercase."""
    title = re.sub(r"\\[A-Za-z@]+\s*(\[[^]]*\])?", " ", title)
    title = re.sub(r"[{}]", "", title)
    return " ".join(title.split()).lower()

def headings(aux):
    """[(level, number, title, link target)] of every heading, from the .aux
    file (the title is the short one, when a heading has [short])."""
    found = []
    for line in aux.read_text(errors="replace").splitlines():
        if "\\contentsline" not in line or "@writefile{toc}" not in line:
            continue
        i = line.index("\\contentsline")
        level, end = braced(line, line.index("{", i))
        title, end = braced(line, line.index("{", end))
        _, end = braced(line, line.index("{", end))  # page as printed
        target, _ = braced(line, line.index("{", end))
        num = re.search(r"numberline\s*\{([^}]*)\}", title)
        title = re.sub(r"\\(chapter)?numberline\s*\{[^}]*\}", "", title)
        found.append((level.strip(), num.group(1) if num else "", plain(title), target))
    return found

def target_pages(pdf):
    """Physical page (from 0) of every named link target in the PDF."""
    out = subprocess.run(["pdfinfo", "-dests", str(pdf)],
                         capture_output=True, text=True).stdout
    return {m.group(2): int(m.group(1)) - 1
            for m in re.finditer(r"^\s*(\d+) \[.*\] \"(.+)\"$", out, re.M)}

def pdf_lines(pdf):
    """Non-empty text lines of the PDF, without page numbers and running
    headers, as (page, normalized text)."""
    # -raw keeps typesetting order: a table row stays one line, and two
    # columns stay apart (LaTeX typesets them one after the other)
    text = subprocess.run(["pdftotext", "-raw", str(pdf), "-"],
                          capture_output=True, text=True).stdout
    pages = [[" ".join(l.split()) for l in p.splitlines() if l.strip()]
             for p in text.split("\f")]
    pages = [p for p in pages if p] or [[]]
    # A line on at least half the pages (3 or more) is a running header
    seen = Counter(l for p in pages for l in set(p))
    repeated = {l for l, n in seen.items() if n >= max(3, len(pages) // 2)}
    page_number = re.compile(r"^([0-9]+|[ivxlcdm]+)$", re.I)
    return [(i, l) for i, p in enumerate(pages) for l in p
            if l not in repeated and not page_number.match(l)]

# Unnumbered headings that may follow the last section in articles, where
# they aren't in the table of contents: the last section stops there
STOP_TITLES = {"references", "bibliography", "referências",
               "referências bibliográficas", "bibliografia",
               "acknowledgments", "acknowledgements", "agradecimentos"}

def section_lines(lines, starts):
    """Lines from each heading to the next, the last ending at the heading
    after it. starts: [(page, title)], one more than the sections. A heading
    is the first line on its page (found from its link target, so never its
    copy in a table of contents) starting with its title, maybe numbered;
    the title is the short one, so starting with it is enough."""
    norm = [(p, l.lower()) for p, l in lines]
    found = []
    for page, title in starts:
        pos = next((i for i, (p, l) in enumerate(norm) if p == page and
                    re.match(r"([0-9a-z]+(\.[0-9]+)*\.?\s+)?" + re.escape(title), l)), None)
        if pos is None and page is not None:
            # Not found by title: the start of its page
            pos = next((i for i, (p, _) in enumerate(norm) if p >= page), len(norm))
        found.append(len(norm) if pos is None else pos)
    if len(found) > 1:
        refs = next((i for i in range(found[-2] + 1, found[-1])
                     if norm[i][1] in STOP_TITLES), None)
        if refs is not None:
            found[-1] = refs
    return [found[k + 1] - found[k] for k in range(len(found) - 1)]

def main():
    paper = Path(sys.argv[1] if len(sys.argv) > 1 else "paper")
    build = Path(sys.argv[2] if len(sys.argv) > 2 else "build")
    pdf, aux, log = build / "main.pdf", build / "main.aux", build / "main.log"
    if not pdf.exists():
        sys.exit(f"error: {pdf} not found; build first (just count does)")

    # Words
    sections = order(paper, "sections")
    names = [Path(s).name for s in sections]
    rows = [texcount(paper, f"\\input{{{s}}}\n") for s in sections]
    labels = names + [f"abstract ({lang})" for lang, _ in abstracts(paper)]
    width = max(len(l) for l in labels + ["lines (in the PDF)"]) + 2
    print(f"\n{'words':<{width}}  {'text':>6}  {'headings':>8}  {'captions':>8}")
    for name, (t, h, c) in zip(names, rows):
        print(f"  {name:<{width - 2}}  {t:>6}  {h:>8}  {c:>8}")
    total = [sum(col) for col in zip(*rows)] if rows else [0, 0, 0]
    print(f"  {'total':<{width - 2}}  {total[0]:>6}  {total[1]:>8}  {total[2]:>8}")
    for lang, text in abstracts(paper):
        print(f"  {'abstract (' + lang + ')':<{width - 2}}  {texcount(paper, text)[0]:>6}")
    for folder in ("extras/appendices", "extras/annexes"):
        if order(paper, folder):
            t, h, c = texcount(paper, f"\\input{{{folder}/_order}}\n")
            label = folder.split("/")[1]
            print(f"  {label:<{width - 2}}  {t:>6}  {h:>8}  {c:>8}")

    # PDF lines per section: the top-level headings of the main text are
    # the first numbered ones of the highest level, one per section file
    lines = pdf_lines(pdf)
    print(f"\n{'lines (in the PDF)':<{width}}")
    found = headings(aux) if aux.exists() else []
    # The level of the first numbered heading: \\hOne's level in the text
    # (appendices may sit higher, as in abnt-article)
    top = next((h[0] for h in found if h[1]), "section")
    tops = [h for h in found if h[0] == top]
    numbered = [i for i, h in enumerate(tops) if h[1]][:len(sections)]
    counts = None
    if len(numbered) == len(sections) and sections:
        pages = target_pages(pdf)
        starts = [(pages.get(tops[i][3]), tops[i][2]) for i in numbered]
        nxt = numbered[-1] + 1
        starts.append((pages.get(tops[nxt][3]), tops[nxt][2]) if nxt < len(tops) else (None, ""))
        counts = section_lines(lines, starts)
    if counts:
        for name, n in zip(names, counts):
            print(f"  {name:<{width - 2}}  {n:>6}")
        print(f"  {'sections':<{width - 2}}  {sum(counts):>6}")
    elif sections:
        print("  (per section: headings not found in the PDF text)")
    print(f"  {'whole PDF':<{width - 2}}  {len(lines):>6}")

    # Elements
    aux_text = aux.read_text(errors="replace") if aux.exists() else ""
    log_text = log.read_text(errors="replace") if log.exists() else ""
    info = subprocess.run(["pdfinfo", str(pdf)], capture_output=True, text=True).stdout
    pages = re.search(r"Pages:\s+(\d+)", info)
    figures = len(re.findall(r"\\@writefile\{lof\}\{\\contentsline \{figure\}", aux_text))
    tables = len(re.findall(r"\\@writefile\{lot\}\{\\contentsline \{table\}", aux_text))
    listings = len(re.findall(r"\\@writefile\{lol\}\{\\contentsline \{listing\}", aux_text))
    code = sum(int(n) for n in re.findall(r"texframe: code lines (\d+)", log_text))
    # Keys with "=" are package settings abnTeX2's citations write there
    cited = len({k.strip() for keys in re.findall(r"\\citation\{([^}]+)\}", aux_text)
                 for k in keys.split(",") if "=" not in k} - {"*"})
    todos = len(set(re.findall(r"Package texframe Info: TODO on input line (\d+)", log_text)))
    print(f"\npages {pages.group(1) if pages else '?'} · figures {figures} · tables {tables}"
          f" · listings {listings} ({code} lines of code) · references {cited}"
          f" · todos {todos}")

if __name__ == "__main__":
    main()
