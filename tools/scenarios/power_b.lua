-- Power-off, second half: a new emulator process, starting from the save power_a.lua left.

function scenario()
  wait(150)
  shot("power-on-with-save")
  local el = { peek(0x05F0), peek(0x05F7), peek(0x05FE), peek(0x0605) }
  print(string.format("layout %d, lock %d, elements %X %X %X %X", peek(0x0160), peek(0x0520), el[1], el[2], el[3], el[4]))
  if peek(0x0160) ~= 0 then fail("CONTINUE is not on the menu") end
  if not (el[1] == 0xF and el[2] == 0x5 and el[3] == 0xF and el[4] == 0x7) then fail("the heroes are not the saved ones") end
  press("start"); wait(120)
  shot("continue-after-power-off")
  print("CONTINUE came back after power-off, with the saved heroes")
end
