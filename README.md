# King's Knight: Improvement Patch

This patch is for *King's Knight* on the NES. It makes the buildup to the final stage less
frustrating without changing how the stages play. It tells you when you're about to go into the
last stage without what you need, and makes it a lot less painful to go back and get it.

The last stage has four spells. Each one needs an element from every hero's stage, so there are
16 elements to find in all. A spell also only works while all four heroes are alive. Nothing in
the game tells you any of this. If something's missing, you find out in the last stage when a
spell doesn't work, with no hint as to why. The game does have a way to go back and replay a
hero's stage, but it's only described in the manual (Reset, then Select at the title screen), and
a replay starts that hero over from nothing, so going back could leave them weaker than before.

## What's changed

- When you reach the last stage with a hero dead or an element missing, the hero screen comes up
  instead. Press A on the heroes you want to replay, then Start. If you press Start without
  picking anyone, you go on to the last stage as before.
- A replayed hero keeps the stats and elements they already had and starts with full life.
  Anything new they find adds to it. If they die during the replay, they stay dead until they
  clear their stage, but they don't lose anything.
- The hero screen, and the screen at the end of each stage, show the elements a hero has found as
  letters (A, B, C, D) instead of asterisks.
- The hero screen has a few hints:
  - `ALL NEED A B C D`: every hero needs all four elements.
  - `B IS IN THE CAVE`: each hero's element B is in the hidden cave in their stage.
  - `TOBY'S D VIA ORB IN ARROWS`: Toby's element D only shows up after he takes the round item
    (the "?" in the manual) that's hidden under grass among some Life Down arrows in his stage.
  - `A REPLAY START GO`: A picks heroes to replay, and Start goes.
- A dead hero can now be replayed even if all four are dead. The original sent you back to the
  title screen.

The old way of getting to the hero screen, Reset and then Select at the title screen, still works
once you've reached the last stage.

## What hasn't changed

Everything else plays the way it always did. Getting crushed at the bottom of the screen, the Life
Downs, items hidden under terrain you have to shoot, and the last stage using the weakest stats in
the party are all still there. Those were design decisions from a time when hard and often opaque
games were the norm, and I decided to leave them alone. A new game also starts every hero from
nothing, as before.

The patch fits in the space the original cartridge already had, on the same board (CNROM), so the
patched ROM is the same size as the original.

## Testing

**This has only been tested in an emulator.** It hasn't been tried on a real NES or a flash cart.

- RetroArch with the Mesen core (0.9.9): I played it through to the ending, using replays from
  the new hero screen for one hero and for several at once, until every hero had all four
  elements. Then I finished the last stage, beat the dragon, and checked that a new game after
  the ending starts every hero over. I played a test build in which nothing took away life
  (getting crushed still killed). Infinite health doesn't affect anything the patch changes.
- Mesen 2 (2.1.1): scripted runs through the new hero screen, replays, deaths during replays and
  new games. A separate run compared the patched game with the original over the title screen,
  the attract demo and a few minutes of the first stage, and the two played the same.

## Applying the patch

You'll need your own copy of the US ROM, `King's Knight (USA).nes`, with its 16-byte iNES header.
The patch only applies to this exact file:

| | |
|---|---|
| Size | 65,552 bytes |
| CRC32 | `d8abbfd8` |
| MD5 | `26d75dc4ff4b3b6ec239db6f516dc19a` |
| SHA-1 | `b43816495eb567d88fb2f25cdd9950384fa5c905` |

Apply `kings-knight-improved.bps` with a patcher that handles BPS, like Floating IPS (Flips) or
the web-based Rom Patcher JS. From a command line:

```sh
flips --apply kings-knight-improved.bps "King's Knight (USA).nes" "King's Knight (Improved).nes"
```

The patched ROM should come out like this:

| | |
|---|---|
| Size | 65,552 bytes |
| CRC32 | `ee0fa9cc` |
| MD5 | `f69e9e13b964afeb6574a052cc1dfe1c` |
| SHA-1 | `d473ab14f511c8f36957813c5c55db9b0f2296bd` |

## How this was made

I made this patch with Claude, Anthropic's AI model, working in Claude Code. Claude did the
reverse engineering and wrote the patch's code and its build and test tools. I set the goals,
decided which changes to make and which to leave alone, played it, and pointed out what looked or
felt wrong.
