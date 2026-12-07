#!/usr/bin/env python3
"""Run a scenario headless in Mesen 2.

    tools/run.py tools/scenarios/continue.lua [--rom FILE] [--out build/shots] [--timeout 300]

A scenario is Lua that defines scenario(), which runs as a coroutine, one step per frame, with:

    wait(n)              let n frames pass
    press("start")       hold a button for 4 frames, then release it for 12
    hold{"up", "a"}      buttons to keep down until the next hold{}
    wait_until(fn, max)  wait for fn() to be true; fails the run after max frames
    peek(a), poke(a, v)  CPU memory
    at(pc, fn)           call fn() each time the CPU is about to execute pc
    jump(pc)             from inside at(): continue at another address
    shot(name)           screenshot to <out>/<name>.png
    reset()              press the console's Reset button
    fail(msg)            end the run with an error

Everything the scenario prints goes to stdout.

Mesen keeps a ROM's battery save in a file named after the ROM, and would carry it from one run to
the next. So each run uses its own copy of the ROM under a one-off name, and its save file is
deleted afterwards: every run starts with an empty cartridge. To test what survives power-off, give
two runs the same --save NAME; that save is kept until a run is given --forget as well.
"""
import argparse
import glob
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAVES = os.path.expanduser("~/.config/Mesen2/Saves")

PRELUDE = r'''
OUT = "@OUT@"
local MEM = emu.memType.nesMemory
local held, co = {}, nil

function fail(msg) print("FAIL: " .. tostring(msg)); emu.stop(1) end
local function guard(fn)
  return function(...)
    local ok, err = xpcall(fn, debug.traceback, ...)
    if not ok then fail(err) end
  end
end

function peek(a) return emu.read(a, MEM) end
function poke(a, v) emu.write(a, v, MEM) end
function wait(n) for _ = 1, n do coroutine.yield() end end
function hold(t) held = {}; for _, b in ipairs(t) do held[b] = true end end
function press(b) hold{b}; wait(4); hold{}; wait(12) end
function reset() emu.reset() end
function wait_until(fn, max)
  for _ = 1, max do if fn() then return end; coroutine.yield() end
  fail("timed out waiting, " .. debug.traceback())
end
function shot(name)
  local f = assert(io.open(OUT .. "/" .. name .. ".png", "wb"))
  f:write(emu.takeScreenshot()); f:close()
end
-- Run fn when the original program reaches pc. On the patched ROM the new code shares
-- $8000-$9FFF with the original's first bank, so the hook only counts when the address is
-- mapped to the original program (the last 32K of the PRG ROM).
local PRG_SIZE = emu.getMemorySize(emu.memType.nesPrgRom)
function at(pc, fn)
  local g = guard(fn)
  emu.addMemoryCallback(function(...)
    local a = emu.convertAddress(pc, MEM, emu.cpuType.nes)
    if a and a.address and a.address < PRG_SIZE - 0x8000 then return end
    return g(...)
  end, emu.callbackType.exec, pc, pc, emu.cpuType.nes, MEM)
end
function jump(pc)
  local s = emu.getState(); s["cpu.pc"] = pc; emu.setState(s)
end

emu.addEventCallback(guard(function() emu.setInput(held, 0) end), emu.eventType.inputPolled)
emu.addEventCallback(guard(function()
  co = co or coroutine.create(scenario)
  if coroutine.status(co) == "dead" then return end    -- frames can still end after emu.stop
  local ok, err = coroutine.resume(co)
  if not ok then fail(debug.traceback(co, err)) end
  if coroutine.status(co) == "dead" then emu.stop(0) end
end), emu.eventType.endFrame)
'''


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("scenario")
    ap.add_argument("--rom", default=glob.glob(os.path.join(ROOT, "*.nes"))[0])
    ap.add_argument("--out", default=os.path.join(ROOT, "build", "shots"))
    ap.add_argument("--timeout", type=int, default=300)
    ap.add_argument("--save", metavar="NAME", help="keep the battery save under this name, for a later run")
    ap.add_argument("--forget", action="store_true", help="with --save: delete that save after this run")
    a = ap.parse_args()
    name = "kktest-" + (a.save or f"run{os.getpid()}")
    work = tempfile.mkdtemp()
    rom = os.path.join(work, name + ".nes")
    shutil.copyfile(a.rom, rom)
    save = os.path.join(SAVES, name + ".sav")
    out = os.path.abspath(a.out)
    os.makedirs(out, exist_ok=True)
    with open(a.scenario) as f:
        script = PRELUDE.replace("@OUT@", out) + "\n" + f.read()
    with tempfile.NamedTemporaryFile("w", suffix=".lua", delete=False) as f:
        f.write(script)
    try:
        p = subprocess.run(["mesen2", "--testRunner", "--doNotSaveSettings", "--nes.port1.type=NesController",
                            f"--timeout={a.timeout}",
                            rom, f.name],
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                           timeout=a.timeout + 30)
    finally:
        os.unlink(f.name)
        shutil.rmtree(work)
        if (not a.save or a.forget) and os.path.exists(save):
            os.remove(save)
    for line in p.stdout.splitlines():
        if "Uninitialized memory read" not in line:
            print(line)
    if p.returncode:
        sys.exit(f"mesen exit {p.returncode}")


if __name__ == "__main__":
    main()
