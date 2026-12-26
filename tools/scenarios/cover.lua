-- Is a hidden item uncovered by shooting? Run on either ROM.
--
--   tools/run.py tools/scenarios/cover.lua --out build/cover --timeout 600
--
-- Two rides through Ray Jack's stage in column 2, where the sphere is (row 104). In the first he
-- never fires; in the second he fires all the way. A square of the map holds the item's number
-- in its top five bits and its cover in the low three, so the sphere is a square of $40-$47. Each
-- ride prints that square's cover whenever it changes, and whether the sphere was taken.

local loaded = nil

local function sphere()
  for a = 0x400, 0x4FF do
    local v = peek(a)
    if v >= 0x40 and v <= 0x47 then return a, v & 7 end
  end
end

local function ride(label, fire)
  print("== " .. label)
  reset(); wait(120)
  poke(0xA0, 0); poke(0x63, 0)
  loaded = nil
  press("start")
  wait_until(function() return loaded == 0 and peek(0x1B) == 0 end, 1800)
  wait(120)
  local last, took = nil, false
  for f = 1, 30000 do
    local row = peek(0xA3)
    if row >= 0x80 then break end
    local a, cover = sphere()
    if cover ~= last then
      print(string.format("row %02X: the sphere's cover is %s", row, cover and tostring(cover) or "- (no sphere on the map)"))
      last = cover
    end
    if peek(0xD4) ~= 0 and not took then took = true; print(string.format("row %02X: the sphere was taken", row)) end
    poke(0x9A, 12)
    if row >= 0x5C then
      poke(0x74, 0x22); poke(0x76, 0xB0)
      hold{(fire and f % 8 < 4) and "a" or nil}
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
  at(0x9667, function() jump(0x967A) end)
  at(0x86E8, function() for i = 0, 3 do poke(0x5F + i, i == 0 and 1 or 0) end end)
  local a = ride("never firing", false)
  local b = ride("firing", true)
  print(string.format("RESULT without firing: %s; firing: %s", a and "taken" or "not taken", b and "taken" or "not taken"))
end
