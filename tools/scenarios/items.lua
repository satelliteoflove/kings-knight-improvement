-- What picking up each of the six plain items, and the cave entrance, does. Run on either ROM.
--
--   tools/run.py tools/scenarios/items.lua --out build/items
--
-- In Ray Jack's stage, the game's own pickup routine ($9C13) is made to see a given item under
-- the hero: its look at the map is skipped and the item's map value (its number times 8, cover 0)
-- is put in A in its place. Everything after that is the game's code.

local loaded = nil
local give = nil
local fails = 0

local function check(what, ok)
  print((ok and "ok    " or "WRONG ") .. what)
  if not ok then fails = fails + 1 end
end

local function pick_up(item)
  give = item
  wait(3)
  if give then fail("the pickup routine did not run") end
end

function scenario()
  at(0xB1E9, function() loaded = peek(0xA0) end)
  at(0x9C13, function()
    if give then
      local s = emu.getState()
      s["cpu.a"] = give * 8; s["cpu.y"] = 0x80; s["cpu.pc"] = 0x9C18
      emu.setState(s)
      give = nil
    end
  end)
  wait(150)
  press("start")
  wait_until(function() return loaded == 0 and peek(0x1B) == 0 end, 1800)
  wait(120)

  poke(0x9A, 5); pick_up(1)
  check("Life Up: life 5 becomes 6", peek(0x9A) == 6)
  poke(0x9A, 12); pick_up(1)
  check("Life Up at 12 stays 12", peek(0x9A) == 12)
  poke(0x9A, 5); pick_up(2)
  check("Life Down: life 5 becomes 4", peek(0x9A) == 4)

  local stats = { {3, 0x9B, "Weapon", 3}, {4, 0x9C, "Shield", 3}, {5, 0x9D, "Speed", 7}, {6, 0x9E, "Jump", 7} }
  for _, st in ipairs(stats) do
    local item, addr, name, cap = st[1], st[2], st[3], st[4]
    poke(addr, 0); pick_up(item)
    check(name .. ": 0 becomes 1", peek(addr) == 1)
    poke(addr, cap - 1); pick_up(item)
    check(name .. ": " .. (cap - 1) .. " becomes " .. cap, peek(addr) == cap)
    pick_up(item)
    check(name .. " at " .. cap .. " stays " .. cap, peek(addr) == cap)
    -- and nothing else moved
  end

  loaded = nil
  pick_up(9)
  wait_until(function() return loaded ~= nil end, 1200)
  check("Hidden Cave: Ray Jack is in his cave (stage 5)", loaded == 5)
  wait(120)

  poke(0x9A, 1); poke(0x99, 0); pick_up(2)
  wait(2)
  check("Life Down at life 1: life 0 and the hero is dead", peek(0x9A) == 0 and peek(0x99) == 1)

  print(fails == 0 and "all checks passed" or (fails .. " checks failed"))
  if fails > 0 then fail("see above") end
end
