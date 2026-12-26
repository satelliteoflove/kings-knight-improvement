-- Does a spell work in stage 5 with a hero dead? Meant for the original ROM.
--
-- Three runs. In each, the first four stages are skipped and every hero is given all four
-- elements as the party forms for stage 5. The first run has all four heroes alive; the second
-- has Toby dead; the third has all four alive but Barusa without element A. Nobody can die in
-- stage 5 ($9667 is skipped). At Kaliva's spell window (the first one) Kaliva is made the leader
-- by swapping him to the front of the party list ($89 on), and B is pressed. A spell taking
-- effect sets $DA to the spell's number.
--
-- The first run goes on through the stage. It also presses B where a spell should not work
-- (before any window, with the wrong leader, after the window has passed) and casts the other
-- three spells in their windows with their own heroes leading.

local skip_stages = false
local dead = nil                               -- hero to mark dead as stage 5 starts
local short = nil                              -- hero to leave without element A

local function make_leader(hero)
  for i = 0, 3 do
    if peek(0x89 + i) == hero then
      local first = peek(0x89)
      poke(0x89, hero); poke(0x89 + i, first)
      return true
    end
  end
  return false
end

local SPELL_HERO = {1, 3, 2, 0}               -- Kaliva, Toby, Barusa, Ray Jack ($836B)
local NAMES = {[0] = "Ray Jack", "Kaliva", "Barusa", "Toby"}

-- Press B and say whether a spell took effect.
local function press_b()
  local before = peek(0xDA)
  press("b")
  for _ = 1, 60 do
    if peek(0xDA) ~= before then return true end
    wait(1)
  end
  return false
end

-- Stand still until the stage scrolls into spell n's window.
local function to_window(n)
  for f = 1, 12000 do
    poke(0x9A, 12)
    wait(1)
    if peek(0xD8) ~= 0 and peek(0xD9) == n then wait(20) return end
  end
  fail("never reached window " .. n)
end

local function run(label, all)
  print("== " .. label)
  wait(120)
  skip_stages = true
  press("start")
  wait_until(function() return peek(0xA0) == 4 and peek(0x63) == 1 end, 1200)
  skip_stages = false
  wait_until(function() return peek(0x1B) == 0 end, 1200)
  print(string.format("party of %d, leader %d", peek(0x8D), peek(0x89)))
  local notes = {}
  if all then
    wait(60)
    make_leader(1); wait(2)
    notes[#notes + 1] = "B before any window, Kaliva leading: " .. (press_b() and "CAST" or "nothing")
  end
  to_window(1)
  if all then
    make_leader(3); wait(2)
    notes[#notes + 1] = "B in Kaliva's window, Toby leading: " .. (press_b() and "CAST" or "nothing")
  end
  if not make_leader(1) then fail("Kaliva is not in the party") end
  wait(2)
  print(string.format("in window %d, leader %d, party %d, $DA=%d", peek(0xD9), peek(0x89), peek(0x8D), peek(0xDA)))
  local cast = press_b()
  print(string.format("after B: $DA=%d, spell %s", peek(0xDA), cast and "CAST" or "not cast"))
  wait(30)
  shot("spell-" .. label)
  if all then
    notes[#notes + 1] = "spell 1, Kaliva leading: " .. (cast and "cast" or "NOT CAST")
    wait_until(function() poke(0x9A, 12) return peek(0xD8) == 0 end, 6000)
    wait(30)
    make_leader(1); wait(2)
    notes[#notes + 1] = "B after Kaliva's window, Kaliva leading: " .. (press_b() and "CAST" or "nothing")
    for n = 2, 4 do
      to_window(n)
      make_leader(SPELL_HERO[n]); wait(2)
      local ok = press_b() and peek(0xDA) == n
      notes[#notes + 1] = string.format("spell %d, %s leading: %s", n, NAMES[SPELL_HERO[n]], ok and "cast" or "NOT CAST")
      wait(60)
      shot("spell-" .. n)
      wait_until(function() poke(0x9A, 12) return peek(0xD8) == 0 end, 6000)
    end
    for _, line in ipairs(notes) do print("RESULT " .. line) end
  end
  return cast
end

function scenario()
  at(0x86E8, function()
    if skip_stages then for a = 0x5F, 0x62 do poke(a, 0) end end
  end)
  at(0x8964, function()                        -- the party forms for stage 5
    for i = 0, 3 do
      poke(0x05EA + 7 * i, (i == dead) and 1 or 0)
      poke(0x05EA + 7 * i + 6, (i == short) and 0x0E or 0x0F)
    end
  end)
  at(0x9667, function() jump(0x967A) end)

  dead = nil
  local four = run("four-alive", true)
  reset()
  poke(0xA0, 0); poke(0x63, 0)                -- Reset keeps RAM; don't see the last run's stage 5
  dead = 3
  local three = run("toby-dead")
  reset()
  poke(0xA0, 0); poke(0x63, 0)
  dead = nil; short = 2                        -- all alive, but Barusa never found element A
  local lacking = run("barusa-short-of-a")
  print(string.format("RESULT four alive: %s; Toby dead: %s; Barusa without A: %s",
    four and "cast" or "not cast", three and "cast" or "not cast", lacking and "cast" or "not cast"))
end
