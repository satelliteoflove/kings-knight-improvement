-- The title menu and the battery save, on the patched ROM.
--
--   tools/run.py tools/scenarios/menu.lua --rom build/kings-knight-improved.nes --out build/menu
--
-- Stage clears are forced and nobody can die, as in flow.lua. Power-off is not tested here: the
-- save RAM is read back directly instead.

local REC = 0x05EA
local loaded = nil
local on_hero_screen, on_title = 0, 0
local fails = 0

local function check(what, ok)
  print((ok and "ok    " or "WRONG ") .. what)
  if not ok then fails = fails + 1 end
end

local function in_stage(n)
  wait_until(function() return loaded == n and peek(0x1B) == 0 end, 1800)
  loaded = nil
  wait(120)
end

local function clear_stage(el)
  poke(0x9F, el)
  poke(0x1B, 1); poke(0x1C, 0); poke(0x1D, 0); poke(0x76, 0xF1)
end

local function title()                       -- wait for the menu to be up
  local n = on_title
  wait_until(function() return on_title > n end, 1800)
  wait(30)
end

-- the save's first copy: lock, wins, and whether it checks out
local function save()
  local sig = string.char(peek(0x6000), peek(0x6001), peek(0x6002), peek(0x6003))
  local sum = 0
  for a = 0x6004, 0x6021 do sum = (sum + peek(a)) & 0xFF end
  return { ok = sig == "KKS1" and (sum ~ 0xA5) == peek(0x6022), lock = peek(0x6004), wins = peek(0x6005),
           el = { peek(0x6006 + 6), peek(0x6006 + 13), peek(0x6006 + 20), peek(0x6006 + 27) } }
end

-- Power-off and on again, as far as the game can tell: Reset with its "RAM is good" signature
-- spoiled, so that it clears all of its RAM. The cartridge's save RAM is left alone.
local function power_cycle()
  poke(0x078D, 0)
  reset(); wait(150)
end

local SAVERAM = emu.memType.nesSaveRam
local function spoil(copy) emu.write(copy * 0x40 + 10, emu.read(copy * 0x40 + 10, SAVERAM) ~ 0xFF, SAVERAM) end

-- The new code runs with its bank in place of the game's $8000-$9FFF. The NMI handler must not
-- need anything from there.
local in_nmi, nmi_touched = false, 0
at(0xBEB3, function() in_nmi = true end)
at(0xBF35, function() in_nmi = false end)
emu.addMemoryCallback(function(addr)
  if in_nmi then
    nmi_touched = nmi_touched + 1
    if nmi_touched < 5 then print(string.format("NMI read $%04X", addr)) end
  end
end, emu.callbackType.read, 0x8000, 0x9FFF, emu.cpuType.nes, emu.memType.nesMemory)

function scenario()
  at(0xB1E9, function() loaded = peek(0xA0) end)
  at(0x87E9, function() on_hero_screen = on_hero_screen + 1 end)
  at(0x9667, function() jump(0x967A) end)       -- no deaths
  -- the menu's own loop: the first instruction after its wait for a frame
  -- (found by the test, as the address moves with the code)

  print("== power-on")
  wait(150)
  shot("menu-new")
  check("no CONTINUE on a new cartridge: layout 1", peek(0x0160) == 1)
  check("the save RAM works", peek(0x0162) == 1)
  local s = save()
  check("a new save was written, locked, no wins", s.ok and s.lock == 1 and s.wins == 0)

  print("== Select does nothing while locked")
  press("select"); wait(30)
  check("still on the title", on_hero_screen == 0)

  print("== Down, Down wraps to NEW GAME; Start begins a game")
  press("down"); wait(4)
  check("cursor on HOW TO PLAY", peek(0x0161) == 1)
  press("down"); wait(4)
  check("cursor back on NEW GAME", peek(0x0161) == 0)
  press("start")
  in_stage(0); clear_stage(0x0F)
  in_stage(1)
  check("nothing saved after one stage", save().lock == 1)
  clear_stage(0x0F)
  in_stage(2); clear_stage(0x0B)               -- Barusa misses C
  in_stage(3); clear_stage(0x0F)
  wait_until(function() return on_hero_screen > 5 end, 1800)
  wait(30)
  shot("warning")
  s = save()
  check("the warning screen saved the heroes and unlocked CONTINUE", s.ok and s.lock == 0)
  check("with the elements they had", s.el[1] == 0x0F and s.el[3] == 0x0B)

  print("== Reset: CONTINUE on top, and chosen by Start alone")
  reset(); wait(150)
  shot("menu-continue")
  check("layout 0, cursor on CONTINUE", peek(0x0160) == 0 and peek(0x0161) == 0)
  on_hero_screen = 0
  press("start")
  wait_until(function() return on_hero_screen > 5 end, 600)
  check("Start opened the hero screen", true)

  print("== a replay is saved as its stage ends")
  for _ = 1, 2 do press("down") end            -- Barusa
  press("a"); press("start")
  in_stage(2); clear_stage(0x0F)
  wait(240)
  s = save()
  check("Barusa's C is in the save", s.ok and s.el[3] == 0x0F)

  print("== power off and on: the heroes come back")
  for a = REC, REC + 27 do poke(a, 0) end
  power_cycle()
  check("CONTINUE is on the menu", peek(0x0160) == 0 and peek(0x0520) == 0)
  check("the records were loaded", peek(REC + 6) == 0x0F and peek(REC + 20) == 0x0F)

  print("== one copy of the save spoiled")
  spoil(0)
  check("the first copy no longer checks out", not save().ok)
  power_cycle()
  check("CONTINUE is still there, from the second copy", peek(0x0160) == 0 and peek(REC + 20) == 0x0F)
  check("and the first copy is mended", save().ok)

  print("== beating the game")
  on_hero_screen = 0
  press("start")                               -- CONTINUE
  wait_until(function() return on_hero_screen > 5 end, 600)
  loaded = nil
  press("start")                               -- nobody picked: on to stage 5
  in_stage(4)
  poke(0xDD, 1); poke(0x1B, 1)                 -- the dragon is beaten
  wait(300)
  shot("ending")
  s = save()
  check("one win counted, and CONTINUE locked", s.ok and s.wins == 1 and s.lock == 1)
  power_cycle()
  check("after power-off: no CONTINUE, one win", peek(0x0160) == 1 and peek(0x0163) == 1)

  print("== both copies spoiled")
  spoil(0); spoil(1)
  power_cycle()
  s = save()
  check("a new save: locked, no wins", s.ok and s.lock == 1 and s.wins == 0 and peek(0x0160) == 1)

  print("== earn CONTINUE again")
  press("start")
  in_stage(0); clear_stage(0x0F)
  in_stage(1); clear_stage(0x0F)
  in_stage(2); clear_stage(0x0F)
  in_stage(3); clear_stage(0x07)
  on_hero_screen = 0
  wait_until(function() return on_hero_screen > 5 end, 1800)

  print("== NEW GAME asks first; NO goes back")
  reset(); wait(150)
  press("down"); wait(4)                       -- this Reset came with the game's pad lock set
  check("the cursor moved to NEW GAME", peek(0x0161) == 1)
  press("start"); wait(90)
  shot("menu-erase")
  check("the question is up, cursor on NO", peek(0x0160) == 2 and peek(0x0161) == 0)
  press("start"); wait(90)
  check("NO: back to the menu with CONTINUE", peek(0x0160) == 0 and save().lock == 0)

  print("== YES erases and starts a new game")
  press("down"); wait(4)
  press("start"); wait(90)
  press("down"); wait(4)
  loaded = nil
  press("start")
  in_stage(0)
  s = save()
  check("the save is locked again", s.ok and s.lock == 1)
  reset(); wait(150)
  check("after Reset there is no CONTINUE", peek(0x0160) == 1)
  shot("menu-after-erase")

  print("== left alone, the title still goes to the demo")
  local demo = false
  for _ = 1, 900 do
    if peek(0xDF) ~= 0 then demo = true break end
    wait(1)
  end
  check("the attract demo started", demo)
  wait(120); shot("demo")

  check("the NMI handler never read from $8000-$9FFF", nmi_touched == 0)
  print(fails == 0 and "all checks passed" or (fails .. " checks failed"))
  if fails > 0 then fail("see above") end
end
