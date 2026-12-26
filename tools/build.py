#!/usr/bin/env python3
"""Build the patched ROM, build/kings-knight-improved.nes, and the BPS patch beside it."""
import glob
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mkbps  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROM = glob.glob(os.path.join(ROOT, "*.nes"))[0]
OUT = os.path.join(ROOT, "build", "kings-knight-improved.nes")
BPS = os.path.join(ROOT, "build", "kings-knight-improved.bps")
NEW_PRG = 0x8000                    # bytes of new PRG, as four 8 KB banks
NEW_CHR = 0x8000                    # and of new CHR, likewise


CROWN = """
................
.......oo.......
.oo...oooo...oo.
.oo...oooo...oo.
..o....oo....o..
..oo...oo...oo..
..ooo.oooo.ooo..
..oooooooooooo..
..oooooooooooo..
..oo#oo##oo#oo..
..oooooooooooo..
................
..oooooooooooo..
..oooooooooooo..
................
................
""".split()


def new_chr(chr_rom):
    """The new CHR banks. The first 2 KB is the title screen's font: the game's own, tiles $72-$99
    of the bank the title uses, at $12-$39 and in color 2 where the original is color 3. A tile is
    two 8-byte bit planes, and color 2 is the second plane alone."""
    out = bytearray(NEW_CHR)
    font = 3 * 0x2000
    for tile in range(0x72, 0x9A):
        src = chr_rom[font + tile * 16:font + tile * 16 + 16]
        if src[:8] != src[8:]:
            sys.exit(f"font tile {tile:02X} is not all in color 3")
        to = (tile - 0x60) * 16
        out[to + 8:to + 16] = src[8:]
    # The badge for games won: a crown, tiles $40-$43, in the tan with the title's red for its
    # jewels (color 3). Then each digit again at $44-$57, as a pair of tiles with the digit half
    # a tile to the right, so that one digit can sit in the middle under the crown.
    for n, (dx, dy) in enumerate([(0, 0), (8, 0), (0, 8), (8, 8)]):
        low, high = bytearray(8), bytearray(8)
        for y in range(8):
            for x in range(8):
                c = {".": 0, "o": 2, "#": 3}[CROWN[dy + y][dx + x]]
                low[y] |= (c & 1) << (7 - x)
                high[y] |= (c >> 1) << (7 - x)
        out[(0x40 + n) * 16:(0x41 + n) * 16] = low + high
    for d in range(10):
        plane = out[(0x12 + d) * 16 + 8:(0x12 + d) * 16 + 16]
        left = 0x44 + 2 * d
        out[left * 16 + 8:left * 16 + 16] = bytes(row >> 4 for row in plane)
        out[left * 16 + 24:left * 16 + 32] = bytes((row << 4) & 0xFF for row in plane)
    # The next 2 KB is for the instruction pages: the item pictures, tiles $00-$33 of the first
    # stage's bank, at $04-$37, and the font's digits and A to D where they always are.
    page = 0x800
    out[page + 0x04 * 16:page + 0x38 * 16] = chr_rom[0:0x34 * 16]
    out[page + 0x72 * 16:page + 0x80 * 16] = chr_rom[font + 0x72 * 16:font + 0x80 * 16]
    # The last stage's four arrows, tiles $A0-$AF of its bank, at $40-$4F. On the pages they take
    # the items' palette (green, gray, white), so their colors are moved about to look as they
    # do in the stage: the gray face from color 3 to 2, and the white edge and the light shadow
    # from colors 1 and 2 to 3.
    arrows = 2 * 0x2000 + 0xA0 * 16
    to_color = {0: 0, 1: 3, 2: 3, 3: 2}
    for n in range(16):
        src = chr_rom[arrows + n * 16:arrows + n * 16 + 16]
        low, high = bytearray(8), bytearray(8)
        for y in range(8):
            for x in range(8):
                c = to_color[((src[y] >> (7 - x)) & 1) | (((src[8 + y] >> (7 - x)) & 1) << 1)]
                low[y] |= (c & 1) << (7 - x)
                high[y] |= (c >> 1) << (7 - x)
        out[page + (0x40 + n) * 16:page + (0x41 + n) * 16] = low + high
    return bytes(out)


def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    work = OUT + ".tmp"                 # a failed build must not leave an unpatched ROM behind
    old = open(ROM, "rb").read()
    # Four empty 8 KB PRG banks go in ahead of the original program, and four new CHR banks after
    # the original graphics. src/patch.asm explains why.
    with open(work, "wb") as f:
        f.write(old[:16] + b"\xff" * NEW_PRG + old[16:] + new_chr(old[16 + 0x8000:]))
    p = subprocess.run(["asar", "--no-title-check", "--fix-checksum=off", os.path.join(ROOT, "src", "patch.asm"), work],
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
    print(p.stdout, end="")
    if p.returncode:
        os.remove(work)
        if os.path.exists(OUT):
            os.remove(OUT)
        sys.exit("assembly failed")
    os.replace(work, OUT)
    new = open(OUT, "rb").read()
    if len(new) != len(old) + NEW_PRG + NEW_CHR:
        sys.exit(f"unexpected size: {len(new)}")
    if new[16 + NEW_PRG + 0x8000:16 + NEW_PRG + 0x10000] != old[16 + 0x8000:]:
        sys.exit("the original graphics have changed")
    patch = mkbps.create(old, new)
    if mkbps.apply(old, patch) != new:              # apply() also checks all three checksums
        sys.exit("the BPS patch does not reproduce the build")
    open(BPS, "wb").write(patch)
    moved = new[16 + NEW_PRG:16 + NEW_PRG + 0x8000]
    changed = sum(a != b for a, b in zip(old[16:16 + 0x8000], moved))
    print(f"{changed} bytes of the original program differ; {OUT}: {len(new)} bytes")
    print(f"{BPS}: {len(patch)} bytes")


main()
