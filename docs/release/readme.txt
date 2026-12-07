King's Knight Improvement Patch
Version 1.0
by Christopher Childress (satelliteoflove)


ABOUT
-----

King's Knight's last stage has four spells. Each one needs an element from
every hero's stage, so there are 16 elements to find in all, and a spell also
only works while all four heroes are alive. That's a tall order, and nothing
in the game tells you any of this. If something's missing, and it probably
is, you find out in the last stage when a spell doesn't work (probably dying
to the scrolling screen, stuck at the solid wall), with no hint as to why.

The game does have a way to go back and replay a hero's stage, but it's only
described in the manual (Reset, then Select at the title screen), and a
replay starts that hero over from nothing, so going back could leave them
weaker than before.

This patch makes the buildup to the final stage less frustrating without
changing how the stages play. It tells you when you're about to go into the
last stage without what you need, and makes it a lot less painful to go back
and get it. Plus, if you replay a hero's stage, they build on their prior
progress instead of losing it. The intention of this patch is to make the
game more fair while changing as little as possible.

It's also for anyone playing without the manual, which these days is most
people. The basics the manual covered are now in the game, on a few HOW TO
PLAY pages off the title screen, and your heroes are saved to the cartridge,
so turning the game off doesn't throw them away.


WHAT THE PATCH CHANGES
----------------------

The title menu and saving

  The title screen has a menu with NEW GAME and HOW TO PLAY. CONTINUE joins
  them once all four heroes have played their stages.

  The heroes are saved to the cartridge's battery when the fourth hero's
  stage ends, and again after every replayed stage.

  CONTINUE opens the hero screen, where you can pick heroes to replay or
  press Start to go on to the last stage. NEW GAME asks first if there are
  saved heroes to lose.

  Once you've beaten the game, a small crown shows on the title screen with
  the number of times you've done it. A win also retires the heroes that did
  it, so the next game starts fresh.

How to play

  HOW TO PLAY is five short pages:

    1. What the Life Up, Life Down, Jump, Speed, Weapon and Shield items do.
    2. The hidden cave and the sphere (the "?" in the manual).
    3. The elements, and what a spell needs before it will work.
    4. How the heroes fight as a team in the last stage, and what its
       arrows do.
    5. Each hero's spell.

  The pages say about as much as the manual did. They don't say where
  anything is hidden or lay out exact numbers. Every line on them was
  checked against the game's code and tested in an emulator.

The warning before the last stage

  When you reach the last stage with a hero dead or an element missing, the
  hero screen comes up instead. Press A on the heroes you want to replay,
  then Start. If you press Start without picking anyone, you go on to the
  last stage as before.

  The old way of getting to the hero screen, Reset and then Select at the
  title screen, still works once all four heroes have played their stages.

Replays

  A replayed hero keeps the stats and elements they already had and starts
  with full life. Anything new they find adds to it. If they die during the
  replay, they stay dead until they clear their stage, but they don't lose
  anything.

  A dead hero can now be replayed even if all four heroes are dead. The
  original sent you back to the title screen.

Elements and hints

  The hero screen, and the screen at the end of each stage, show the
  elements a hero has found as letters (A, B, C, D) instead of asterisks.

  The hero screen also has a few hints:

    ALL NEED A B C D    Every hero needs all four elements.
    B IS IN THE CAVE    Each hero's element B is in the hidden cave in
                        their stage.
    TOBY'S D VIA ORB IN ARROWS
                        Toby's element D only shows up after he takes the
                        round item (the "?" in the manual) that's hidden
                        under grass among some Life Down arrows in his
                        stage.
    A REPLAY START GO   A picks heroes to replay, and Start goes.


WHAT HASN'T CHANGED
-------------------

  Everything else plays the way it always did. Getting crushed at the bottom
  of the screen, the Life Downs, items hidden under terrain you have to
  shoot, and the last stage using the weakest stats in the party are all
  still there. A new game also starts every hero from nothing, as before.


REQUIRED ROM
------------

  King's Knight (USA).nes, with its 16-byte iNES header
  Size:    65,552 bytes
  CRC32:   D8ABBFD8
  SHA-1:   B43816495EB567D88FB2F25CDD9950384FA5C905

  The patch won't apply to any other dump.

  After patching:
  Size:    131,088 bytes
  CRC32:   2D472E5B
  SHA-1:   4B0B29AEDC3F7100CF65E2110C5E2277C0B8CD8D


HOW TO APPLY
------------

  The patch is a BPS file, kings-knight-improved.bps. Apply it with Flips,
  or in a browser with Rom Patcher JS
  (https://www.marcrobledo.com/RomPatcher.js/). Both check that you've given
  them the right ROM.

  Keep a copy of your original ROM. The patch is applied to the original,
  not to an already patched copy.


EMULATORS AND HARDWARE
----------------------

  The original cartridge has no save memory and had very little room left,
  so the patch moves the game to a different board: MMC3 (mapper 4) with
  battery-backed memory. The patched ROM is twice the size of the original.
  None of this matters in an emulator. A real cartridge would need an MMC3
  board with save RAM.

  This build was tested with scripted runs in Mesen 2. An earlier build,
  from before the title menu, the saving and the HOW TO PLAY pages were
  added, was played through to the ending in RetroArch with the Mesen core.
  It hasn't been tried on a real NES or a flash cartridge.


HOW THIS WAS MADE
-----------------

  I made this patch with Claude, Anthropic's AI model, working in Claude
  Code. Claude did the reverse engineering and wrote the patch's code and
  its build and test tools. I set the goals, decided which changes to make
  and which to leave alone, played it, and pointed out what looked or felt
  wrong.


CREDITS
-------

  Patch by Christopher Childress (satelliteoflove).

  King's Knight was developed and published by Square.

  Thanks to the authors of Mesen, RetroArch, asar and Flips, all of which
  were a big help in making and testing this.

  The source and notes are at
  https://github.com/satelliteoflove/kings-knight-improvement


VERSION HISTORY
---------------

  1.0 (date to be set at release)  First release.
