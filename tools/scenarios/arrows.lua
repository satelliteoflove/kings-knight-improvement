-- What the last stage's arrows do. Run on either ROM.
--
--   tools/run.py tools/scenarios/arrows.lua --out build/arrows --timeout 600
--
-- The first four stages are skipped and the party of four forms. The party list is $89 on, the
-- leader first; on the screen the leader is at the top of the diamond and the rest follow
-- clockwise. Then the game's own pickup routine ($9C13) is made to see each arrow under the party,
-- as items.lua does: the arrows are items 23 to 26.
--
--   25  bent to the right   one turn clockwise: the last hero comes to the front
--   26  bent to the left    one turn the other way: the second hero comes to the front
--   23  a loop              one to three turns clockwise ($B164 picks)
--   24  a loop, mirrored    one to three turns the other way

local skip_stages = false
local give, steps = nil, nil
local fails = 0
local NAMES = {[0] = "Ray Jack", "Kaliva", "Barusa", "Toby"}

local function check(what, ok)
  print((ok and "ok    " or "WRONG ") .. what)
  if not ok then fails = fails + 1 end
end

local function party()
  local t = {}
  for i = 0, 3 do t[i + 1] = peek(0x89 + i) end
  return t
end

local function names(t)
  local out = {}
  for i, h in ipairs(t) do out[i] = NAMES[h] end
  return table.concat(out, ", ")
end

local function clockwise(t, k)                 -- the last hero to the front, k times
  local r = {t[1], t[2], t[3], t[4]}
  for _ = 1, k do r = {r[4], r[1], r[2], r[3]} end
  return r
end

local function same(a, b)
  for i = 1, 4 do if a[i] ~= b[i] then return false end end
  return true
end

local function take(item)
  local before = party()
  give = item; steps = nil
  -- Pickups do not run while the party is being pushed along the bottom of the screen, so it is
  -- kept in the middle.
  for _ = 1, 120 do
    poke(0x9A, 12); poke(0x76, 0x90)
    wait(1)
    if not give then break end
  end
  if give then fail("the pickup routine did not run") end
  wait(2)
  local n = steps
  wait_until(function() poke(0x9A, 12); poke(0x76, 0x90) return peek(0x95) == 0 end, 600)
  for _ = 1, 30 do poke(0x76, 0x90); wait(1) end
  local after = party()
  print(string.format("      item %d, %d turn(s): %s  ->  %s", item, n or -1, names(before), names(after)))
  return before, after, n
end

function scenario()
  at(0x86E8, function() if skip_stages then for a = 0x5F, 0x62 do poke(a, 0) end end end)
  at(0x8964, function() for i = 0, 3 do poke(0x05EA + 7 * i, 0) end end)
  at(0x9667, function() jump(0x967A) end)
  at(0x9C13, function()
    if give then
      local s = emu.getState()
      s["cpu.a"] = give * 8; s["cpu.y"] = 0x80; s["cpu.pc"] = 0x9C18
      emu.setState(s)
      give = nil
    end
  end)
  at(0x9D60, function() steps = peek(0x95) end)   -- the arrow has set how many turns

  wait(120)
  skip_stages = true
  press("start")
  wait_until(function() return peek(0xA0) == 4 and peek(0x63) == 1 end, 1200)
  skip_stages = false
  wait_until(function() return peek(0x1B) == 0 end, 1200)
  wait(120)
  check("the party is four", peek(0x8D) == 4)
  shot("party-before")

  local b, a, n = take(25)
  check("item 25: one turn clockwise", n == 1 and same(a, clockwise(b, 1)))
  shot("party-after-25")
  b, a, n = take(26)
  check("item 26: one turn the other way", n == 1 and same(a, clockwise(b, 3)))
  local seen = {}
  for _ = 1, 12 do
    b, a, n = take(23)
    seen[n] = true
    check("item 23: one to three turns clockwise", n >= 1 and n <= 3 and same(a, clockwise(b, n)))
  end
  for _ = 1, 4 do
    b, a, n = take(24)
    seen[n] = true
    check("item 24: one to three turns the other way", n >= 1 and n <= 3 and same(a, clockwise(b, 4 - n)))
  end
  -- the two loops share the code that picks the number
  check("the loops gave 1, 2 and 3 turns over these tries", seen[1] and seen[2] and seen[3])
  if fails > 0 then fail(fails .. " check(s) wrong") end
  print("all checks passed")
end
