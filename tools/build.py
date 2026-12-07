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


def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    work = OUT + ".tmp"                 # a failed build must not leave an unpatched ROM behind
    old = open(ROM, "rb").read()
    # Four empty 8 KB PRG banks go in ahead of the original program. src/patch.asm explains why.
    with open(work, "wb") as f:
        f.write(old[:16] + b"\xff" * NEW_PRG + old[16:])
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
    if len(new) != len(old) + NEW_PRG:
        sys.exit(f"unexpected size: {len(new)}")
    if new[16 + NEW_PRG + 0x8000:] != old[16 + 0x8000:]:
        sys.exit("the graphics have changed")
    patch = mkbps.create(old, new)
    if mkbps.apply(old, patch) != new:              # apply() also checks all three checksums
        sys.exit("the BPS patch does not reproduce the build")
    open(BPS, "wb").write(patch)
    moved = new[16 + NEW_PRG:16 + NEW_PRG + 0x8000]
    changed = sum(a != b for a, b in zip(old[16:16 + 0x8000], moved))
    print(f"{changed} bytes of the original program differ; {OUT}: {len(new)} bytes")
    print(f"{BPS}: {len(patch)} bytes")


main()
