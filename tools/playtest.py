#!/usr/bin/env python3
"""Play the patched game in RetroArch, with infinite health for every hero.

    tools/playtest.py            build, then play with infinite health
    tools/playtest.py --normal   build, then play the patched game as released
    tools/playtest.py --no-run   build the infinite-health copy and stop

Infinite health is baked into a copy of the patched ROM (build/kings-knight-playtest.nes), so it
works with any core and nothing in RetroArch's settings has to change. Life only ever goes down in
two places, and both are turned from a write into a read:

    $9CCE  DEC $9A -> LDA $9A    a Life Down
    $A16E  STA $9A -> LDA $9A    an enemy hit

Getting crushed at the bottom of the screen still kills, since it never looks at life.

It uses RetroArch's Mesen core, the emulator the patch was tested in. If that isn't installed,
install it from RetroArch: Main Menu > Online Updater > Core Downloader >
"Nintendo - NES / Famicom (Mesen)".
"""
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATCHED = os.path.join(ROOT, "build", "kings-knight-improved.nes")
PLAYTEST = os.path.join(ROOT, "build", "kings-knight-playtest.nes")
CORE = os.path.expanduser("~/.config/retroarch/cores/mesen_libretro.so")

# CPU address: (original byte, new byte). The original 32 KB of program is the last 32 KB of the
# patched ROM's program, which follows a 16-byte header.
INFINITE_HEALTH = {0x9CCE: (0xC6, 0xA5), 0xA16E: (0x85, 0xA5)}


def main():
    normal = "--normal" in sys.argv[1:]
    if "--no-run" not in sys.argv[1:] and not os.path.exists(CORE):
        sys.exit(f"The Mesen core isn't installed ({CORE}).\nIn RetroArch: Main Menu > Online "
                 "Updater > Core Downloader > \"Nintendo - NES / Famicom (Mesen)\".")
    retroarch = shutil.which("retroarch")
    if not retroarch and "--no-run" not in sys.argv[1:]:
        sys.exit("retroarch isn't on the PATH")

    subprocess.run([sys.executable, "-I", os.path.join(ROOT, "tools", "build.py")], check=True)
    rom = PATCHED
    if not normal:
        data = bytearray(open(PATCHED, "rb").read())
        for addr, (old, new) in INFINITE_HEALTH.items():
            off = 0x10 + data[4] * 0x4000 - 0x8000 + addr - 0x8000
            if data[off] != old:
                sys.exit(f"${addr:04X} holds ${data[off]:02X}, not ${old:02X}: is this the right ROM?")
            data[off] = new
        open(PLAYTEST, "wb").write(data)
        rom = PLAYTEST
        print("infinite health:", PLAYTEST)

    if "--no-run" in sys.argv[1:]:
        return
    subprocess.run([retroarch, "-L", CORE, rom])


if __name__ == "__main__":
    main()
