# RHDN texts: drafts

Three texts for the release: the hack page's description, the news post, and the Personal
Projects forum post. The screenshots for each are listed at the end.

The drafts here are Markdown. `tools/bbcode.py` writes each one out ready to paste, in the site's
BBCode with one line to a paragraph, as `hack-page.bbcode.txt`, `news.bbcode.txt` and
`forum-post.bbcode.txt` in `build/release/`. Run it again after any change to the drafts.

## The file and the form

The file to upload is `build/release/kings-knight-improvement-v1.0.zip`, which holds the BPS
patch and `readme.txt`. It's made from `build/kings-knight-improved.bps` and
`docs/release/readme.txt`.

For the hack page's form:

- **Title:** King's Knight Improvement Patch
- **Game and platform:** King's Knight, NES
- **Category:** Improvement
- **Version:** 1.0
- **Release date:** 2026-12-26
- **What was modified:** graphics (the title's font and crown, the element letters), text, and
  game play
- **Patching information:** apply to the US ROM with its 16-byte iNES header. The patched ROM is
  MMC3 (mapper 4) with battery-backed memory.
- **Source:** https://github.com/satelliteoflove/kings-knight-improvement

ROM information, in the form the site asks for. "File" is the ROM with its header, which is what
the patch applies to, and "ROM" is the same data without the header:

```
King's Knight (USA).nes
File SHA-1: B43816495EB567D88FB2F25CDD9950384FA5C905
File CRC32: D8ABBFD8
ROM SHA-1: FB4DA8C4F212D4ED2C7552681B7105C9691EC6E1
ROM CRC32: 01B4CA89
```

## Hack page description

King's Knight is one of Square's earliest games, a vertically scrolling shooter in which four
heroes each clear a stage of their own and then join up for the last one. It's a hard game, and
it explains very little. The last stage has four spells. Each one needs an element from every
hero's stage, so there are 16 elements to find in all, and a spell also only works while all four
heroes are alive. That's a tall order, and nothing in the game tells the player any of this. If
something's missing, and it probably is, the player finds out in the last stage when a spell
doesn't work (probably dying to the scrolling screen, stuck at the solid wall), with no hint as
to why.

The game does have a way to go back and replay a hero's stage, but it's only described in the
manual (Reset, then Select at the title screen), and a replay starts that hero over from nothing,
so going back could leave them weaker than before.

This patch makes the buildup to the last stage less frustrating without changing how the stages
play. It warns the player before they go into the last stage without what they need, and makes it
a lot less painful to go back and get it. Plus, a hero who replays their stage builds on their
prior progress instead of losing it. It's also for anyone playing without the manual, which these
days is most people, so the basics the manual covered are now in the game and the heroes are
saved to the cartridge. The intention of this patch is to make the game more fair while changing
as little as possible.

The patch was made with Claude, Anthropic's AI model, which did the reverse engineering and wrote
the code and the testing tools under the author's direction.

What it changes:

- A title menu. The title screen now has NEW GAME and HOW TO PLAY, and CONTINUE once all four
  heroes have played their stages.
- Instructions in the game. HOW TO PLAY is five short pages covering what the items do, the
  hidden cave and the sphere (the "?" in the manual), the elements, how the heroes fight as a
  team in the last stage, and each hero's spell. The pages say about as much as the manual did,
  and don't say where anything is hidden. Every line on them was checked against the game's code
  and tested in an emulator.
- Battery saves. The heroes are saved when the fourth hero's stage ends, and again after every
  replayed stage. In the original they only lasted until the power went off. CONTINUE opens the
  hero screen, and NEW GAME asks before it erases saved heroes.
- A warning before the last stage. Reaching the last stage with a hero dead or an element
  missing brings up the hero screen instead. The player presses A on the heroes they want to
  replay, and then Start. Pressing Start without picking anyone goes on to the last stage as
  before.
- Replays build on what a hero already has. A replayed hero keeps the stats and elements they
  already had and starts with full life. Anything new they find adds to it. A hero who dies
  during a replay stays dead until they clear their stage, but doesn't lose anything.
- Elements shown as letters. The hero screen, and the screen at the end of each stage, show the
  elements a hero has found as letters (A, B, C, D) instead of asterisks, so it's easy to see
  which ones are missing.
- Hints on the hero screen. "ALL NEED A B C D" means every hero needs all four elements, "B IS IN
  THE CAVE" means each hero's element B is in the hidden cave in their stage, and "TOBY'S D VIA
  ORB IN ARROWS" points to the one element that only shows up after another item is taken. It
  also says "A REPLAY START GO": A picks heroes to replay, and Start goes.
- A dead hero can be replayed even if all four heroes are dead. The original sent the player back
  to the title screen.
- A count of games won. Beating the game puts a small crown on the title screen with the number
  of wins under it. A win also retires the heroes that did it, so the next game starts fresh.

Importantly, how the stages play isn't changed, and the patch doesn't make them any easier.
Getting crushed at the bottom of the screen, the Life Downs, items hidden under terrain that has
to be shot, and the last stage using the weakest stats in the party all stay as they were. Those
were design decisions from a time when hard and often opaque games were the norm, and after
consideration it was decided to leave them alone. Where the elements are hidden is also left for
the player to find, beyond the hints above. A new game starts every hero from nothing, as before.

The menu, the instruction pages and the saving wouldn't fit on the original cartridge. It's a
CNROM board, which has no save memory, and its 32 KB of program had only 159 bytes left unused.
So the patch converts the game to MMC3 (mapper 4) with battery-backed memory. The original
program sits where it always was, with 194 of its bytes changed, and the new code and graphics
go in banks added beside it, which makes the patched ROM twice the size of the original. None of
this matters in an emulator, but a real cartridge would need an MMC3 board with save RAM.

Tested in Mesen 2 and in RetroArch with the Mesen core. The author played an earlier build
through to the ending, from before the title menu, the saving and the HOW TO PLAY pages were
added. Those were tested with scripted runs. It hasn't been tried on a real NES or a flash
cartridge. The source and notes are at https://github.com/satelliteoflove/kings-knight-improvement

## News post

King's Knight is a hard game, and like a lot of games from its time it doesn't tell you much of
what you need to know. The last stage has four spells, each one needs an element from every
hero's stage (16 in all), and a spell only works while all four heroes are alive. That's a tall
order, and all of it was left to the manual. If something's missing, you find out in the last
stage when a spell doesn't work, with no hint as to why. The King's Knight Improvement Patch
attempts to make the buildup to the last stage less frustrating, and leaves the stages
themselves alone.

The main change comes when you reach the last stage. If a hero is dead or an element is
missing, the hero screen comes up instead. It shows the elements each hero has found as letters
(A, B, C, D), along with a few short hints. From there you can pick heroes to go back and replay,
or press Start and go on anyway. In the original, replaying a stage was only described in the
manual (Reset, then Select at the title screen), and it started that hero over from nothing. Now
a replayed hero keeps the stats and elements they already had, and anything new they find adds to
it.

The patch is also meant to make the game playable for anyone who doesn't have a copy of the
manual to read, which these days is most people. The title screen now has a menu with NEW GAME,
HOW TO PLAY and CONTINUE. HOW TO PLAY opens five short pages that cover what the manual did: what
each item does, the hidden cave and the sphere, the elements and what a spell needs before it
will work, how the heroes fight as a team in the last stage, and each hero's spell. The pages say
about as much as the manual did, so where things are hidden is still yours to find.

The heroes are saved to battery as well. In the original they only lasted until the power went
off, so the whole game had to be played in one sitting. Now they're saved when the fourth hero's
stage ends and again after every replay, and CONTINUE on the title menu takes you back to them.

None of that would fit on the original cartridge, so the biggest change under the hood is that
the game moves to a different board. The original is on CNROM, which has no save memory, and its
32 KB of program had only 159 bytes left unused. The warning and the replays fit in that space
with nothing to spare, which left no room for a menu or instruction pages, and nowhere to save
the heroes. The patch converts the game to MMC3 (mapper 4) with battery-backed memory, which
provides both. The original program sits where it always was, with 194 of its bytes changed, and
the new code and graphics go in banks added beside it, which makes the ROM twice the size of the
original. None of this matters in an emulator, but a real cartridge would need an MMC3 board with
save RAM.

What hasn't changed is how the game plays. Getting crushed at the bottom of the screen, the Life
Downs and the items hidden under terrain are all still there, so it's still the same (sometimes
brutally) difficult game.

The patch was made with Claude, Anthropic's AI model, which did the reverse engineering and wrote
the code and the testing tools under the author's direction. The author played an earlier build
through to the ending, and the title menu, the saving and the HOW TO PLAY pages, which came after
that, were tested with scripted runs. It's been tested in Mesen 2 and in RetroArch with the Mesen
core, but not yet on a real console. The source and notes are on GitHub:
https://github.com/satelliteoflove/kings-knight-improvement

## Personal Projects forum post

**King's Knight Improvement Patch**

I've just released a patch for King's Knight on the NES, and I wanted to say a bit about why I
made it. The short version is that I wanted to fix the biggest frustrations I had with a game I
could never finish as a kid.

I'd get to the last stage and die there, with no idea why. It turns out the last stage needs
four spells, each one needs an element from every hero's stage (16 in all), and the spells only
work with all four heroes alive. That's a tall order, and the game never tells you *any* of it.
There's a way to go back and replay a hero's stage, but it's only in the manual, and it starts
that hero over from nothing.

I want to be up front that I built this with Claude, Anthropic's AI model. It did the reverse
engineering and wrote the code and the testing tools, working under my direction, and I set the
goals and made final decisions as needed.

So here's what the patch does about it. When you reach the last stage with a hero dead or an
element missing, it brings up the hero screen, shows you which elements each hero has, and lets
you pick heroes to go back and replay. A replayed hero keeps everything they'd already earned.
Honestly, if I'd had that when I was a kid, I'd have been so much happier with this game.

It also grew a little past that. Most people who try this game now won't have the manual, so
there's a HOW TO PLAY option on the title screen with a few pages on what the items do and how
the spells work. It says about what the manual said and no more...where things are hidden is
still yours to find. The heroes are saved to battery now as well, so you don't lose them when
you turn the game off, and there's a little crown on the title screen that counts your wins.

I left the rest alone. Getting crushed by the scrolling, the Life Downs and the items hidden all
over the place are still there; those were design decisions from back when brutally difficult
(and often opaque) games were the norm, and I didn't want to change how the game actually plays.
The intention was to make the game more fair while changing as little as possible.

One technical thing worth mentioning is that the saving and the extra pages didn't fit on the
original board (CNROM), so the game moves to MMC3 with a battery and the ROM is twice the size.
That doesn't matter in an emulator, but I think it's worth knowing if you're planning to put it
on real hardware.

I played an earlier build through to the ending and beat the dragon, though I should say I did
it with a test build that had infinite health, since I was there to test the patch. The menu, the
saving and the HOW TO PLAY pages came after that, and those have been tested with scripted runs.

It's been tested in RetroArch with the Mesen core and in Mesen 2. I haven't been able to try it
on real hardware, so if anyone runs it on a console or a flash cart, I'd really like to hear how
it goes. The source and notes are on GitHub:
https://github.com/satelliteoflove/kings-knight-improvement

If you run into anything odd, feel free to post here or open an issue there.

## Screenshots

Taken from the patched ROM at the NES's own 256 by 240, in `build/release/screenshots/` (kept out
of git, since they're the game's graphics). `tools/scenarios/rhdn_shots.lua` takes them again. The stage
clears in them are forced and the one win on the badge is set by the script.

1. `1-title.png`: the title screen with the menu, CONTINUE, and the crown showing one win.
2. `2-how-to-play.png`: the first HOW TO PLAY page, on the items.
3. `3-warning.png`: the hero screen that comes up on reaching the last stage, with the hints and
   three of the heroes missing elements.
4. `4-stage-clear.png`: the end of Ray Jack's stage, with the elements he found (A and C) shown
   as letters.
5. `5-rayjack-stage.png`: Ray Jack's stage.
6. `6-spells.png`: the last HOW TO PLAY page, on the spells.

Suggested use:

- **Hack page:** 1, then 3, 2, 4 and 5.
- **News post:** 3.
- **Forum post:** 3 and 2.
