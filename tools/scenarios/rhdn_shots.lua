-- Screenshots for the RHDN hack page, on the patched ROM.
--
--   tools/run.py tools/scenarios/rhdn_shots.lua --rom build/kings-knight-improved.nes --out build/rhdn
--
-- Nobody can die. Stage clears are forced and the elements a hero "found" are poked in, as in
-- flow.lua. The win shown on the title's badge is poked in too. Toby's stage is ridden for real, as far as the "?" among the Life Down
-- arrows, with Toby firing up column 8 to uncover it.

local REC = 0x05EA
local loaded = nil
local on_hero_screen = 0
local only = nil                               -- play only this hero's stage

local function in_stage(n)
  wait_until(function() return loaded == n and peek(0x1B) == 0 end, 1800)
  loaded = nil
  wait(120)                                    -- a clear forced any sooner is lost
end

local function give(wpn, shd, spd, jmp, el)
  poke(0x9B, wpn); poke(0x9C, shd); poke(0x9D, spd); poke(0x9E, jmp); poke(0x9F, el)
end

local function clear_stage()
  poke(0x1B, 1); poke(0x1C, 0); poke(0x1D, 0); poke(0x76, 0xF1)
end

-- Weave and fire for n frames.
local function play(n)
  for f = 1, n do
    local dir = (f // 90) % 2 == 0 and "left" or "right"
    hold{dir, (f % 8 < 4) and "a" or nil}
    wait(1)
  end
  hold{}
end

function scenario()
  at(0xB1E9, function() loaded = peek(0xA0) end)
  at(0x87E9, function() on_hero_screen = on_hero_screen + 1 end)
  at(0x9667, function() jump(0x967A) end)       -- no deaths
  at(0x86E8, function()
    if only then for i = 0, 3 do poke(0x5F + i, i == only and 2 or 0) end end
  end)

  print("== the title menu on a new cartridge, and the instruction pages")
  wait(150)
  shot("title-new")
  press("down"); wait(4); press("start"); wait(60)
  for page = 1, 5 do
    shot("howto-" .. page)
    press("a"); wait(40)
  end

  print("== a new game: play, then clear stages")
  reset(); wait(120)
  loaded = nil
  press("start")
  in_stage(0)
  play(900)
  shot("rayjack-play")
  give(1, 1, 4, 3, 0x5); clear_stage()
  wait(120); shot("rayjack-clear")
  in_stage(1); give(2, 2, 3, 4, 0xF); clear_stage()
  in_stage(2); give(1, 2, 3, 4, 0xB); clear_stage()
  in_stage(3); give(3, 1, 5, 6, 0x7); clear_stage()

  on_hero_screen = 0
  wait_until(function() return on_hero_screen > 5 end, 1800)
  wait(30)
  shot("warning")

  print("== the title once the heroes are saved, with one win on the badge")
  poke(0x0163, 1)                              -- the count of wins; Reset keeps it
  reset(); wait(150)
  shot("title-continue")

  print("== Toby alone, ridden to the ? among the arrows")
  reset(); wait(120)
  only = 3
  loaded = nil
  press("down"); wait(4); press("start"); wait(60)   -- NEW GAME, which asks first
  press("down"); wait(4); press("start")             -- YES
  in_stage(3)
  only = nil
  local last = -1
  for f = 1, 20000 do
    local row = peek(0xA3)
    if row ~= last and row >= 0x6C and row <= 0x80 then
      shot(string.format("toby-row-%02X", row)); last = row
    end
    if row > 0x80 or peek(0xD4) ~= 0 then break end
    poke(0x9A, 12)
    if row >= 0x5C then
      poke(0x74, 0x82)                       -- column 8, where the ? is
      hold{(f % 8 < 4) and "a" or nil}
    else
      hold{(f // 60) % 2 == 0 and "left" or "right"}
    end
    wait(1)
  end
  hold{}
  if peek(0xD4) ~= 0 then
    print(string.format("took the ? at row %02X", peek(0xA3)))
    for i = 1, 6 do wait(60); shot(string.format("toby-after-%d", i)) end
  end
end
