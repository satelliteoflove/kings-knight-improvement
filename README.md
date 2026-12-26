# King's Knight: Improvement Patch

This patch is for *King's Knight* on the NES. It's meant for someone playing the game without the
manual, which these days is most people. It puts the basics from the manual into the game, tells
you when you're about to go into the last stage without what you need, and makes it a lot less
painful to go back and get it. The stages themselves play the way they always did.

The last stage has four spells. Each one needs an element from every hero's stage, so there are
16 elements to find in all. A spell also only works while all four heroes are alive. Nothing in
the game tells you any of this. If something's missing, you find out in the last stage when a
spell doesn't work, with no hint as to why. The game does have a way to go back and replay a
hero's stage, but it's only described in the manual (Reset, then Select at the title screen), and
a replay starts that hero over from nothing, so going back could leave them weaker than before.
On top of that, the heroes only last until the power goes off.

## What's changed

### The title menu and saving

- The title screen has a menu with `NEW GAME` and `HOW TO PLAY`. `CONTINUE` joins them once all
  four heroes have played their stages.
- The heroes are saved to the cartridge's battery when the fourth hero's stage ends, and again
  after every replayed stage. Turning the game off no longer throws them away.
- `CONTINUE` opens the hero screen, where you can pick heroes to replay or press Start to go on to
  the last stage. Select at the title screen still opens it too, as in the original.
- `NEW GAME` asks first if there are saved heroes to lose.
- Once you've beaten the game, a small crown shows on the title screen with the number of times
  you've done it. A win also retires the heroes that did it, so the next game starts fresh.

### How to play

`HOW TO PLAY` is five short pages:

1. What the Life Up, Life Down, Jump, Speed, Weapon and Shield items do.
2. The hidden cave and the sphere (the "?" in the manual).
3. The elements, and what a spell needs before it will work.
4. How the heroes fight as a team in the last stage, and what its arrows do.
5. Each hero's spell.

The pages say about as much as the manual did. They don't say where anything is hidden or lay
out exact numbers. Every line on them was checked against the game's code and tested in an
emulator; `docs/findings.md` lists the test behind each one.

### Before the last stage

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

## What hasn't changed

Everything else plays the way it always did. Getting crushed at the bottom of the screen, the Life
Downs, items hidden under terrain you have to shoot, and the last stage using the weakest stats in
the party are all still there. Those were design decisions from a time when hard and often opaque
games were the norm, and I decided to leave them alone. A new game also starts every hero from
nothing, as before.

## The cartridge board

The original is on a CNROM board, which has no save memory and had very little room left. The
patch moves the game to MMC3 (mapper 4) with battery-backed memory, so the patched ROM is twice
the size of the original. The original program sits in it where it always was, with 194 of its
bytes changed. None of this matters in an emulator. A real cartridge would need an MMC3 board
with save RAM.

## Testing

**This has only been tested in an emulator.** It hasn't been tried on a real NES or a flash cart.

- Mesen 2 (2.1.1): scripted runs of this build through the title menu, saving (including power
  off and on, and a damaged save), the instruction pages, the hero screen before the last stage,
  replays, deaths during replays, wins and new games. A separate run compared the patched game
  with the original over the title screen, the attract demo and a few minutes of the first stage.
  Apart from the title menu itself, the two played the same.
- RetroArch with the Mesen core (0.9.9): I played an earlier build, from before the title menu,
  the saving and the instruction pages were added, through to the ending. I used replays from the
  hero screen for one hero and for several at once, until every hero had all four elements. Then
  I finished the last stage, beat the dragon, and checked that a new game after the ending starts
  every hero over. I played a test build in which nothing took away life (getting crushed still
  killed). Infinite health doesn't affect anything the patch changes.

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
| Size | 131,088 bytes |
| CRC32 | `2d472e5b` |
| MD5 | `7aaaddc80f9c0b31bb77c7e2cd035bb8` |
| SHA-1 | `4b0b29aedc3f7100cf65e2110c5e2277c0b8cd8d` |

## How this was made

I made this patch with Claude, Anthropic's AI model, working in Claude Code. Claude did the
reverse engineering and wrote the patch's code and its build and test tools. I set the goals,
decided which changes to make and which to leave alone, played it, and pointed out what looked or
felt wrong.
