#!/usr/bin/env python3
"""Write the RHDN texts out ready to paste, in the site's BBCode.

    tools/bbcode.py

Reads docs/release/rhdn.md and writes one file for each text into build/release/:

    game-entry.bbcode.txt   the description for the game's own entry
    hack-page.bbcode.txt    the hack page's description
    news.bbcode.txt         the news post
    forum-post.bbcode.txt   the Personal Projects forum post

The drafts in rhdn.md are Markdown wrapped at 100 columns. The site wants one line to a paragraph,
and a list as [list][li]...[/li][/list] on a line of its own. The forum post's first line, its
title in bold, is the thread's subject and is left out of the body.
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "docs", "release", "rhdn.md")
OUT = os.path.join(ROOT, "build", "release")
TEXTS = {
    "Game description": "game-entry.bbcode.txt",
    "Hack page description": "hack-page.bbcode.txt",
    "News post": "news.bbcode.txt",
    "Personal Projects forum post": "forum-post.bbcode.txt",
}


def section(md, heading):
    m = re.search(rf"^## {re.escape(heading)}\n(.*?)(?=^## |\Z)", md, re.M | re.S)
    if not m:
        sys.exit(f"no section called {heading!r} in {SRC}")
    return m.group(1).strip()


def convert(text, heading):
    out = []
    for block in re.split(r"\n\s*\n", text):
        lines = block.split("\n")
        if re.fullmatch(r"\*\*.+\*\*", block):          # the forum post's subject line
            print(f"{heading}: subject is {block.strip('*')!r}")
            continue
        if lines[0].startswith("- "):
            items = []
            for line in lines:
                if line.startswith("- "):
                    items.append(line[2:].strip())
                elif line.startswith("  ") and items:
                    items[-1] += " " + line.strip()
                else:
                    sys.exit(f"{heading}: can't read this list line: {line!r}")
            out.append("[list]" + "".join(f"[li]{i}[/li]" for i in items) + "[/list]")
        else:
            out.append(" ".join(line.strip() for line in lines))
    body = "\n\n".join(out) + "\n"
    # Markdown the forum wouldn't understand must not get through unnoticed.
    for mark in ("**", "`", "](", "\n#", "\n|"):
        if mark in body:
            sys.exit(f"{heading}: Markdown left in the text ({mark.strip()!r}); bbcode.py needs to handle it")
    return body


def main():
    md = open(SRC, encoding="utf-8").read()
    os.makedirs(OUT, exist_ok=True)
    for heading, name in TEXTS.items():
        body = convert(section(md, heading), heading)
        path = os.path.join(OUT, name)
        open(path, "w", encoding="utf-8").write(body)
        print(f"{path}: {len(body.splitlines())} lines")


main()
