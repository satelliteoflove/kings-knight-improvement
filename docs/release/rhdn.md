# RHDN texts: drafts

Three texts for the release: the hack page's description, the news post, and the Personal
Projects forum post. The screenshots for each are listed at the end.

The drafts here are Markdown. `tools/bbcode.py` writes each one out ready to paste, in the site's
BBCode with one line to a paragraph, as `hack-page.bbcode.txt`, `news.bbcode.txt` and
`forum-post.bbcode.txt` in `build/release/`. Run it again after any change to the drafts.

The hack page was published on 2026-12-26: https://www.romhacking.net/hacks/10843/. The news post was
submitted the same day.

## The file and the form

RHDN doesn't host the files of ROM hacks, so its form takes a download link:
https://github.com/satelliteoflove/kings-knight-improvement/releases/download/v1.0/kings-knight-improvement-v1.0.zip

That file is `build/release/kings-knight-improvement-v1.0.zip`, which holds the BPS patch and
`readme.txt`. It's made from `build/kings-knight-improved.bps` and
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

## Game entry

RHDN had no entry for the game, so one has to be added before the hack can be submitted. The facts
below are for its form, whose exact fields haven't been checked.

- **Title:** King's Knight
- **Platform:** NES
- **Publisher:** Square (Square Soft, Inc. in North America)
- **Developer:** sources disagree. Wikipedia says Square and Workss, StrategyWiki says Bits
  Laboratory.
- **Genre:** Shooter (vertically scrolling)
- **Released:** September 18, 1986 in Japan, September 1989 in North America (Wikipedia's dates; the
  US title screen says 1989)
- **Title screen:** `build/release/game-entry/title-original.png`, from the original US ROM

## Game description

King's Knight is a vertically scrolling shooter from Square, first released for the Famicom in 1986
and brought to the NES in 1989. Princess Claire of Izander has been kidnapped by a dragon, and four
heroes set out to save her: Ray Jack the knight, Kaliva the wizard, Barusa the monster and Toby the
thief.

Each hero first goes through a stage alone, shooting enemies and breaking up the terrain to find
items that raise their weapon, shield, speed and jump. The magic elements needed for the heroes'
spells are also hidden in those stages. The heroes who survive then join up as a party for the fifth
and last stage, where the spells are used on the way to the dragon.

## Hack page description

King's Knight is one of Square's earliest games, a vertically scrolling shooter in which four heroes
each clear a stage of their own and then join up for the last one. It's a hard game, and it explains
very little. The last stage has four spells. Each one needs an element from every hero's stage, so
there are 16 elements to find in all, and a spell also only works while all four heroes are alive.
That's a tall order, and nothing in the game tells the player any of this. If something's missing,
and it probably is, the player finds out in the last stage when a spell doesn't work (probably dying
to the scrolling screen, stuck at the solid wall), with no hint as to why.

The game does have a way to go back and replay a hero's stage, but it's only described in the manual
(Reset, then Select at the title screen), and a replay starts that hero over from nothing, so going
back could leave them weaker than before.

This patch makes the buildup to the last stage less frustrating without changing how the stages
play. It warns the player before they go into the last stage without what they need, and makes it a
lot less painful to go back and get it. Plus, a hero who replays their stage builds on their prior
progress instead of losing it. It's also for anyone playing without the manual, which these days is
most people, so the basics the manual covered are now in the game and the heroes are saved to the
cartridge. The intention of this patch is to make the game more fair while changing as little as
possible.

The patch was made with Claude, Anthropic's AI model, which did the reverse engineering and wrote
the code and the testing tools under the author's direction.

What it changes on the way to the last stage:

- A warning before the last stage. The original goes straight into the last stage with whatever the
  heroes have. If any hero is missing an element, that element's spell can't be cast, and if any
  hero is dead, none of the four spells can be cast for the whole stage. The game says nothing about
  either. With the patch, reaching the last stage with a hero dead or an element missing brings up
  the hero screen instead. The player presses A on the heroes they want to replay, and then Start.
  Pressing Start without picking anyone goes on to the last stage as before.
- Replays build on what a hero already has. In the original, a replayed hero starts from nothing,
  and whatever they finish the replay with takes the place of what they had. The manual warns that a
  hero's items can be lost if the stage isn't completed, but they're replaced even when it is. The
  last stage also uses the lowest weapon, shield, speed and jump in the party, so sending one hero
  back for a single element could leave all four weaker. With the patch, a replayed hero keeps the
  stats and elements they already had and starts with full life, and anything new they find adds to
  it. A hero who dies during a replay stays dead until they clear their stage, but doesn't lose
  anything.
- A dead hero can be replayed even if all four heroes are dead. The original sent the player back to
  the title screen.
- Elements shown as letters. The hero screen, and the screen at the end of each stage, show the
  elements a hero has found as letters (A, B, C, D) instead of asterisks, so it's easy to see which
  ones are missing.
- Hints on the hero screen. They say what to look for without saying exactly where it is. "ALL NEED
  A B C D" means every hero needs all four elements, "B IS IN THE CAVE" means each hero's element B
  is in the hidden cave in their stage, and "TOBY'S D VIA ORB IN ARROWS" points to the one element
  that only shows up after another item is taken. The screen also says "A REPLAY START GO": A picks
  heroes to replay, and Start goes.

What it adds:

- A title menu. The original's title screen waits for Start. It also takes Select, to open the hero
  screen, but only after the last stage has been reached, and only the manual mentions it. The title
  screen now has a menu with NEW GAME and HOW TO PLAY, and CONTINUE once all four heroes have played
  their stages. CONTINUE opens the hero screen. Select still does too.
- Instructions in the game. HOW TO PLAY is there for the player who doesn't have a copy of the
  manual to read. It's five short pages: what each item does, the hidden cave and the sphere (the
  "?" in the manual), the elements and what a spell needs before it will work, how the heroes fight
  as a team in the last stage, and each hero's spell. The pages say about as much as the manual did.
  They don't give exact numbers or say where anything is hidden, since finding those things is part
  of the game. Every line on them was checked against the game's code and tested in an emulator.
- Battery saves. In the original the heroes only lasted until the power went off, so the whole game
  had to be played in one sitting. They're now saved when the fourth hero's stage ends, and again
  after every replayed stage. Two copies are kept, so a save that's cut short by turning the power
  off doesn't lose the heroes. NEW GAME asks before it erases saved heroes.
- A count of games won. Beating the game puts a small crown on the title screen with the number of
  wins under it. A win also retires the heroes that did it, so the next game starts fresh.

The menu, the instruction pages and the saving wouldn't fit on the original cartridge. It's a CNROM
board, which has no save memory, and its 32 KB of program had only 159 bytes left unused. So the
patch converts the game to MMC3 (mapper 4) with battery-backed memory. The original program sits
where it always was, with 194 of its bytes changed, and the new code and graphics go in banks added
beside it, which makes the patched ROM twice the size of the original. None of this matters in an
emulator, but a real cartridge would need an MMC3 board with save RAM.

Importantly, how the stages play isn't changed, and the patch doesn't make them any easier. Getting
crushed at the bottom of the screen, the Life Downs, items hidden under terrain that has to be shot,
and the last stage using the weakest stats in the party all stay as they were. Those were design
decisions from a time when hard and often opaque games were the norm, and after consideration it was
decided to leave them alone. Where the elements are hidden is also left for the player to find,
beyond the hints above. A new game starts every hero from nothing, as before.

Tested in Mesen 2 and in RetroArch with the Mesen core. The author played an earlier build through
to the ending, from before the title menu, the saving and the HOW TO PLAY pages were added. Those
were tested with scripted runs. It hasn't been tried on a real NES or a flash cartridge. The source
and notes are at https://github.com/satelliteoflove/kings-knight-improvement

## News post

King's Knight is a hard game, and like a lot of games from its time it doesn't tell you much of what
you need to know. The last stage has four spells, every spell needs an element from each of the four
heroes' stages, and all of that was left to the manual. The King's Knight Improvement Patch attempts
to make the buildup to the last stage less frustrating, and leaves the stages themselves alone.

The game now warns you when you're about to go into the last stage with a hero dead or an element
missing, and lets you go back and replay a hero's stage without losing what they'd already earned.
To make the game playable without a copy of the manual, the title screen has a menu with a HOW TO
PLAY option, which opens five short pages on the items, the elements and the spells. The heroes are
also saved to battery, so they're no longer lost when the game is turned off.

The menu, the pages and the saving wouldn't fit on the original cartridge, which is a CNROM board
with no save memory and only 159 bytes of its program left unused. So the patch converts the game to
MMC3 (mapper 4) with battery-backed memory, which makes the ROM twice the size of the original.

The patch was made with Claude, Anthropic's AI model, under the author's direction. So far it's only
been tested in emulators (Mesen 2, and RetroArch with the Mesen core). The source and notes are on
GitHub: https://github.com/satelliteoflove/kings-knight-improvement

## Personal Projects forum post

**King's Knight Improvement Patch**

I've just released a patch for King's Knight on the NES, and I wanted to say a bit about why I made
it.

I got this game as a kid, on trade from a used video game store, and it didn't come with a manual. I
was utterly confused by the whole thing. I thought it was difficult and unforgiving, and when my
brothers and I got to the fifth and last stage, we just accepted that we'd lose when we made it to
the obelisks. It turns out you need Toby's spell to destroy them, and we didn't know the game even
*had* spells.

I never finished the game as a kid, and it really made me think worse of King's Knight than I would
have if I'd had the instructions and known about the hero screen and the spells. It was still
stinkin' hard, though...

I want to be up front that I built this with Claude, Anthropic's AI model. It did the reverse
engineering and wrote the code and the testing tools, working under my direction, and I set the
goals and made final decisions as needed.

So the first job was just finding out how the last stage works, and it turns out to ask a *lot*.
There are four spells, one for each hero. Each spell needs its element from every hero's stage, so
that's 16 elements, and there's one of each in every stage. Miss a single one and that spell is
gone. On top of that, the spells only work if all four heroes were alive going in. The game will
happily let you walk into the last stage with three heroes, and you won't be able to cast anything
for the whole stage. That's a tall order, and the game never tells you *any* of it.

The game does have a way to go back. If you press Reset and then Select at the title screen, you get
a screen where you can pick heroes and replay their stages. It's only in the manual, though, and it
only works once you've reached the last stage. It also has a pretty nasty catch: a replayed hero
starts over from nothing. The manual says you risk losing a hero's items if you don't finish the
stage, but it turns out you lose them even if you do. In one of the tests, a hero who had all four
elements and nearly maxed-out stats replayed their stage, picked up one element, and came out with
just that one and their stats back where they started. And since the last stage uses the *lowest*
weapon, shield, speed and jump in the party, one weak hero drags the other three down with them. So
going back to fix one thing could easily leave you worse off than before.

Here's what the patch does about all that. When you reach the last stage with a hero dead or an
element missing, it brings up that hero screen on its own, shows you which elements each hero has as
letters (the original used asterisks), and lets you pick heroes to go back and replay. You can also
just press Start and go on anyway if you want to. A replayed hero keeps everything they'd already
earned, and anything new they find gets added to it. If they die in the replay they stay dead until
they clear the stage, but they don't lose anything. Honestly, if I'd had that when I was a kid, I'd
have been so much happier with this game.

The hints took some thought. The hero screen has a few short ones now, and I didn't want them to
turn into a walkthrough:

- ALL NEED A B C D
- B IS IN THE CAVE
- TOBY'S D VIA ORB IN ARROWS

The last one is there because Toby's element D doesn't exist until you pick up a different item
first, and I thought that one needed a real hint. Everything else is still yours to find.

It also grew a little past that. Most people who try this game now won't have the manual (I sure
didn't), and the whole point was to make the game playable for them too. So the title screen has a
menu now, and one of the options is HOW TO PLAY. It's five short pages on what the items do, the
hidden cave, the elements, how the last stage works and what each hero's spell is for. It says about
what the manual said and no more...the manual itself just puts a "?" next to one of the items, and I
wanted that one to stay a mystery. Every line on those pages got checked against the game's code and
then tested, since the manual doesn't always match what the game actually does (the replay thing
above, for one).

The heroes are saved to battery now as well. In the original they were gone as soon as you turned
the power off, so you had to do all of it in one sitting. Now there's a CONTINUE option on the title
screen that takes you back to them, and a little crown that counts how many times you've beaten the
game.

That brings me to the part that people who like the technical side might care about. The first
version of this patch fit in the original ROM, and only just. The game is on a CNROM board, the
program is 32 KB, and there were 159 bytes of it free. The warning and the replays used every one of
them. There was no room for a menu or instruction pages, and CNROM doesn't have any save memory
anyway. So the game got converted to MMC3 (mapper 4) with battery-backed RAM. The original program
still sits right where it always did, with 194 of its bytes changed, and the new code and graphics
live in banks added next to it. The ROM comes out twice the size of the original. That doesn't
matter in an emulator, but if you want to put it on a real cartridge you'd need an MMC3 board with
save RAM.

I left the rest alone. Getting crushed by the scrolling, the Life Downs and the items hidden all
over the place are still there; those were design decisions from back when brutally difficult (and
often opaque) games were the norm, and I didn't want to change how the game actually plays. The
intention was to make the game more fair while changing as little as possible.

I played an earlier build through to the ending and beat the dragon, though I should say I did it
with a test build that had infinite health, since I was there to test the patch. The menu, the
saving and the HOW TO PLAY pages came after that, and those have been tested with scripted runs but
not by a full playthrough yet.

It's been tested in RetroArch with the Mesen core and in Mesen 2. I haven't been able to try it on
real hardware, so if anyone runs it on a console or a flash cart, I'd really like to hear how it
goes. The source and notes are on GitHub:
https://github.com/satelliteoflove/kings-knight-improvement

The hack's page on RHDN: https://www.romhacking.net/hacks/10843/

If you run into anything odd, feel free to post here or open an issue there.

## GitHub release notes (v1.0)

```
The first release of the King's Knight Improvement Patch.

King's Knight's last stage has four spells. Each one needs an element from every hero's stage, and a spell only works while all four heroes are alive. Nothing in the game tells you any of this. This patch warns you before you go into the last stage without what you need, and lets you go back and replay a hero's stage without losing what they'd already earned. It also puts the basics from the manual into the game, on a few HOW TO PLAY pages off a new title menu, and saves your heroes to battery. How the stages play isn't changed.

The menu, the pages and the saving wouldn't fit on the original cartridge, which is a CNROM board with no save memory. So the patch converts the game to MMC3 (mapper 4) with battery-backed memory, and the patched ROM is twice the size of the original.

The zip has the BPS patch and `readme.txt`. Apply the BPS to `King's Knight (USA).nes`, with its 16-byte iNES header, using Floating IPS (Flips), Rom Patcher JS or another BPS patcher.

- Original ROM: CRC32 `D8ABBFD8`, SHA-1 `B43816495EB567D88FB2F25CDD9950384FA5C905`
- Patched ROM: CRC32 `2D472E5B`, SHA-1 `4B0B29AEDC3F7100CF65E2110C5E2277C0B8CD8D`

**This has only been tested in emulators:** Mesen 2, and RetroArch with the Mesen core. It hasn't been tried on a real NES or a flash cart.

I made this patch with Claude, Anthropic's AI model, working in Claude Code. Claude did the reverse engineering and wrote the patch's code and its build and test tools. I set the goals, decided which changes to make and which to leave alone, played it, and pointed out what looked or felt wrong.

If you find something that seems off, feel free to open an issue and I'll take a look.
```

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
