# RHDN texts: drafts

Three texts for the release: the hack page's description, the news post, and the Personal
Projects forum post. The screenshots for each are listed at the end.

## Hack page description

King's Knight is one of Square's earliest games, a vertically scrolling shooter in which four
heroes each clear a stage of their own and then join up for the last one. The last stage has
four spells. Each one needs an element from every hero's stage, so there are 16 elements to find
in all, and a spell also only works while all four heroes are alive. The game never tells the
player any of this. A player who reaches the last stage with something missing only finds out
when a spell doesn't work, with no hint as to why. There is a way to go back and replay a hero's
stage, but it's only described in the manual (Reset, then Select at the title screen), and a
replay starts that hero over from nothing, so going back could leave them weaker than before.

This patch makes the buildup to the final stage less frustrating without changing how the stages
play. It tells the player when they're about to go into the last stage without what they need,
and makes it a lot less painful to go back and get it.

The patch was made with Claude, Anthropic's AI model, which did the reverse engineering and wrote
the code and the testing tools under the author's direction. The author played the game through
to the ending on the finished patch and tested each new feature.

What it changes:

- Reaching the last stage with a hero dead or an element missing brings up the hero screen
  instead. The player presses A on the heroes they want to replay, and then Start. Pressing
  Start without picking anyone goes on to the last stage as before.
- A replayed hero keeps the stats and elements they already had and starts with full life.
  Anything new they find adds to it. A hero who dies during a replay stays dead until they clear
  their stage, but doesn't lose anything.
- The hero screen, and the screen at the end of each stage, show the elements a hero has found
  as letters (A, B, C, D) instead of asterisks, so it's easy to see which ones are missing.
- The hero screen has two short hints. "ALL NEED A B C D" means every hero needs all four
  elements, and "B IS IN THE CAVE" means each hero's element B is in the hidden cave in their
  stage. It also says "A REPLAY START GO": A picks heroes to replay, and Start goes.
- A dead hero can now be replayed even if all four heroes are dead. The original sent the player
  back to the title screen.

The old way of getting to the hero screen, Reset and then Select at the title screen, still
works once the last stage has been reached.

Everything else plays the way it always did. Getting crushed at the bottom of the screen, the
Life Downs, items hidden under terrain that has to be shot, and the last stage using the weakest
stats in the party are all still there. Those were design decisions from a time when hard and
often opaque games were the norm, and the author decided to leave them alone. Where the elements
are hidden is also left for the player to find, beyond the hint about the caves. A new game
starts every hero from nothing, as before.

The patch fits in the space the original cartridge already had, on the same board (CNROM), so
the patched ROM is the same size as the original.

It was played through to the ending in RetroArch with the Mesen core, and tested with scripted
runs in Mesen 2. It hasn't been tried on a real NES or a flash cart. The source and notes are at
https://github.com/satelliteoflove/kings-knight-improvement

## News post

If you played King's Knight as a kid, there's a fair chance you never finished it, and never
found out why. The last stage needs four spells, each spell needs an element from every one of
the four heroes' stages, and the game never says a word about it. Reach the end with even one
missing and a spell just doesn't work.

The King's Knight Improvement Patch tells you before you go in. If a hero is dead or an element
is missing when you reach the last stage, the hero screen comes up, showing the elements each
hero has found as letters, along with a couple of hints. Pick the heroes you want to replay, and
they go back into their stages keeping everything they'd already earned. In the original, a
replay started a hero over from nothing, and the only way to get to one was described in the
manual. Even a party with all four heroes dead can now go back.

The rest of the game is left alone. The stages, the hidden items, the Life Downs and getting
crushed by the scrolling all work the way they always did, and the patch fits on the original
cartridge board with no change in size.

The patch was made with Claude, Anthropic's AI model, which did the reverse engineering and wrote
the code and the testing tools under the author's direction, and the author played the game
through to the ending on the finished patch. It's been tested in emulators (RetroArch's Mesen
core and Mesen 2), but not yet on a real NES. The source and notes are on GitHub:
https://github.com/satelliteoflove/kings-knight-improvement

## Personal Projects forum post

**King's Knight Improvement Patch**

I've just released a small patch for King's Knight on the NES, and I wanted to say a bit about
why I made it.

I had this game as a kid and could never finish it. I'd get to the last stage and die there,
with no idea why. It turns out the last stage needs four spells, each one
needs an element from every hero's stage (16 in all), and the spells only work with all four
heroes alive. The game never tells you any of that. There's a way to go back and replay a hero's
stage, but it's only in the manual, and it starts that hero over from nothing.

So that's what the patch fixes. When you reach the last stage with a hero dead or an element
missing, it brings up the hero screen, shows you which elements each hero has, and lets you pick
heroes to go back and replay. A replayed hero keeps everything they'd already earned. Honestly,
if I'd had that when I was a kid, I'd have been so much happier with this game.

I left the rest alone. Getting crushed by the scrolling, the Life Downs and the items hidden all
over the place are still there; those were design decisions from back when brutally difficult
(and often opaque) games were the norm, and I didn't want to change how the game actually plays.
One nice thing is that it all fit on the original board (CNROM), in the space the ROM already
had, so there's no mapper change.

I want to be up front that I built this with Claude, Anthropic's AI model. It did the reverse
engineering and wrote the code and the testing tools, and I set the goals and made final
decisions as needed. I played it through to the ending and beat the dragon, though I should
say I did it with a test build that had infinite health, since I was testing the patch
and not my own skill.

It's been tested in RetroArch with the Mesen core and in Mesen 2. I haven't tried it on real
hardware, so if anyone runs it on a console or a flash cart, I'd like to hear how it goes. The
source and notes are on GitHub: https://github.com/satelliteoflove/kings-knight-improvement

If you run into anything odd, feel free to post here or open an issue there.

## Screenshots

Taken from the patched ROM at the NES's own 256 by 240, in `build/rhdn/final/` (kept out of git,
since they're the game's graphics). `tools/scenarios/rhdn_shots.lua` takes them again.

1. `1-title.png`: the title screen.
2. `2-rayjack-stage.png`: Ray Jack's stage.
3. `3-stage-clear.png`: the end of Ray Jack's stage, with the elements he found (A and C) shown
   as letters.
4. `4-warning.png`: the hero screen that comes up on reaching the last stage, with the hints and
   three of the heroes missing elements.

Suggested use:

- **Hack page:** 1, then 4, 3 and 2.
- **News post:** 4.
- **Forum post:** 4 and 3.
