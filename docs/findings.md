# King's Knight (USA): findings

This started as notes from reading the ROM and the instruction booklet. Much of it has since been
tested in an emulator, and each section says where: the tests are the scripts in
`tools/scenarios/`. Items under "To test" are the ones still open.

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

- the party count `$8D` is 4, so all four heroes were alive as stage 5 began;
- no spell is active (`$DA` is 0);
- the scroll is inside a window (`$D8` set);
- the leader `$89` is the hero the window wants (`$836B`);
- **all four** heroes' element bytes have that spell's bit.

### A dead hero rules out every spell

`$8D` is only written in three places: cleared and then counted up, one for each hero not marked
dead, as the party forms (`$896C`, `$89CB`), and set to 4 by the attract demo (`$8078`). The other
references are reads, or data bytes that only look like writes. Nothing lowers it during stage 5,
and the death routine at `$9667` only sets the dead flag. The original goes on into stage 5 with
one to three heroes alive (`$8C18` calls `$8964` directly, and `$8983` only goes to the title when
nobody is alive), so a party that enters with a hero dead has no spells for the whole stage.

Tested on the original ROM (`tools/scenarios/spell_party.lua`): every hero given all four
elements, Kaliva swapped to the front of the party list at her window, B pressed. With all four
alive the spell was cast (`$DA` became 1). With Toby dead, nothing happened.

Tested since, in the same script's first run, which goes on through the whole stage:

- B before the first window, with Kaliva leading: nothing.
- B in Kaliva's window with Toby leading: nothing. With Kaliva leading: cast.
- B after that window has passed, with Kaliva leading: nothing. A spell stays on (`$DA`) until
  its window ends (`$82E7`), and the windows come one after another, so each spell works once
  and only in its own stretch of the stage.
- Spells 2, 3 and 4 were cast in their windows with Toby, Barusa and Ray Jack leading. In the
  pictures (`build/spell/`) spell 3 shows a dragon and spell 4 a winged horse.

### Kaliva's spell, watched

Tested on the original ROM (`tools/scenarios/kaliva_spell.lua`, pictures in `build/kaliva/`).
Her window is the stretch where the party crosses brick islands in a dark red liquid with pink
flecks (background palette 3 is `0F 35 07 05`; Toby's water is blue). Green creatures rise out of
the liquid and fire blue rings. The window lasted 1,305 frames standing still, and up to eight of
the creatures (enemy type `$1E` in the slots at `$067F`) were alive at a time.

Casting clears every live enemy slot at once (`$82F9`), the screen flashes, and the four heroes
turn into fireballs for 80 frames (`$93` = `$50`). The same creatures were back 80 frames after
the cast. Nothing else reads spell 1 afterwards: the other reads of `$DA` test for 2, 3 or 4. A
second B in the same window, with the creatures back, did nothing. So the spell is a one-time
clearing of the screen in that stretch, and the liquid's color looks more like lava than water.
The booklet calls it water; the game never names it.

What each spell does, from the code at `$82F2`: spell 1 kills every enemy on the screen at the
moment it is cast; spell 2 runs the routine the sphere uses in Ray Jack's stage (`$8151`); spells
3 and 4 change the party's picture, and `$A145` lets nothing hurt it while `$DA` is 3 or more.
Only the first of those has been read closely.

## The last stage's arrows

Items 23 to 26, at `$9D41-$9D66`. An arrow sets how many turns to make (`$95`), which way (`$96`)
and a count of frames between turns (`$97`, 24 frames). `$934E` then turns the party list
(`$89` on, the leader first) one place for each turn.

| Item | Picture (tiles of bank 2) | What it does |
|---|---|---|
| 25 | Bent to the right, `$A8-$AB` | One turn: the last hero in the list becomes the leader. |
| 26 | Bent to the left, `$AC-$AF` | One turn the other way: the second hero becomes the leader. |
| 23, 24 | The two loops, `$A0-$A7` | One to three turns, picked by `$B164`, 23 the way of 25 and 24 the way of 26. |

On the screen the party is a diamond. The leader is at the top and the list runs clockwise from
there, so item 25 turns the diamond clockwise. Which picture is which item was matched by eye
against a screenshot and the map (items 25 at the two right-bent arrows, 26 at a left-bent one,
23 at a loop); which loop is 23 and which 24 was not.

Tested (`tools/scenarios/arrows.lua`): the game's pickup routine was made to see each arrow under
the party. Item 25 turned Toby, Barusa, Kaliva, Ray Jack into Ray Jack, Toby, Barusa, Kaliva, and
item 26 turned it back. Items 23 and 24 made 1, 2 or 3 turns each time, their own ways. In the
pictures Toby is at the top of the diamond before, and Ray Jack after. A party that walked onto a
real item 23 in play turned the same way.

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

## When the hero records change

Worked out from the code, for the battery save. Not yet run in an emulator.

- A hero's record is written in one place only: `$9542`, called from `$88E3`, when that hero's own
  stage ends. That happens on a clear (`$8BFC`) and on a death in the stage or in one of its caves
  (`$8C76`, `$8C84`). Both paths need the stage number `$A0` to be under 4.
- Stage 5 never writes a record. Its game over (`$8C8B`) and the ending (`$8CCC` on) both go to
  the title at `$8000` with the records as they were when the party formed.
- A new game does not clear the records. It only sets the play flags `$5F-$62`, and each hero's
  record is replaced when that hero's stage ends. A Reset partway through a new game therefore
  leaves a mix of new and old heroes.
- The Continue Mode lock `$0520` is set to 1 only on a cold start (`$8E9B`) and cleared only as the
  party forms (`$8969`). Nothing locks it again: not a new game, not the ending.
- The attract demo writes over the records (`$8056`, `$805B`). Before it does, `$80D4` copies all
  28 bytes to `$0606` and sets `$DE`. `$80E6` copies them back, and is called when a new game
  starts (`$86CC`) and when the hero screen opens (`$87BB`). So while `$DE` is set, `$05EA` holds
  the demo's heroes and `$0606` holds the real ones.

## What each item does (`$9C13-$9D6F`)

For the instruction pages. Read from the code, and since tested: see "The instruction pages"
below.

Picking an item up jumps through a table, high bytes at `$9C94` and low bytes at `$9CA7`, indexed
by the item's number less 1. The numbers are the ones `tools/items.py` uses.

| Item | Handler | What the code does |
|---|---|---|
| 1 Life Up | `$9CBA` | Life `$9A` goes up by 1, to 12 at most. |
| 2 Life Down | `$9CC9` | Life goes down by 1. At 0 the hero dies (`$9667`). |
| 3 Weapon | `$9CD6` | `$9B` goes up by 1, to 3 at most. |
| 4 Shield | `$9CE6` | `$9C` goes up by 1, to 3 at most. |
| 5 Speed | `$9CEA` | `$9D` goes up by 1, to 7 at most. |
| 6 Jump | `$9CF5` | `$9E` goes up by 1, to 7 at most. |
| 7 | `$9C39` | Nothing: the handler is a bare RTS. |
| 8 Sphere | `$9D10` | See below. |
| 9 Cave | `$9D29` | Removes itself and sets `$5E`, which sends the hero into the cave (`$8C27`). In stage 5 it only works once `$DD` is set. |
| 10-13 Elements A-D | `$9CF9` | Sets the element's bit in `$9F`. |

A square's value in the map holds the item's number in its top five bits and its cover in the low
three. An item can only be taken when the cover is 0 or 4 (`$9C4E-$9C56`). Numbers 15 to 22 are not
items and are skipped. Numbers 23 to 27 use handlers 15 to 19 (`$9D41`, `$9D45`, `$9D54`, `$9D58`,
`$9D69`), which set `$95-$98`. Numbers 23 to 26 are the last stage's arrows: see "The last stage's
arrows" below. Number 27 adds one to `$98` and does nothing to the party; what `$98` is for has
not been followed.

### The sphere (the manual's "?")

The item is a sphere with a curved line through it. The manual shows it with "?" where the other
items have a description. There are two in the game: one in Ray Jack's stage (row 104, column 2)
and one in Toby's (row 117, column 8). `tools/items.py` finds none in Kaliva's or Barusa's stage,
in stage 5 or in any cave.

Taking it sets `$D6` to `$28`. While `$D6` counts down, `$8112` swaps the background palette
between the stage's own and palette 7 every four frames, so the screen flashes for 40 frames. A
spell being cast sets the same timer (`$82DF`). The flash has not been looked at in a screenshot.

In Ray Jack's stage it also sets `$D4`, and nothing in his stage clears it. From then on, once the
flash is over, `$8147` goes through the on-screen map and raises every hidden stone: a square of
`$98` becomes `$A2` and then `$02`. Without it a hidden stone only rises when Ray Jack is close.

Tested on the original ROM (`tools/scenarios/rayjack_q.lua`): two rides through the stage, one
taking the sphere and one not. At map row `$75` the ride without it had 38 hidden stones on screen
and none raised. The ride with it, having taken the sphere two rows earlier, had none hidden and
38 raised, and it stayed that way to the end of the maze at row `$7D`.

In Toby's stage it removes itself and sets `$D4`, which leads to the land strip with five Life Ups
and element D (`$81F0-$8267`; tested earlier with `tools/scenarios/toby_d.lua`).

What the stats do in play is in the next section.

## What the stats do

Read from the code, then tested by `tools/scenarios/stats.lua`, which plays Ray Jack's stage with
each stat poked to each of its values and watches the game's own routines as they run.

**Life** (`$9A`) starts every stage at 12, its most, and shows as the bar at the top of the
screen: 48 pixels, 4 to a point (`$B54E`). Only two things take it away: a Life Down (1) and a hit
(`$A145`, below). Being crushed at the bottom of the screen kills outright.

**Shield** (`$9C`). A hit takes 4 less the Shield number (`$A15F-$A16E`), from an enemy's shot
(`$A13D`) or its touch (`$AE7B`) alike. Tested: one hit took 4, 3, 2 and 1 at Shield 0 to 3. So
from a full bar a hero stands 3 hits with no Shield and 12 with three.

**Weapon** (`$9B`). Three things, all tested:

- He has one shot in the air at Weapon 0 and two from 1 up (`$8F19-$8F2B`). Seen: 1, 2, 2, 2.
- A shot adds Weapon + 1 to what it hits. For an enemy (`$AE02`) that is counted against the
  enemy's toughness, 0 to 4 by its kind (`$A4AA`). Seen: 1, 2, 3 and 4. So at Weapon 3 one shot
  kills any of them. The same Weapon + 1 goes to the last stage's buildings (`$9070`, four times
  as much when the leader is the hero the building is weak to) and to two counters at `$844A` and
  `$849E`, which look like bosses and have not been followed.
- A shot stops at the first square of ground it breaks at Weapon 0 and 1, the second at 2 and the
  third at 3 (`$8FB8`, counted down at `$910D`). Seen: 1, 1, 2, 3.

  The game has a slip here. When his second shot hits an enemy, `$AE4F` ends "shot 2", and the
  routine at `$9111` takes that for an offset: it stores `$FF` at `$68`, the first shot's count
  of squares left, where it meant `$69`, the second shot's place on the screen. So the second
  shot is not stopped by the enemy, and a first shot in the air at that moment breaks every
  square it meets. The test counts those apart (6 to 15 squares in a minute of play).

**Speed** (`$9D`) sets his top walking speed, both across and up and down (`$976A`, table at
`$9827`). In pixels a frame, in 256ths: `0.D0`, `1.00`, `1.20`, `1.50`, `1.80`, `1.B0`, `1.E0`,
`2.10`. Tested: those speeds, and 13, 16, 18, 21, 24, 27, 30 and 33 pixels in 16 frames. Speed 7
is a little over two and a half times Speed 0.

**Jump** (`$9E`). A square of the map has a cover in its low three bits, and cover 3 is ground he
can jump: in Ray Jack's stage, the rock. Pushing against it counts `$7B` down each frame, and at
zero he jumps one square that way (`$9B42`, `$9BB2`). Jump sets how long the count is (`$9BF5`):
64, 55, 45, 37, 30, 23, 15 and 9 frames for Jump 0 to 7. Tested: exactly those. The count starts
over whenever he walks without pushing. Covers 1, 2 and 5 stop him and cannot be jumped (`$8EDE`).
What cover 3 looks like in the other three stages has not been looked at.

## The instruction pages

What each line on the HOW TO PLAY pages rests on. Nothing goes on a page without a test here.
"Counted" means counted from the ROM's map and item data by `tools/items.py`, not seen in play.

| Page | Line | Rests on |
|---|---|---|
| 1 | Each picture and its name | The pictures are the game's own, tiles `$00-$33`, and item n is always drawn from tiles 4(n-1) to 4(n-1)+3 (`$B8D9`). The names are the manual's. |
| 1 | Life Up: gives you more life | `items.lua`: 5 became 6, and 12 stayed 12. |
| 1 | Life Down: takes life away | `items.lua`: 5 became 4, and at 1 the hero died. |
| 1 | Jump: you jump faster | `stats.lua`: he jumped after 64 frames of pushing at Jump 0, down to 9 at Jump 7. |
| 1 | Speed: you move faster | `stats.lua`: 13 pixels in 16 frames at Speed 0, up to 33 at Speed 7. |
| 1 | Weapon: your shots are stronger | `stats.lua`: a shot did 1, 2, 3 and 4 to an enemy at Weapon 0 to 3. |
| 1 | Shield: hits do less damage | `stats.lua`: one hit took 4, 3, 2 and 1 life at Shield 0 to 3. |
| 2 | Hidden Cave: find special items in here | The manual's wording. Counted: every cave holds stat items, Life Ups and element B. `items.lua`: taking the entrance put Ray Jack in his cave. |
| 2 | Sphere: it reveals something hidden | `rayjack_q.lua`: it raised every hidden stone in his maze. `toby_d.lua`: it brought up the land with element D. |
| 3 | Every hero's stage has one of each element, 16 in all | Counted, with the cave and, for Toby's D, the land the sphere brings up. |
| 3 | A spell needs its element from all four heroes, and all four heroes alive | `spell_party.lua`: with every hero alive and holding every element the spell was cast. With Barusa short of element A, it was not. With Toby dead, it was not. |
| 4 | In the last stage the heroes fight as a team; the one in front is the leader | `arrows.lua` and its pictures: the first hero in the party list is the one at the top of the diamond. |
| 4 | Press B to cast the leader's spell | `spell_party.lua`: in Kaliva's window B did nothing with Toby leading and cast with Kaliva leading. |
| 4 | Arrows change the party formation | `arrows.lua`: each of the four arrows turned the party and put a different hero in front. The pictures are the stage's own tiles. |
| 5 | Kaliva and element A, Toby and B, Barusa and C, Ray Jack and D | `spell_party.lua`: each of the four spells was cast with that hero leading. The element each needs is from the table at `$9D0B`; only A was tested by taking one away. |
| 5 | What each spell does | The manual's words. Seen: a dragon for Barusa's and a winged horse for Ray Jack's. `kaliva_spell.lua`: Kaliva's destroyed every enemy on screen in her stretch. Toby's is read from the code, not watched. |
| 5 | Each spell works once, so use judiciously | The manual: "The spells must be used wisely as they can be used only once." `kaliva_spell.lua`: a second B in the same window did nothing. `spell_party.lua`: B did nothing before Kaliva's window and nothing after it. |

Chris set the wording of the arrows line on page 4 and the last line on page 5 on 2026-12-07. He
also decided to leave Kaliva's line in the manual's words ("Defeat enemies in water"), though the
liquid looks like lava: it is what the manual says, and it tells the player enough.

Chris asked on 2026-12-07 for the cave and the sphere to keep their mystery: the cave says what
the manual says, the sphere says only that it reveals something hidden, and the pages do not say
where either is. They also do not say that shooting uncovers hidden items, which a player finds
out at once (`cover.lua` shows it all the same: Ray Jack's sphere stayed covered, and could not
be taken, until it was shot).

Chris looked at a draft page of the stats' exact mechanics on 2026-12-07 and found it too much. The
item lines now say generally what an item does, as the manual does, and leave the numbers out:
the most a stat can reach, what a hit takes, how many shots are in the air. Those are in "What
the stats do" above for anyone who wants them.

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

## The patch (`src/patch.asm`, built by `tools/build.py`)

The game moves from CNROM to MMC3 with battery-backed memory; the layout is described at the top
of `src/patch.asm`. The tests, all in `tools/scenarios/` and run on the patched ROM:

- `menu.lua`: the title menu, the save (power off and on, one copy spoiled, both spoiled), a win
  being counted, the erase question, and the attract demo still starting.
- `flow.lua`: the warning before stage 5, replays, deaths in replays and new games, with forced
  stage clears and deaths.
- `howto.lua`: paging through the instruction pages and back out.
- `badge.lua`: pictures of the title at several win counts.
- `regress.lua`: compares work RAM frame by frame with the original over the title, the attract
  demo and 6,000 frames of a first stage under scripted input.

The last `regress.lua` run (2026-12-07, on the build with five instruction pages and the badge)
covered 8,028 frames. The two differ while the title menu is up, where the menu's code runs in
place of the original's title loop: scratch bytes `$00-$03`, and on the second visit to the title
the countdown in `$1C`, which stays one tick apart until it runs out some 480 frames into the
stage. Nothing else differed in that time. Through the whole attract demo they agree. In the
stage they agree except for scratch bytes on nine frames, in three groups of three, each back in
step straight afterwards (the map loader's temporaries, caught at a different point in their
work); the CNROM build showed the same nine.

`tools/run.py`'s `at()` hooks an address in the original program. On the patched ROM the new
code shares `$8000-$9FFF` with the original's first bank, so the hook checks which bank is
mapped before it counts.

Mesen gives an unknown ROM no controller when its port is set to none, so `tools/run.py` asks for
one on the command line.

## Slowdown (`tools/scenarios/perf_survey.lua`)

Looked into and found not worth pursuing: the game hardly slows down outside one stretch of stage 5.
The patch does nothing about slowdown. What the survey found is kept here for reference.

The main loop sets `$19` at `$BB36` and waits for the NMI to clear it. The NMI scrolls the map and
reads the pad every frame regardless, so when the loop runs long the screen keeps scrolling at full
speed while the heroes, enemies and shots slow down. A dropped frame is an NMI that finds `$19`
still 0.

Survey (2026-11-23, before the move to MMC3): each stage and cave ridden by a bot that can't die, tapping A as fast as the game takes it
(it fires only on a new press) and weaving left and right, once with a starting hero and once with
every stat at its cap. Counted per second of play.

- Stages 1 to 4 and all four caves: next to nothing (6 frames a stage, at the start and the end).
  The caves were never finished: the bot can't kill the dragon, so it sat there for the full eight
  minutes, still with no dropped frames.
- Stage 5: 418 of 28,797 frames (1.5%) with the starting party, 120 (0.4%) with the strong one.
  Nearly all of it falls between map rows 107 and 128, the grey boulder maze, where the starting
  party lost up to half its frames for about 30 seconds.

A bot that can't die and weaves on a timer is not a player, so busier moments than these may exist.

## Ideas considered and dropped

- A "retry?" option on the screen at the end of a hero's stage, offered if that hero was still
  missing an element. Dropped: the warning before stage 5, which lets you replay any hero, was
  judged to be enough.
