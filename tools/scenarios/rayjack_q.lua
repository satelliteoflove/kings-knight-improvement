-- What does the "?" in Ray Jack's stage do? Run on either ROM.
--
--   tools/run.py tools/scenarios/rayjack_q.lua --out build/rayjack-q --timeout 600
--
-- Two rides through Ray Jack's stage with deaths skipped. The first stays in column 8 and never
-- takes the "?". The second sits in column 2 from row $5C, firing, to uncover and take the "?" at
-- row 104 ($68), then moves to column 8 as well. Each ride prints, for every map row from $60, how
-- many squares of the on-screen map ($0400-$04FF) are hidden stones ($98), rising ($A2) or
-- raised ($02), and takes a screenshot every fourth row.

local loaded = nil

local function count(v)
  local n = 0
  for a = 0x400, 0x4FF do if peek(a) == v then n = n + 1 end end
  return n
end

local function ride(label, take)
  print("== " .. label)
  reset(); wait(120)
  poke(0xA0, 0); poke(0x63, 0)
  loaded = nil
  press("start")
  wait_until(function() return loaded == 0 and peek(0x1B) == 0 end, 1800)
  wait(120)
  local last, took = -1, nil
  for f = 1, 30000 do
    local row = peek(0xA3)
    if peek(0xD4) ~= 0 and not took then
      took = row
      print(string.format("took the ? at row %02X: $D4=%d $D6=%02X", row, peek(0xD4), peek(0xD6)))
    end
    if row ~= last and row >= 0x60 then
      print(string.format("row %02X  $D4=%d  hidden %2d  rising %2d  raised %2d",
        row, peek(0xD4), count(0x98), count(0xA2), count(0x02)))
      if row % 4 == 0 then
        shot(string.format("%s-row-%02X", label, row))
      end
      last = row
    end
    if row >= 0x94 then break end
    poke(0x9A, 12)
    if take and not took and row >= 0x5C then
      poke(0x74, 0x22)
      poke(0x76, 0xB0)                       -- terrain in this column pushes him to the bottom edge
      hold{(f % 8 < 4) and "a" or nil}
    elseif row >= 0x5C then
      poke(0x74, 0x82)
      hold{}
    else
      hold{(f // 60) % 2 == 0 and "left" or "right"}
    end
    wait(1)
  end
  hold{}
  return took
end

function scenario()
  at(0xB1E9, function() loaded = peek(0xA0) end)
  at(0x9667, function() jump(0x967A) end)       -- no deaths
  at(0x9D10, function() print(string.format("the ? handler ran at row %02X", peek(0xA3))) end)
  at(0x86E8, function() for i = 0, 3 do poke(0x5F + i, i == 0 and 1 or 0) end end)
  ride("without", false)
  local took = ride("with", true)
  if not took then fail("never took the ?") end
end
