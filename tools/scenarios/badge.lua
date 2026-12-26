-- The badge for games won, on the patched ROM: screenshots of the title at several counts.
--
--   tools/run.py tools/scenarios/badge.lua --rom build/kings-knight-improved.nes --out build/badge
--
-- The count ($0163) is poked and the game Reset, which keeps it. menu.lua is the test that a win
-- raises the count and that it is saved.

function scenario()
  wait(150)
  shot("wins-0")
  for _, n in ipairs{1, 7, 10, 42, 99} do
    poke(0x0163, n)
    reset(); wait(150)
    if peek(0x0163) ~= n then fail("the count did not survive Reset") end
    shot("wins-" .. n)
  end
  -- with CONTINUE and with the erase question on the screen
  poke(0x0520, 0); poke(0x0163, 3)
  reset(); wait(150)
  shot("wins-3-continue")
  press("down"); wait(4); press("start"); wait(120)
  shot("wins-3-erase")
  print("done")
end
