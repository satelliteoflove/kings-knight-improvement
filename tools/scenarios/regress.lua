-- A fingerprint of work RAM for every frame, to compare the patched ROM with the original.
-- Left out: the stack page (where the patch also keeps its own variables), the flags in $5F-$62,
-- which the patch sets to 2 on a new game, and the sprite at $0320 that the title menu uses for
-- its cursor.
-- Plays the title, the attract demo, then a new game with a fixed stream of buttons.

local BUTTONS = {"up", "down", "left", "right", "a", "b"}

local function fingerprint()
  local h = 5381
  for a = 0, 0x7FF do
    if not (a >= 0x100 and a <= 0x1FF) and not (a >= 0x5F and a <= 0x62)
       and not (a >= 0x320 and a <= 0x323) then
      h = (h * 33 + peek(a)) & 0xFFFFFFFF
    end
  end
  return h
end

function scenario()
  local log = assert(io.open(OUT .. "/regress.txt", "w"))
  local dump = assert(io.open(OUT .. "/ram.bin", "wb"))
  local function step()
    wait(1)
    log:write(string.format("%08X\n", fingerprint()))
    local t = {}
    for a = 0, 0xFF do t[#t + 1] = string.char(peek(a)) end
    dump:write(table.concat(t))
  end
  for _ = 1, 1500 do step() end             -- title, into the demo
  hold{"start"}; for _ = 1, 4 do step() end
  hold{}; for _ = 1, 120 do step() end
  hold{"start"}; for _ = 1, 4 do step() end
  hold{}; for _ = 1, 400 do step() end
  local r = 12345
  for f = 1, 6000 do
    if f % 12 == 1 then
      r = (r * 1103515245 + 12345) & 0x7FFFFFFF
      local t = {}
      for i, b in ipairs(BUTTONS) do if (r >> (i + 8)) & 1 == 1 then t[#t + 1] = b end end
      hold(t)
    end
    step()
  end
  log:close(); dump:close()
end
