-- What Continue Mode really does to a hero's record.
--
-- Skips the four stages by clearing the "play this hero" flags, so the game goes straight to
-- stage 5 and unlocks the mode. Gives the heroes known records, presses Reset, opens the hero
-- screen with Select, and replays Barusa's stage (he is marked dead) twice: once cleared, having
-- found only element C, and once dying there.

local NAMES = {"RayJack", "Kaliva", "Barusa", "Toby"}
local REC = 0x05EA

local function records(label)
  print("-- " .. label)
  for i = 0, 3 do
    local b = REC + i * 7
    print(string.format("  %-8s dead=%d life=%2d wpn=%d shd=%d spd=%d jmp=%d elements=%X",
      NAMES[i + 1], peek(b), peek(b + 1), peek(b + 2), peek(b + 3), peek(b + 4), peek(b + 5),
      peek(b + 6)))
  end
end

local function live(label)
  print(string.format("-- %s: stage index=%d dead=%d life=%d wpn=%d shd=%d spd=%d jmp=%d elements=%X",
    label, peek(0xA0), peek(0x99), peek(0x9A), peek(0x9B), peek(0x9C), peek(0x9D), peek(0x9E),
    peek(0x9F)))
end

local skip_stages, die_now = false, false

function scenario()
  at(0x86E8, function()                       -- Start was accepted on the title screen
    if skip_stages then
      for a = 0x5F, 0x62 do poke(a, 0) end
    end
  end)
  at(0x965C, function()                       -- in the hero's per-frame update: the crush test
    if die_now then die_now = false; jump(0x9667) end
  end)

  wait(120)
  print(string.format("cold start: continue locked flag $0520=%d", peek(0x520)))
  shot("01-title")

  -- Select must do nothing yet.
  press("select")
  wait(30)
  shot("02-select-before-stage5")

  skip_stages = true
  press("start")
  wait_until(function() return peek(0xA0) == 4 and peek(0x63) == 1 end, 1200)
  skip_stages = false
  wait(120)
  print(string.format("in stage 5: $0520=%d party=%d", peek(0x520), peek(0x8D)))
  shot("03-stage5")

  -- Known records. Barusa has every element but is dead.
  local function set(i, dead, life, wpn, shd, spd, jmp, el)
    local b = REC + i * 7
    for k, v in ipairs{dead, life, wpn, shd, spd, jmp, el} do poke(b + k - 1, v) end
  end
  set(0, 0, 10, 3, 2, 4, 5, 0xF)
  set(1, 0,  9, 2, 2, 3, 3, 0x5)
  set(2, 1,  0, 3, 3, 6, 6, 0xF)
  set(3, 0,  8, 1, 1, 2, 2, 0x3)
  records("before Reset")

  reset()
  wait(120)
  print(string.format("after Reset: $0520=%d", peek(0x520)))
  press("select")
  wait(60)
  records("hero screen")
  shot("04-hero-screen")

  press("down"); press("down"); press("a")
  wait(10)
  shot("05-barusa-chosen")
  press("start")
  wait_until(function() return peek(0xA0) == 2 and peek(0x63) == 0 and peek(0x1B) == 0 end, 1200)
  wait(180)
  live("replay 1 under way, before anything is picked up")
  shot("06-replay1")

  -- Finish the stage having found only element C.
  poke(0x9F, peek(0x9F) | 0x4)
  poke(0x1B, 1); poke(0x1C, 0); poke(0x1D, 0); poke(0x76, 0xF1)
  wait_until(function() return peek(0xA0) == 4 and peek(0x63) == 1 end, 1800)
  wait(60)
  records("replay 1 cleared with element C only")

  reset()
  wait(120)
  press("select")
  wait(60)
  shot("07-hero-screen-2")
  press("down"); press("a")                   -- Kaliva this time, who has A and C
  press("start")
  wait_until(function() return peek(0xA0) == 1 and peek(0x63) == 0 and peek(0x1B) == 0 end, 1200)
  wait(180)
  live("replay 2 under way")
  die_now = true
  wait_until(function() return peek(0xA0) == 4 or peek(0x520) == 1 end, 1800)
  wait(60)
  records("replay 2 ended by dying")
  shot("08-after-death")
end
