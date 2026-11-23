-- Ride through stage 5 with no spells and nobody able to die, photographing what is there.
-- Deaths are skipped at their source ($9667, the start of the routine that kills the party's
-- current hero), so this shows the course and not whether a player could survive it.

local skip_stages = false
local n = 0

local function pos() return (peek(0xA3) - (peek(0x86) >> 4)) & 0xFF end

function scenario()
  at(0x86E8, function()
    if skip_stages then for a = 0x5F, 0x62 do poke(a, 0) end end
  end)
  at(0x9667, function() jump(0x967A) end)     -- $967A is that routine's RTS

  wait(120)
  skip_stages = true
  press("start")
  wait_until(function() return peek(0xA0) == 4 and peek(0x63) == 1 end, 1200)
  skip_stages = false
  wait_until(function() return peek(0x1B) == 0 end, 1200)

  local last_d8, last_pos, stuck = -1, -1, 0
  for f = 1, 9000 do
    poke(0x9A, 12)
    wait(1)
    local d8, p = peek(0xD8), pos()
    if d8 ~= last_d8 then
      print(string.format("frame %5d pos=%02X A3=%02X window=%d spell=%d", f, p, peek(0xA3), d8, peek(0xD9)))
      shot(string.format("w%05d", f))
      last_d8 = d8
    end
    if f % 300 == 0 then
      print(string.format("frame %5d pos=%02X A3=%02X y86=%02X%02X party=%d lead=%d", f, p,
        peek(0xA3), peek(0x87), peek(0x86), peek(0x8D), peek(0x89)))
      shot(string.format("s%05d", f))
    end
  end
end
