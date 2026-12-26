-- What Weapon, Shield, Speed and Jump do in play. Run on either ROM.
--
--   tools/run.py tools/scenarios/stats.lua --out build/stats --timeout 900
--
-- Ray Jack's stage is played with each stat poked to each of its values, and the game's own code
-- is watched as it runs. Nobody can die ($9667 is skipped).
--
--   Speed   How far he walks in 32 frames at top speed.
--   Jump    How many frames he pushes on an obstacle before he hops it ($7B counts down).
--   Shield  How much life one hit takes ($A145).
--   Weapon  How many shots are in the air at once, how many squares of ground one shot breaks
--           before it stops ($910D), and what one shot adds to an enemy's damage ($AE02).

local loaded = nil
local WPN, SHD, SPD, JMP, LIFE = 0x9B, 0x9C, 0x9D, 0x9E, 0x9A

local function start_stage()
  reset(); wait(120)
  poke(0xA0, 0); poke(0x63, 0)
  loaded = nil
  press("start")
  wait_until(function() return loaded == 0 and peek(0x1B) == 0 end, 1800)
  wait(120)
end

local function set(a, v) return function() poke(a, v) end end

-- ---------------------------------------------------------------- speed
-- He walks back and forth. A run of 16 frames counts only if he was walking right at one steady
-- speed for all of it and not hopping ($7C), so that ground in the way does not spoil it. The
-- speed is the game's own, $70 (pixels) and $71 (256ths of one) a frame.
local function speed()
  print("== Speed: his speed walking right, and pixels covered in 16 frames")
  start_stage()
  local out = {}
  for s = 0, 7 do
    local top, best = 0, 0
    local run, x0, v0 = 0, 0, 0
    for f = 1, 900 do
      poke(SPD, s); poke(LIFE, 12)
      hold{(f // 70) % 2 == 0 and "left" or "right"}
      wait(1)
      local v = peek(0x70) * 256 + peek(0x71)
      if v < 0x8000 and v > 0 and peek(0x7C) == 0 and v == v0 then
        if run == 0 then x0 = peek(0x74) end
        run = run + 1
        if run == 17 then
          if v > top then top = v end
          local d = peek(0x74) - x0
          if d > best then best = d end
          run = 0
        end
      else
        run = 0
      end
      v0 = v
    end
    hold{}
    out[#out + 1] = string.format("%d: %d.%02X, %d px", s, top >> 8, top & 0xFF, best)
  end
  for _, line in ipairs(out) do print("RESULT speed  " .. line) end
end

-- ---------------------------------------------------------------- jump
local pushes, hops = 0, {}
local jump_now = 0
local function jump_test()
  print("== Jump: frames of pushing before a hop")
  local out = {}
  for _, j in ipairs{0, 1, 2, 3, 4, 5, 6, 7} do
    start_stage()
    jump_now = j; pushes = 0; hops = {}
    for f = 1, 5000 do
      poke(JMP, j); poke(LIFE, 12)
      hold{"up", (f // 120) % 2 == 0 and "left" or "right"}
      wait(1)
      if #hops >= 3 then break end
    end
    hold{}
    table.sort(hops)
    out[#out + 1] = string.format("%d:%s", j, #hops > 0 and tostring(hops[#hops]) or "none")
  end
  print("RESULT jump   " .. table.concat(out, "  "))
end

-- ---------------------------------------------------------------- shield
-- He stands in the way and never fires. Each hit is measured inside the game's own routine: his
-- life as it starts ($A15A) and as it ends ($A170).
local hit_from, lost = nil, nil
local function shield()
  print("== Shield: life lost to one hit")
  start_stage()
  local out = {}
  for s = 0, 3 do
    for _ = 1, 30 do poke(SHD, s); poke(LIFE, 12); wait(1) end
    lost = nil
    for f = 1, 6000 do
      poke(SHD, s); poke(LIFE, 12)
      hold{(f // 90) % 2 == 0 and "left" or "right"}
      wait(1)
      if lost then break end
    end
    out[#out + 1] = string.format("%d:%s", s, lost and tostring(lost) or "no hit")
  end
  hold{}
  print("RESULT shield " .. table.concat(out, "  "))
end

-- ---------------------------------------------------------------- weapon
local breaks, most_breaks, damage, slipped = {[0] = 0, [3] = 0}, 0, {}, 0
local function weapon()
  print("== Weapon: shots in the air, ground broken by one shot, damage to an enemy")
  local out = {}
  for w = 0, 3 do
    start_stage()
    most_breaks = 0; damage = {}; slipped = 0
    local most_shots = 0
    for f = 1, 3600 do
      poke(WPN, w); poke(LIFE, 12)
      local n = (peek(0x66) < 0xF8 and 1 or 0) + (peek(0x69) < 0xF8 and 1 or 0)
      if n > most_shots then most_shots = n end
      hold{(f // 90) % 2 == 0 and "left" or "right", (f % 6 < 3) and "a" or nil}
      wait(1)
    end
    hold{}
    local d = {}
    for k in pairs(damage) do d[#d + 1] = k end
    table.sort(d)
    out[#out + 1] = string.format("%d: shots %d, ground %d, damage %s (%d breaks by a slipped shot)", w,
      most_shots, most_breaks, #d > 0 and table.concat(d, "/") or "none seen", slipped)
  end
  for _, line in ipairs(out) do print("RESULT weapon " .. line) end
end

function scenario()
  at(0xB1E9, function() loaded = peek(0xA0) end)
  at(0x9667, function() jump(0x967A) end)
  at(0x86E8, function() for i = 0, 3 do poke(0x5F + i, i == 0 and 1 or 0) end end)

  -- jump: every frame of pushing, and the hop
  at(0x9B42, function() pushes = pushes + 1 end)
  at(0x9BB2, function() pushes = pushes + 1 end)
  at(0x9BF1, function() pushes = 0 end)        -- the countdown starts over
  at(0x9B49, function() hops[#hops + 1] = pushes end)
  at(0x9BB9, function() hops[#hops + 1] = pushes end)
  -- shield: a hit lands
  at(0xA15A, function() hit_from = peek(LIFE) end)
  at(0xA170, function() lost = hit_from - peek(LIFE) end)
  -- weapon: a shot breaks a square; a shot leaves the screen or stops; a shot hurts an enemy
  -- (X is which of his two shots: 0 or 3)
  at(0x8F3D, function() breaks[emu.getState()["cpu.x"]] = 0 end)
  at(0x910D, function()
    local x = emu.getState()["cpu.x"]
    -- $68,X is how many more squares the shot may break. The game has a slip: when his second
    -- shot hits an enemy, $AE4F ends "shot 2", and that stores $FF in the first shot's count
    -- ($68) where it meant the second shot's place ($69). A first shot in the air at that
    -- moment then breaks all it meets. Those are counted apart.
    if peek(0x68 + x) > 3 then slipped = slipped + 1 return end
    breaks[x] = (breaks[x] or 0) + 1
    if breaks[x] > most_breaks then most_breaks = breaks[x] end
  end)
  at(0xAE04, function()
    local s = emu.getState()
    local before = peek(0x06B6 + s["cpu.y"])
    damage[tostring(s["cpu.a"] - before)] = true
  end)

  speed()
  shield()
  jump_test()
  weapon()
end
