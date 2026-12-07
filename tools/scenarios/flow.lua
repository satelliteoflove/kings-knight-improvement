-- The stage 5 warning and replays, on the patched ROM.
--
-- Stage clears and deaths are forced; the stats and elements a hero "found" are poked in.
-- Every check that fails ends the run.

local NAMES = {[0] = "RayJack", "Kaliva", "Barusa", "Toby"}
local REC = 0x05EA
local die_now = false
local on_hero_screen = 0
local loaded = nil                             -- the stage most recently set up

local function check(cond, what)
  print((cond and "ok    " or "WRONG ") .. what)
  if not cond then fail(what) end
end

local function rec(i, k) return peek(REC + i * 7 + k) end

local function show()
  for i = 0, 3 do
    print(string.format("      %-8s dead=%d life=%2d wpn=%d shd=%d spd=%d jmp=%d elements=%X",
      NAMES[i], rec(i,0), rec(i,1), rec(i,2), rec(i,3), rec(i,4), rec(i,5), rec(i,6)))
  end
end

local function in_stage(n)
  wait_until(function() return loaded == n and peek(0x1B) == 0 end, 1800)
  loaded = nil
  wait(120)
end

local function stage5()
  wait_until(function() return loaded == 4 and peek(0x63) == 1 and peek(0x1B) == 0 end, 2400)
  loaded = nil
  wait(30)
end

local function warned()
  on_hero_screen = 0
  wait_until(function() return on_hero_screen > 5 end, 1800)
  wait(30)
end

local function give(wpn, shd, spd, jmp, el)
  poke(0x9B, wpn); poke(0x9C, shd); poke(0x9D, spd); poke(0x9E, jmp); poke(0x9F, el)
end

local function clear_stage()
  poke(0x1B, 1); poke(0x1C, 0); poke(0x1D, 0); poke(0x76, 0xF1)
  wait(5)
end

local function pick(n)
  for _ = 1, n do press("down") end
  press("a")
end

-- Start a new game from the title. Once heroes are saved, CONTINUE is on top of the menu
-- ($0160 is 0) and NEW GAME asks before erasing them.
local function new_game()
  loaded = nil
  wait(40)
  if peek(0x0160) == 0 then
    press("down"); press("start"); wait(90)
    press("down"); press("start")
  else
    press("start")
  end
end

function scenario()
  at(0xB1E9, function() loaded = peek(0xA0) end)
  at(0x87E9, function() on_hero_screen = on_hero_screen + 1 end)
  at(0x965C, function() if die_now then die_now = false; jump(0x9667) end end)

  wait(120)
  print("== a first run with Toby short of element D")
  new_game()
  in_stage(0)
  check(peek(0x9B) == 0 and peek(0x9C) == 0 and peek(0x9D) == 1 and peek(0x9E) == 0 and peek(0x9F) == 0,
        "Ray Jack starts from nothing but his free speed point")
  give(3, 3, 7, 7, 0xF); clear_stage()
  in_stage(1)
  check(peek(0x9E) == 1 and peek(0x9B) == 0, "Kaliva starts with only his free jump point")
  give(2, 2, 3, 4, 0xF); clear_stage()
  in_stage(2)
  give(1, 2, 3, 4, 0xF); clear_stage()
  in_stage(3)
  give(3, 1, 5, 6, 0x7); clear_stage()
  warned()
  check(peek(0x63) == 0, "the hero screen came up instead of stage 5")
  show()
  shot("flow-1-warning")

  print("== replay Toby and find D")
  pick(3)
  shot("flow-2-toby-picked")
  loaded = nil
  press("start")
  in_stage(3)
  check(peek(0x9B) == 3 and peek(0x9C) == 1 and peek(0x9D) == 5 and peek(0x9E) == 6 and peek(0x9F) == 7,
        "Toby's replay starts with his stats and elements")
  check(peek(0x9A) == 12, "with full life")
  poke(0x9F, peek(0x9F) | 8); clear_stage()
  stage5()
  check(rec(3, 6) == 0xF, "Toby's record has all four elements")
  check(peek(0x8D) == 4, "all four are in the party")
  shot("flow-3-stage5")

  print("== a new game after Reset starts everyone from nothing")
  reset(); wait(120)
  new_game()
  in_stage(0)
  check(peek(0x9B) == 0 and peek(0x9D) == 1 and peek(0x9F) == 0, "Ray Jack starts from nothing again")

  print("== carrying on without a replay; dying in a replay")
  give(1, 1, 2, 2, 0x1); clear_stage()
  in_stage(1); give(1, 1, 1, 2, 0x2); clear_stage()
  in_stage(2); give(1, 2, 1, 1, 0x4); clear_stage()
  in_stage(3); give(1, 1, 2, 1, 0x8); clear_stage()
  warned()
  shot("flow-4-warning-again")
  pick(1)                                      -- Kaliva
  loaded = nil
  press("start")
  in_stage(1)
  check(peek(0x9F) == 2, "Kaliva's replay starts with his element")
  poke(0x9F, 3)
  die_now = true
  warned()
  check(rec(1, 0) == 1, "Kaliva is dead")
  check(rec(1, 6) == 3 and rec(1, 2) == 1 and rec(1, 4) == 1 and rec(1, 5) == 2, "and has kept everything")
  shot("flow-5-kaliva-dead")
  show()

  loaded = nil
  press("start")                               -- nobody picked
  stage5()
  check(peek(0x8D) == 3, "Start with nobody picked goes on to stage 5, without the dead hero")

  print("== everyone dead can still replay")
  reset(); wait(120)
  press("select"); wait(60)
  for i = 0, 3 do poke(REC + i * 7, 1) end
  pick(2)
  loaded = nil
  press("start")
  in_stage(2)
  check(peek(0x99) == 0, "Barusa is playing, alive")
  clear_stage()
  warned()
  check(rec(2, 0) == 0, "and is revived when he clears the stage")

  print("== the attract demo ignores a flag left over from the hero screen")
  reset(); wait(120)
  press("select"); wait(60)
  poke(REC + 5, 6)                             -- Ray Jack's jump
  press("a")                                   -- pick him, then leave without starting
  wait(10)
  reset(); wait(60)
  loaded = nil
  wait_until(function() return loaded == 0 end, 1500)
  wait(30)
  check(peek(0x9E) == 0 and peek(0x9D) == 2 and peek(0x9B) == 3, "the demo's hero has the demo's stats")

  print("== every element found, but a hero dead")
  reset(); wait(120)
  new_game()
  in_stage(0); give(1, 1, 2, 1, 0xF); clear_stage()
  in_stage(1); give(1, 1, 1, 2, 0xF); clear_stage()
  in_stage(2); poke(0x9F, 0xF); die_now = true
  in_stage(3); give(1, 1, 2, 1, 0xF); clear_stage()
  warned()
  check(peek(0x63) == 0 and rec(2, 0) == 1, "a dead hero alone brings up the hero screen")
  print("all checks passed")
end
