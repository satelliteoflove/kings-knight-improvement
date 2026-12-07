-- The instruction pages, on the patched ROM: a screenshot of each, and the way in and out.
--
--   tools/run.py tools/scenarios/howto.lua --rom build/kings-knight-improved.nes --out build/howto

local PAGES = 4

function scenario()
  wait(150)
  press("down"); wait(4)                       -- an empty cartridge: NEW GAME, HOW TO PLAY
  press("start"); wait(90)
  for n = 1, PAGES do
    if peek(0x0165) ~= n - 1 then fail("expected page " .. n) end
    shot("howto-" .. n)
    if n < PAGES then press("a"); wait(90) end
  end
  press("b"); wait(90)
  if peek(0x0165) ~= PAGES - 2 then fail("B did not go back a page") end
  press("left"); wait(90); press("left"); wait(90); press("b"); wait(90)
  if peek(0x0165) ~= 0 then fail("Left or B went past the first page") end
  press("right"); wait(90)
  if peek(0x0165) ~= 1 then fail("Right did not go on a page") end
  press("start"); wait(150)
  shot("howto-exit")
  if peek(0x0160) ~= 1 or peek(0x0165) ~= 1 then fail("Start did not return to the title") end
  press("down"); wait(4); press("a"); wait(90)
  for _ = 1, PAGES do press("a"); wait(90) end
  wait(60)
  if peek(0x0160) ~= 1 then fail("A on the last page did not return to the title") end
  -- and the title still works afterwards
  press("start")
  wait_until(function() return peek(0xA0) == 0 and peek(0x1B) == 0 and peek(0x5F) == 2 end, 1800)
  print("all checks passed")
end
