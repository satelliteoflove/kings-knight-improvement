-- What does Kaliva's spell (spell 1) do, and what is the party standing in when it's cast?
-- Meant for the original ROM.
--
-- Two rides into stage 5 with all four heroes alive and every element, set up as in
-- spell_party.lua. The first rides through Kaliva's window without casting, with a picture
-- every 20 frames, to show what is there. The second casts as soon as an enemy is on screen and
-- takes a picture every 4 frames. Each prints the enemy slots ($067F on, 11 of them) and the
-- background palette. The second ride then presses B again in the same window.

local skip_stages = false

local function slots()
  local t = {}
  for i = 0, 10 do t[#t + 1] = string.format("%02X", peek(0x067F + i)) end
  return table.concat(t, " ")
end

local function live()
  local n = 0
  for i = 0, 10 do if peek(0x067F + i) < 0x80 then n = n + 1 end end
  return n
end

local function palette()
  local t = {}
  for i = 0, 15 do t[#t + 1] = string.format("%02X", peek(0x0500 + i)) end
  return table.concat(t, " ")
end

local function to_stage5()
  wait(120)
  skip_stages = true
  press("start")
  wait_until(function() return peek(0xA0) == 4 and peek(0x63) == 1 end, 1200)
  skip_stages = false
  wait_until(function() return peek(0x1B) == 0 end, 1200)
end

local function make_leader(hero)
  for i = 0, 3 do
    if peek(0x89 + i) == hero then
      local first = peek(0x89)
      poke(0x89, hero); poke(0x89 + i, first)
      return
    end
  end
end

function scenario()
  at(0x86E8, function()
    if skip_stages then for a = 0x5F, 0x62 do poke(a, 0) end end
  end)
  at(0x8964, function()
    for i = 0, 3 do poke(0x05EA + 7 * i, 0); poke(0x05EA + 7 * i + 6, 0x0F) end
  end)
  at(0x9667, function() jump(0x967A) end)

  print("== ride through the window without casting")
  to_stage5()
  local n = 0
  for f = 1, 12000 do
    poke(0x9A, 12)
    wait(1)
    if peek(0xD8) ~= 0 and peek(0xD9) == 1 then
      if n == 0 then print("palette in window 1: " .. palette()) end
      if n % 20 == 0 then
        shot(string.format("ride-%03d", n))
        if n % 200 == 0 then print(string.format("ride frame %3d: slots %s", n, slots())) end
      end
      n = n + 1
    elseif n > 0 then break end
  end
  print("window lasted " .. n .. " frames")

  reset()
  poke(0xA0, 0); poke(0x63, 0)
  print("== cast with enemies on screen")
  to_stage5()
  for f = 1, 12000 do
    poke(0x9A, 12)
    wait(1)
    if peek(0xD8) ~= 0 and peek(0xD9) == 1 and live() >= 2 then break end
  end
  make_leader(1); wait(2)
  print("before B: slots " .. slots())
  shot("cast-before")
  press("b")
  for i = 1, 30 do
    wait(4)
    poke(0x9A, 12)
    shot(string.format("cast-%02d", i))
    if i <= 8 or i % 5 == 0 then
      print(string.format("after %3d frames: $DA=%d slots %s", i * 4, peek(0xDA), slots()))
    end
  end

  print("== B again in the same window, once enemies are back")
  for f = 1, 600 do
    poke(0x9A, 12)
    wait(1)
    if live() >= 2 then break end
  end
  local before = slots()
  press("b")
  wait(8)
  print(string.format("window still open: %s; slots before %s, after %s",
    peek(0xD8) ~= 0 and "yes" or "no", before, slots()))
  print("RESULT second B in the window: " .. (live() >= 2 and "nothing" or "ENEMIES CLEARED AGAIN"))
end
