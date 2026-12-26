-- Power-off, first half: earn CONTINUE, then stop the emulator. Run power_b.lua next, both with
-- the same --save name, so that the second run starts from the save file Mesen wrote:
--
--   tools/run.py tools/scenarios/power_a.lua --rom build/kings-knight-improved.nes --save power
--   tools/run.py tools/scenarios/power_b.lua --rom build/kings-knight-improved.nes --save power --forget

local loaded = nil
local on_hero_screen = 0

local function clear_next(n, el)
  wait_until(function() return loaded == n and peek(0x1B) == 0 end, 1800)
  loaded = nil
  wait(120)
  poke(0x9F, el)
  poke(0x1B, 1); poke(0x1C, 0); poke(0x1D, 0); poke(0x76, 0xF1)
end

function scenario()
  at(0xB1E9, function() loaded = peek(0xA0) end)
  at(0x87E9, function() on_hero_screen = on_hero_screen + 1 end)
  at(0x9667, function() jump(0x967A) end)
  wait(150)
  if peek(0x0160) ~= 1 then fail("expected an empty cartridge") end
  press("start")
  clear_next(0, 0x0F); clear_next(1, 0x05); clear_next(2, 0x0F); clear_next(3, 0x07)
  wait_until(function() return on_hero_screen > 5 end, 1800)
  wait(30)
  print("the warning screen is up; stopping here")
end
