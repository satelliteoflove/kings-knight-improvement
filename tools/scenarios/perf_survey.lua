-- Where does a stage drop frames? Plays one stage (STAGE, 0-4, set by a line put in front of
-- this file; with CAVE set, that stage's cave) with deaths switched off, firing as fast as A can be tapped and weaving left and
-- right, and
-- writes per second of play (with STRONG set, the hero has every stat at its cap): the map row, frames run, frames dropped.
--
-- A frame is dropped when the NMI arrives while the main loop is still working ($19 is 0; the
-- loop sets it to 1 at $BB36 and waits for the NMI to clear it).

local playing, frames, dropped = false, 0, 0

function scenario()
  at(0x86E8, function()
    for a = 0x5F, 0x62 do poke(a, (a - 0x5F == STAGE) and 2 or 0) end
  end)
  at(0x9667, function() jump(0x967A) end)
  at(0xBEB3, function()
    if not playing then return end
    frames = frames + 1
    if peek(0x19) == 0 then dropped = dropped + 1 end
  end)

  wait(120)
  press("start")
  wait_until(function() return peek(0xA0) == STAGE and peek(0x1B) == 0 and peek(0x1E) ~= 0 end, 2400)
  local where = STAGE
  if CAVE then                                 -- put a cave entrance under the hero and go in
    wait(300)
    local x, y = peek(0x74) + 8, peek(0x76) + 8
    for _ = 1, 30 do
      if peek(0x5E) ~= 0 then break end
      local i = ((((y + peek(0x23)) & 0xF0) + peek(0x22)) & 0xF0) | (x >> 4) | (peek(0x22) & 0x0F)
      poke(0x400 + i, 0x48)
      wait(1)
    end
    where = STAGE + 5
    wait_until(function() return peek(0xA0) == where and peek(0x1B) == 0 and peek(0x1E) ~= 0 end, 2400)
  end
  playing = true
  local log = assert(io.open(string.format("%s/perf-%s%d%s.csv", OUT, CAVE and "cave" or "stage", STAGE, STRONG and "-strong" or ""), "w"))
  log:write("second,row,frames,dropped\n")
  local total, lost = 0, 0
  for s = 1, 480 do
    for f = 1, 60 do
      local t = {}
      if f % 4 < 2 then t[#t + 1] = "a" end           -- the game fires on a new press only
      t[#t + 1] = ((s * 60 + f) % 80 < 40) and "left" or "right"
      if f % 30 < 4 then t[#t + 1] = "up" end
      hold(t)
      poke(0x9A, 12)
      if STRONG then poke(0x9B, 3); poke(0x9C, 3); poke(0x9D, 7); poke(0x9E, 7) end
      wait(1)
    end
    log:write(string.format("%d,%d,%d,%d\n", s, peek(0xA3), frames, dropped))
    total, lost = total + frames, lost + dropped
    frames, dropped = 0, 0
    if peek(0xA0) ~= where or peek(0x63) == 0 and STAGE == 4 then break end
  end
  log:close()
  print(string.format("%s %d%s: %d frames, %d dropped (%.1f%%)", CAVE and "cave" or "stage", STAGE,
    STRONG and " (strong)" or "", total, lost, 100 * lost / math.max(total, 1)))
end
