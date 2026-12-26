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
heroes each clear a stage of their own and then join up for the last one. The last stage has
four spells. Each one needs an element from every hero's stage, so there are 16 elements to find
in all, and a spell also only works while all four heroes are alive. The game never tells the
player any of this. A player who reaches the last stage with something missing only finds out
when a spell doesn't work, with no hint as to why. There is a way to go back and replay a hero's
stage, but it's only described in the manual (Reset, then Select at the title screen), and a
replay starts that hero over from nothing, so going back could leave them weaker than before.

This patch is for the player who doesn't have the manual. It puts the basics from the manual
into the game, warns the player before they go into the last stage without what they need, and
makes it a lot less painful to go back and get it. The stages themselves play the way they
always did.

The patch was made with Claude, Anthropic's AI model, which did the reverse engineering and wrote
the code and the testing tools under the author's direction.

What it changes:

- The title screen has a menu: NEW GAME, HOW TO PLAY, and CONTINUE once all four heroes have
  played their stages.
- HOW TO PLAY is five short pages covering what the items do, the hidden cave and the sphere,
  the elements, how the heroes fight as a team in the last stage, and each hero's spell. The
  pages say about as much as the manual did, and don't say where anything is hidden. Every line
  on them was checked against the game's code and tested in an emulator.
- The heroes are saved to the cartridge's battery when the fourth hero's stage ends, and again
  after every replayed stage. In the original they only lasted until the power went off.
  CONTINUE opens the hero screen, and NEW GAME asks before it erases saved heroes.
- Reaching the last stage with a hero dead or an element missing brings up the hero screen
  instead. The player presses A on the heroes they want to replay, and then Start. Pressing
  Start without picking anyone goes on to the last stage as before.
- A replayed hero keeps the stats and elements they already had and starts with full life.
  Anything new they find adds to it. A hero who dies during a replay stays dead until they clear
  their stage, but doesn't lose anything.
- The hero screen, and the screen at the end of each stage, show the elements a hero has found
  as letters (A, B, C, D) instead of asterisks, so it's easy to see which ones are missing.
- The hero screen has three short hints. "ALL NEED A B C D" means every hero needs all four
  elements, "B IS IN THE CAVE" means each hero's element B is in the hidden cave in their stage,
  and "TOBY'S D VIA ORB IN ARROWS" points to the one element that only shows up after another
  item is taken. It also says "A REPLAY START GO": A picks heroes to replay, and Start goes.
- A dead hero can now be replayed even if all four heroes are dead. The original sent the player
  back to the title screen.
- Beating the game puts a small crown on the title screen with the number of wins under it. A
  win also retires the heroes that did it, so the next game starts fresh.

Everything else plays the way it always did. Getting crushed at the bottom of the screen, the
Life Downs, items hidden under terrain that has to be shot, and the last stage using the weakest
stats in the party are all still there. Those were design decisions from a time when hard and
often opaque games were the norm, and the author decided to leave them alone. Where the elements
are hidden is also left for the player to find, beyond the hints above. A new game starts every
hero from nothing, as before.

The original cartridge has no save memory and had very little room left, so the patch moves the
game from CNROM to MMC3 (mapper 4) with battery-backed memory. The patched ROM is twice the size
of the original. The original program sits in it where it always was, with 194 of its bytes
changed.

This build was tested with scripted runs in Mesen 2. An earlier build, from before the title
menu, the saving and the HOW TO PLAY pages were added, was played through to the ending by the
author in RetroArch with the Mesen core. It hasn't been tried on a real NES or a flash cart. The
source and notes are at https://github.com/satelliteoflove/kings-knight-improvement

## News post

King's Knight never told you how to beat it. The last stage needs four spells, every spell needs
an element from each of the four heroes' stages, and all of that was left to the manual.

The King's Knight Improvement Patch puts it in the game. There's a HOW TO PLAY option on the
title screen, a warning when you're about to go into the last stage with something missing, and
replays that let a hero keep what they've already earned. Your heroes are saved to battery, too.

The stages themselves haven't been touched, so the game is as hard as it ever was. It was made
with Claude, Anthropic's AI model, under the author's direction, and so far it's only been
tested in emulators.

## Personal Projects forum post

**King's Knight Improvement Patch**

I've just released a patch for King's Knight on the NES, and I wanted to say a bit about why I
made it. The short version is that I wanted to fix the biggest frustrations I had with a game I
could never finish as a kid.

I'd get to the last stage and die there, with no idea why. It turns out the last stage needs
four spells, each one needs an element from every hero's stage (16 in all), and the spells only
work with all four heroes alive. The game never tells you any of that. There's a way to go back
and replay a hero's stage, but it's only in the manual, and it starts that hero over from
nothing.

So that's what the patch fixes. When you reach the last stage with a hero dead or an element
missing, it brings up the hero screen, shows you which elements each hero has, and lets you pick
heroes to go back and replay. A replayed hero keeps everything they'd already earned. Honestly,
if I'd had that when I was a kid, I'd have been so much happier with this game.

It also grew a little past that. Most people who try this game now won't have the manual, so
there's a HOW TO PLAY option on the title screen with a few pages on what the items do and how
the spells work. It says about what the manual said and no more...where things are hidden is
still yours to find. The heroes are saved to battery now as well, so you don't lose them when
you turn the game off, and there's a little crown on the title screen that counts your wins.

I left the rest alone. Getting crushed by the scrolling, the Life Downs and the items hidden all
over the place are still there; those were design decisions from back when brutally difficult
(and often opaque) games were the norm, and I didn't want to change how the game actually plays.
The one technical thing worth mentioning is that the saving and the extra pages didn't fit on
the original board (CNROM), so the game moves to MMC3 with a battery and the ROM is twice the
size.

I want to be up front that I built this with Claude, Anthropic's AI model. It did the reverse
engineering and wrote the code and the testing tools, and I set the goals and made final
decisions as needed. I played an earlier build through to the ending and beat the dragon, though
I should say I did it with a test build that had infinite health, since I was testing the patch
and not my own skill. The menu, the saving and the HOW TO PLAY pages came after that and have
been tested with scripted runs.

It's been tested in RetroArch with the Mesen core and in Mesen 2. I haven't tried it on real
hardware, so if anyone runs it on a console or a flash cart, I'd like to hear how it goes. The
source and notes are on GitHub: https://github.com/satelliteoflove/kings-knight-improvement

If you run into anything odd, feel free to post here or open an issue there.

## Screenshots

Taken from the patched ROM at the NES's own 256 by 240, in `build/release/screenshots/` (kept out of git,
since they're the game's graphics). `tools/scenarios/rhdn_shots.lua` takes them again. The stage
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
