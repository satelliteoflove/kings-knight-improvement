#!/usr/bin/env python3
"""Count the items in each stage and cave, from the ROM.

Items reach the map two ways: from the placement tables ($CB93/$CBA7/$CBBB, read at $B773), and
built into the map's own tiles (rows decoded at $B69B, tile numbers from the table at $CB77). The
two often name the same square, so items are counted by position.

Toby's element D is in neither. The "?" in his stage carries him to row $87 and $8225 then lays
out a column of tiles from the table at $8268: five life-ups and element D.
"""
import collections
import importlib.util
import os

here = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("kkdis", os.path.join(here, "dis.py"))
dis = importlib.util.module_from_spec(spec)
spec.loader.exec_module(dis)
prg = dis.load()

NAMES = ["Ray Jack", "Kaliva", "Barusa", "Toby", "Final", "Ray Jack cave", "Kaliva cave",
         "Barusa cave", "Toby cave", "Toby cave (Select held)"]
ITEM = {1: "life+", 2: "life-", 3: "weapon", 4: "shield", 5: "speed", 6: "jump", 8: "?",
        9: "cave", 10: "A", 11: "B", 12: "C", 13: "D"}
TILESET = [0, 0, 1, 1, 2, 3, 3, 3, 3, 3]            # $B2A5
START = {0: "speed", 1: "jump", 2: "shield", 3: "speed"}   # $B2BB: each hero's free point
CAP = {"weapon": 3, "shield": 3, "speed": 7, "jump": 7}


def b(a):
    return prg[a - 0x8000]


def w(a):
    return b(a) | b(a + 1) << 8


def from_tables(n):
    rows, cols, values = w(0xCB93 + 2 * n), w(0xCBA7 + 2 * n), w(0xCBBB + 2 * n)
    found = {}
    for i in range(256):
        if b(rows + i) == 0xFF:
            break
        v = b(values + i)
        if v >= 0x80 and v - 0x7F in ITEM:
            found[(b(rows + i), b(cols + i) >> 4)] = ITEM[v - 0x7F]
    return found


def from_map(n):
    p = w(0xCBCF + 2 * n)
    tiles = w(0xCB77 + 2 * TILESET[n])
    row = [0] * 16
    found = {}
    r = 0
    while True:
        mask = b(p) << 8 | b(p + 1)
        p += 2
        for x in range(15, -1, -1):
            mask <<= 1
            v = 0
            if not mask & 0x10000:
                v = b(p)
                p += 1
            mask &= 0xFFFF
            row[x] ^= v
        if row[15] == 0xFF:
            return found
        for x, code in enumerate(row):
            if code < 0xC0 and b(tiles + code) >> 3 in ITEM:
                found[(r, 15 - x)] = ITEM[b(tiles + code) >> 3]
        r += 1


def items(n):
    return {**from_map(n), **from_tables(n)}


def main():
    totals = {n: collections.Counter(items(n).values()) for n in range(len(NAMES))}
    for n, name in enumerate(NAMES):
        print(f"{name:24} {dict(totals[n])}")
    print()
    for hero in range(4):
        t = totals[hero] + totals[hero + 5]
        t[START[hero]] += 1
        if hero == 3:
            t["D"] += 1                     # from the "?" (see above)
            t["life+"] += 5
        level = sum(min(t[k], c) for k, c in CAP.items())
        print(f"{NAMES[hero]:9} level {level:2}  " + "  ".join(f"{k} {t[k]}/{c}" for k, c in CAP.items())
              + "  elements " + "".join(e for e in "ABCD" if t[e]))
    print()
    print("Toby's stage, rows 112 to 140:")
    for (r, c), name in sorted(items(3).items()):
        if 112 <= r <= 140:
            print(f"  row {r} column {c}: {name}")


main()
