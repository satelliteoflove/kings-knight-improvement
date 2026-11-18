#!/usr/bin/env python3
"""Build the patched ROM: build/kings-knight-improved.nes (and an IPS patch beside it)."""
import glob
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROM = glob.glob(os.path.join(ROOT, "*.nes"))[0]
OUT = os.path.join(ROOT, "build", "kings-knight-improved.nes")
IPS = os.path.join(ROOT, "build", "kings-knight-improved.ips")


def ips(old, new):
    out = bytearray(b"PATCH")
    i = 0
    while i < len(new):
        if old[i] == new[i]:
            i += 1
            continue
        j = i
        while j < len(new) and j - i < 0xFFFF and (old[j] != new[j] or new[j:j + 4] != old[j:j + 4]):
            j += 1
        if i == 0x454F46:
            sys.exit("offset clashes with the IPS end marker")
        out += i.to_bytes(3, "big") + (j - i).to_bytes(2, "big") + new[i:j]
        i = j
    return bytes(out + b"EOF")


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
    open(IPS, "wb").write(ips(old, new))
    changed = sum(a != b for a, b in zip(old, new))
    print(f"{changed} bytes differ from the original; {OUT}")


main()
