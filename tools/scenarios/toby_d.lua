-- Does the "?" item in Toby's stage give the way to element D?
--
-- Starts Toby's stage alone. Nobody can die. Rather than ride 117 rows to the real "?" (row 117,
-- column 8 of his stage), it moves Toby to column 8 and puts a "?" tile under him, then lets the
-- game's own code run and holds Up.

local only_toby = false

local function tile_index(x, y)
  return (((y + peek(0x23)) & 0xF0) + peek(0x22)) & 0xF0 | (x >> 4) | (peek(0x22) & 0x0F)
end

local function find_items()
  local names = {[0x08] = "life+", [0x50] = "A", [0x58] = "B", [0x60] = "C", [0x68] = "D"}
  local out = {}
  for i = 0, 255 do
    local n = names[peek(0x400 + i) & 0xF8]
    if n then out[#out + 1] = string.format("%s@%02X", n, i) end
  end
  return table.concat(out, " ")
end

local function status(label)
  print(string.format("%-22s row=%02X scrollctl=%02X D4=%d D5=%02X x=%02X y=%02X life=%d elements=%X",
    label, peek(0xA3), peek(0x1E), peek(0xD4), peek(0xD5), peek(0x74), peek(0x76), peek(0x9A), peek(0x9F)))
end

function scenario()
  at(0x86E8, function()
    if only_toby then poke(0x5F, 0); poke(0x60, 0); poke(0x61, 0); poke(0x62, 1) end
  end)
  at(0x9667, function() jump(0x967A) end)

  wait(120)
  only_toby = true
  press("start")
  wait_until(function() return peek(0xA0) == 3 and peek(0x63) == 0 and peek(0x1B) == 0 end, 1200)
  only_toby = false
  wait(240)
  poke(0x9A, 4)
  status("playing")

  for _ = 1, 60 do
    if peek(0xD4) ~= 0 then break end
    poke(0x74, 0x82)
    local y = peek(0x76)
    for _, dy in ipairs{0, 8, 15} do
      local i = tile_index(0x88, (y + dy) & 0xFF)
      poke(0x400 + i, 0x40)
    end
    wait(1)
  end
  if peek(0xD4) == 0 then fail("the ? was not picked up") end
  status("? picked up")
  shot("toby-1-picked-up")

  wait_until(function() return peek(0xD4) == 0 end, 3000)
  status("sequence finished")
  print("items on the map: " .. find_items())
  shot("toby-2-revealed")

  hold{"up"}
  for f = 1, 900 do
    wait(1)
    if peek(0x9F) & 8 ~= 0 then
      status("element D collected")
      print("after " .. f .. " frames of holding Up")
      shot("toby-3-collected")
      return
    end
  end
  status("gave up")
  shot("toby-3-gave-up")
  fail("element D was not collected")
end
