# King's Knight (USA): findings

Everything here comes from reading the ROM statically and from the instruction booklet.
**None of it has been run in an emulator yet.** Items under "To test" are the ones a design
depends on.

## The ROM

| | |
|---|---|
| File | `King's Knight (USA).nes` (git-ignored, never commit it) |
| Size | 65,552 bytes: 16-byte iNES header, 32 KB PRG, 32 KB CHR |
| Mapper | 3 (CNROM), no battery |
| SHA-1 | `b43816495eb567d88fb2f25cdd9950384fa5c905` |
| CRC32 | `d8abbfd8` |
| Vectors | NMI `$BEB3`, reset `$8E52`, IRQ `$0000` |

Free space is tight. The only real gap is 159 bytes at `$FF5B-$FFF9`. The runs at `$FED5` (`$FF`)
and `$DBE2` look empty but are map and placement data. The patch uses all of the gap, plus 20 bytes
freed at `$8854`, and fits with nothing to spare.

## Heroes and elements

Records of 7 bytes at `$05EA`, one per hero, in the order Ray Jack, Kaliva, Barusa, Toby
(`$9531` copies one to `$99-$9F`, `$9542` copies it back):

| Offset | Zero page | Meaning |
|---|---|---|
| +0 | `$99` | Dead flag |
| +1 | `$9A` | Life (12 at most) |
| +2 to +5 | `$9B-$9E` | Weapon, shield, speed, jump |
| +6 | `$9F` | Elements found in that hero's stage: A `$01`, B `$02`, C `$04`, D `$08` |

So the elements live at `$05F0`, `$05F7`, `$05FE` and `$0605`. There are 16 in all: each of the
four stages holds one each of A, B, C and D. `$9CF9` sets the bit on pickup.

## Spells (`$828E-$82DF`)

Stage 5 has four windows, from the table at `$835F` (start, end, spell number; compared with a
value worked out from the scroll in `$8329`):

| Window | Spell | Leader needed | Element | Booklet's description |
|---|---|---|---|---|
| `$1E-$2D` | 1 | Kaliva | A | Defeat enemies in the water |
| `$4B-$59` | 2 | Toby | B | Destroy monoliths |
| `$5C-$87` | 3 | Barusa | C | Change into a dragon |
| `$BE-$CE` | 4 | Ray Jack | D | Change into a winged horse |

Pressing B casts only if all of these hold, and otherwise the routine returns with no sound or
message:

- the party count `$8D` is 4, so all four heroes are alive;
- no spell is active (`$DA` is 0);
- the scroll is inside a window (`$D8` set);
- the leader `$89` is the hero the window wants (`$836B`);
- **all four** heroes' element bytes have that spell's bit.

## Stage 5 party (`$8964-$89FC`)

Living heroes join the party. Life is pooled and divided among them. Weapon, shield, speed and
jump each become the **lowest** value among the party (`$89DA-$89E5`).

## Continue Mode

The booklet (pages 5, 12, 13) describes it: Reset, Select at the title screen, pick heroes with A,
Start, and those heroes' stages are played again.

In the code: reset keeps RAM when the signature at `$078D` is intact (`$8E6C`). A cold start sets
`$0520` to 1, and entering stage 5 clears it (`$8969`). Select at the title screen opens the
hero screen only when `$0520` is 0 (`$86B9-$87BB`), so the mode unlocks once stage 5 has been
reached. The hero screen shows each hero's elements as asterisks in the order A to D (`$8A05`)
and level as the sum of the four stats (`$8A26`). Nothing in the game itself mentions any of this.

### Tested in Mesen (`tools/scenarios/continue.lua`)

The stage clear and the death were forced (the clear by poking `$1B`, `$1C`, `$1D` and `$76`, the
death by jumping to the game's own `$9667`), and the records were poked to known values. The rest
is the game's own code.

- Before stage 5 has been reached, Select at the title screen does nothing. After it, Reset and
  Select open the hero screen, and all four records survive the Reset.
- The hero screen shows the asterisks and `DEAD` as the booklet says.
- Replaying a stage **starts that hero from nothing**: life 12, every stat back to its starting
  value and elements 0 (`$B1D7`).
- Clearing the replay revives a dead hero, and the record becomes what that run collected. Barusa
  went from dead with elements `F` to alive with `4`, having picked up only C, and from level 18
  to level 1.
- Dying in the replay marks the hero dead and leaves the record as that run left it. Kaliva went
  from elements `5` to dead with `0`.
- Heroes not chosen are untouched.

The booklet says you risk losing a hero's items "if you do not successfully complete the stage".
In fact they are replaced even if you do.

## Items available (`tools/items.py`)

Counted from the ROM, by position, not by playing. Items come from the placement tables and from
the map's own tiles, in the stage and in its cave. Each hero starts with one free point (`$B2BB`:
speed for Ray Jack and Toby, jump for Kaliva, shield for Barusa), and the caps are weapon 3,
shield 3, speed 7, jump 7, so level 20 at most.

All four heroes can reach exactly level 20 and no more: every stat item in the stage and its cave
is needed, with none to spare. All 16 elements exist. In every case element B is in the hero's
cave, and A, C and D are in the stage itself, except Toby's D.

### Toby's element D

Tested in Mesen (`tools/scenarios/toby_d.lua`), with a `?` tile placed under Toby in column 8 and
deaths switched off; the rest was the game's own code, and holding Up collected D.

The `?` in his stage is at row 117, column 8, with life-downs on three sides of it (rows 116 and
117, columns 7 to 9). Taking it (`$9D10`, `$81F0-$8267`) locks Toby, carries him forward until the
map row counter `$A3` reaches `$87`, stops the scroll, and lays a column of land over the water
from the table at `$8268`: five life-ups and element D. Walking up it collects them all.

Holding Select on entering Toby's cave loads a different cave (`$8C44`), with the same B and
weapon and 11 life-ups instead of 3.

## To test

- Can each spell window be passed without its spell, and what happens if not? A ride through
  stage 5 with deaths switched off (`tools/scenarios/stage5_survey.lua`, 9,000 frames, as far as
  the third window) cannot answer this: it needs a run where the party can die.
- Does a hero dying during stage 5 lower `$8D` and so rule out every later spell?

## The patch (`src/patch.asm`, built by `tools/build.py`)

Stays on CNROM. `tools/scenarios/flow.lua` plays the whole flow with forced stage clears and
deaths. `tools/scenarios/regress.lua` compares work RAM frame by frame with the original over the
title, the attract demo and 6,000 frames of a first stage under scripted input. They agree except
for scratch bytes on nine frames, in three groups of three, each back in step straight afterwards
(the map loader's temporaries, caught at a different point in their work).

Mesen gives an unknown ROM no controller when its port is set to none, so `tools/run.py` asks for
one on the command line.

## Slowdown (`tools/scenarios/perf_survey.lua`)

The main loop sets `$19` at `$BB36` and waits for the NMI to clear it. The NMI scrolls the map and
reads the pad every frame regardless, so when the loop runs long the screen keeps scrolling at full
speed while the heroes, enemies and shots slow down. A dropped frame is an NMI that finds `$19`
still 0.

Survey: each stage and cave ridden by a bot that can't die, tapping A as fast as the game takes it
(it fires only on a new press) and weaving left and right, once with a starting hero and once with
every stat at its cap. Counted per second of play.

- Stages 1 to 4 and all four caves: next to nothing (6 frames a stage, at the start and the end).
  The caves were never finished: the bot can't kill the dragon, so it sat there for the full eight
  minutes, still with no dropped frames.
- Stage 5: 418 of 28,797 frames (1.5%) with the starting party, 120 (0.4%) with the strong one.
  Nearly all of it falls between map rows 107 and 128, the grey boulder maze, where the starting
  party lost up to half its frames for about 30 seconds.

A bot that can't die and weaves on a timer is not a player, so busier moments than these may exist.
