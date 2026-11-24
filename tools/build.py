#!/usr/bin/env python3
"""Build the patched ROM, build/kings-knight-improved.nes, and the BPS patch beside it."""
import glob
import os
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mkbps  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROM = glob.glob(os.path.join(ROOT, "*.nes"))[0]
OUT = os.path.join(ROOT, "build", "kings-knight-improved.nes")
BPS = os.path.join(ROOT, "build", "kings-knight-improved.bps")


def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    work = OUT + ".tmp"                 # a failed build must not leave an unpatched ROM behind
    shutil.copyfile(ROM, work)
    p = subprocess.run(["asar", "--no-title-check", "--fix-checksum=off", os.path.join(ROOT, "src", "patch.asm"), work],
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
    print(p.stdout, end="")
    if p.returncode:
        os.remove(work)
        if os.path.exists(OUT):
            os.remove(OUT)
        sys.exit("assembly failed")
    os.replace(work, OUT)
    old, new = open(ROM, "rb").read(), open(OUT, "rb").read()
    if len(old) != len(new):
        sys.exit(f"size changed: {len(old)} -> {len(new)}")
    patch = mkbps.create(old, new)
    if mkbps.apply(old, patch) != new:              # apply() also checks all three checksums
        sys.exit("the BPS patch does not reproduce the build")
    open(BPS, "wb").write(patch)
    changed = sum(a != b for a, b in zip(old, new))
    print(f"{changed} bytes differ from the original; {OUT}")
    print(f"{BPS}: {len(patch)} bytes")


main()
