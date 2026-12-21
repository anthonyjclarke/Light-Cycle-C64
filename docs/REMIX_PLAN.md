# Light Cycle C64 Remix – Plan

This is where I'm taking *Light Cycle* on the C64 now that the faithful version is done. The remix is called **Light
Cycle C64 Remix**. The game itself hasn't changed yet; the first remix code is a separate test program for the
scrolling arena.

The first half of this page is what's settled and what the starting code looks like. The second half is the options
I looked at and a proposed way through them, drawn up on 21-12-2026. I've chosen the playing area (Option C). The
rest of the proposals aren't decided until they move into the Decisions table.

---

## Where It Starts From

`src/` is a copy of the C64 version in my LightCycle project at its 0.3.0 freeze. It has the whole Oric game: the arena
and wedges, both cycles, the computer player, bonus blocks, the explosion, scores, lives and the winner. It also has an
intro picture and a demo. The menus and the hi-score table were never ported, so they're still to do here.

The build matches the frozen one byte for byte (SHA-256 `99a80924eb8c6f83…`), which gives me a known good place to
start changing things.

---

## Decisions

| Topic          | Decision                                           | Date       |
|:---------------|:---------------------------------------------------|:-----------|
| Name           | Light Cycle C64 Remix                              | 21-12-2026 |
| Direction      | A remix; it doesn't have to stay true to the Oric  | 21-12-2026 |
| Graphics       | Enhanced as far as the machine sensibly allows     | 21-12-2026 |
| Cycles         | Multicolour hardware sprites, similar to the C16's | 21-12-2026 |
| Sound          | The game can play a soundtrack                     | 21-12-2026 |
| Playing area   | Option C: scrolling character arena, tested first  | 21-12-2026 |
| Starting point | The frozen C64 version, copied                     | 21-12-2026 |
| Toolchain      | cc65 and VICE, as before                           | 21-12-2026 |

---

## What the Starting Code Ties Me To

Three things in the faithful version shape every option below.

The arena is a 240×200 hires bitmap and the trails are single pixels in it. The crash test (`PixelSet`) and the
computer player both read that bitmap, so the picture on screen is also the game's only record of where the walls and
trails are.

The speed comes from a time budget measured on the Oric (`RunTick`), which reproduces the Oric's quirks: a one-player
game runs slower than a two-player one, and boost is about 1.5 times normal speed. At the Oric's speeds a cycle covers
roughly 40 to 90 pixels a second, which is one or two pixels per C64 frame.

The SID's three voices are all spoken for: one engine drone each and noise for the explosion. A soundtrack has to share
them.

---

## The Playing Area: Three Options

### Option A – Keep the Hires Bitmap, Dress It Up

The arena stays a single hires screen and the game logic stays as it is. The side panels go, the status moves to a
fixed pane along the bottom, and the arena widens to the full 320 pixels. Sprites, raster colour and music go on top.

It's the smallest job and the game plays exactly as it does now. The limits are the ones hires always has: two colours
in each 8×8 cell, so the two trails can't each have their own colour without clashing where they pass, and a
one-pixel trail next to a 24-pixel sprite bike looks thin. It can't scroll. Moving an 8 KB bitmap takes several frames
of processor time, and the hardware tricks that avoid the copy are known to upset some real machines.

### Option B – Multicolour Bitmap, Single Screen

The same single screen in multicolour: 160×200, with three colours plus the background in every cell. That's enough
for player 1, player 2 and the walls to each have a colour with no clash anywhere. Pixels are twice as wide as they
are tall, so trails would be plotted two lines deep to keep them even, which makes the arena 160×100 positions.

It looks a good deal better than A for not much more work, since the plotting tables change and little else. It still
can't scroll, for the same reason.

### Option C – Scrolling Character Arena

The arena becomes a multicolour character screen, which is how C64 games scroll in every direction. Each character is
split into four 4×4-pixel blocks, and each block is one of four things: empty, player 1's trail, player 2's trail, or
wall. Four blocks with four states each is 256 combinations, which is exactly one character set. The character code
is the contents of its four blocks.

| Item             | Detail                                            |
|:-----------------|:--------------------------------------------------|
| Block            | 4×4 pixels; a trail is one block wide             |
| Character code   | Four blocks × 2 bits                              |
| Colours          | Background, P1 (`$D022`), P2 (`$D023`), walls     |
| On screen        | About 76×40 blocks above the status pane          |
| World            | Up to 128×64 characters: 256×128 blocks, 8 KB     |
| Coordinates      | Still one byte each for x and y                   |
| Coarse scroll    | About 840 bytes copied from the map               |

That one idea solves several problems at once.

- The map in RAM is the collision record. The crash test and the computer player read two bits from the map, so they
  work for cycles that are off screen, and sprites still play no part in it.
- Plotting a trail block is one byte in the map and one on screen.
- Wall colour comes from colour RAM, and every cell gets the same value. Colour RAM is the part of a C64 scroll that
  can't be double-buffered and has to be moved in one frame; here it never moves at all.
- Each trail has its own colour everywhere, with no clash.
- A 256×128 world has 32,768 positions against the Oric's 48,000, so the arena is a similar size to the original. You
  see about a ninth of it at a time.
- A one-screen arena is the same engine with the scroll locked, so a classic duel where both players see everything
  costs nothing extra.

What it changes is the feel. Movement is on a 4-pixel grid. The bike sprite still glides a pixel or two per frame, but
a turn takes effect at the next block boundary, the way the arcade light cycle games worked. Trails are chunky and
bright where the Oric's were hairlines. All 256 characters are used, so the arena has no spare characters for
decoration; the one free trick is a grid dot in the all-empty character, drawn in the wall colour.

The status pane at the bottom is a raster split: its own character set, colours and scroll setting, switched in below
the arena on every frame. A fixed pane under an area that scrolls vertically is the fiddly part of the whole design,
because changing the vertical scroll part-way down the screen disturbs the VIC's timing. It's a known technique, but
it has to be proved on PAL and NTSC before anything is built on it.

### How They Compare

| Option | Look   | Scrolls | Game logic        | Work   | Risk   |
|:-------|:-------|:--------|:------------------|:-------|:-------|
| A      | Fair   | No      | Unchanged         | Small  | Low    |
| B      | Good   | No      | Plotting only     | Medium | Low    |
| C      | Best   | Yes     | Rewritten on grid | Large  | Medium |

**Chosen: Option C**, with a test build first to prove the split and the scroll (Phase 1). If the test had gone
badly, the same block engine without scrolling would still be a better-looking game than A or B, with Option B as the
fallback behind that.

---

## Two Players and a Scrolling Screen

With one human, the view follows that player and leads a little in the direction of travel, because the danger is
always ahead. With two humans there's one screen and two cycles that can be anywhere.

| Approach                 | What it means                               |
|:-------------------------|:--------------------------------------------|
| One-screen arenas        | Scroll locked; both see everything          |
| Split screen             | Two 40×10 windows, each with its own scroll |
| Shared view              | Follows the midpoint; arena kept small      |

Proposed: two-player games use one-screen arenas to begin with, and the big scrolling arenas are for one player
against the computer. Split screen can come later if the rest works. It needs a second raster split and a second set
of scroll buffers, and each player gets half the view.

A radar in the status pane covers what the scrolling hides. At one pixel for every 2×2 characters the whole world is
64×32 pixels, which is an 8×4 block of characters redefined as a small bitmap. Cycles show as flashing dots.

---

## Graphics

| Item          | Proposal                                            |
|:--------------|:----------------------------------------------------|
| Cycles        | Multicolour sprite, four headings, as decided       |
| Outline       | Optional hires sprite over each bike for detail     |
| Crash         | Sprite explosion; trail erased block by block       |
| Trails        | Colour pulse by cycling `$D022` and `$D023`         |
| Arena palette | Three registers and one colour RAM fill per level   |
| Status pane   | Custom font, raster colour bars, radar, boost bars  |
| Title         | My own multicolour bitmap picture, no publisher     |
| Menus         | Custom font, colour-cycled logo, sprites as cursor  |

The VIC shows eight sprites on a line. A bike with an outline costs two, so four bikes with outlines use all eight, or
six bikes without. The explosion and any pick-ups come out of the same eight. Sprites can be reused in the status pane
below the split for things like lives icons.

On a 4-pixel grid the bike's size stops being a problem. A sprite around 16 to 20 pixels long sits naturally on a
4-pixel trail, and it's centred on the block the crash test reads, so what you see matches what crashes you.

---

## Soundtrack

The plan is to play music made in a tracker, with the player routine and tune built into the program as a binary.

| Piece       | Proposal                                              |
|:------------|:------------------------------------------------------|
| Tracker     | GoatTracker 2, which runs on the Mac                  |
| In the game | `MusicInit` (A = tune) and `MusicPlay` once a frame   |
| Called from | The raster interrupt, so it never stalls              |
| Lives at    | RAM under the BASIC ROM, from `$A000`                 |
| Effects     | Through the player's own effect channel               |
| NTSC        | Skip every sixth call so tunes keep their tempo       |

As I understand GoatTracker, it can export a tune with its player relocated to an address I choose, and its player has
an option to play sound effects by borrowing one voice from the music. Both need confirming when I set it up.

The three voices have to be shared out. Title and menu music can have all three. In the game the choices are music on
two voices with effects on the third, engines and effects with no music, or a menu setting for music, effects or both,
which is what a lot of C64 games offered. The two engine drones are the casualty if music plays during a game: there's
room for one engine voice at most, shared with the crash and pick-up sounds.

The hook goes in early, playing a placeholder, so the rest of the game is built with sound running. Who writes the
real tunes is an open question.

---

## Game Ideas

The Oric game is two cycles, random wedges and bonus blocks that turn into obstacles. These are suggestions for where
it could go, each one independent of the others.

| Idea              | What it adds                                     |
|:------------------|:-------------------------------------------------|
| Campaign          | One player against 1–3 computer cycles, by level |
| Designed arenas   | Walls, pillars and mazes as map data             |
| Arena sizes       | From one screen up to the full 3×3 world         |
| Derez             | A crashed cycle's trail is wiped from the arena  |
| Pick-ups          | Replace bonus blocks: speed, shield, score       |
| Boost energy      | Boost drains a bar and recharges                 |
| Smarter computer  | Turns toward the side with more free space       |
| Options           | Speed, volume, music, controls, PAL/NTSC shown   |
| Hi-scores on disk | Already planned; needs the KERNAL banked in      |

With four block states, every computer cycle shares one trail colour, as the enemies did in the arcade games. That
also means derez can only wipe the computer's trails all together, or not at all.

The Oric timing budget would go. Cycle speed becomes a number of sixteenths of a pixel per frame, corrected for PAL and
NTSC, so a one-player game is no longer slower than a two-player one and boost can be whatever plays best.

---

## Memory Under Option C

The game no longer needs the 8 KB bitmap while playing, though the title picture still uses it.

| Range         | Use                                               |
|:--------------|:--------------------------------------------------|
| `$0801–$3FFF` | Program and variables                             |
| `$4000–$43FF` | Sprite shapes (16)                                |
| `$4400–$4BFF` | Two arena screens, for double buffering           |
| `$4C00–$4FFF` | Status pane screen                                |
| `$5000–$57FF` | Arena character set (256 block characters)        |
| `$5800–$5FFF` | Status font and radar characters                  |
| `$6000–$7FFF` | Title bitmap; more sprite shapes during the game  |
| `$8000–$9FFF` | The world map                                     |
| `$A000–$BFFF` | Music player and tunes                            |
| `$C000–$C0FF` | Hi-score table                                    |
| `$C100–$CFFF` | Room for the program to grow, and arena layouts   |

The arena character set is generated by a small script, since it's 256 variations on one rule. The linker config gets
extra areas for the map, the music and the overflow.

---

## Proposed Phases

| Phase | Scope                                                   | State           |
|:------|:--------------------------------------------------------|:----------------|
| 0     | Project set up, starting build checked                  | Done 21-12-2026 |
| 1     | Test build: block arena, scroll, bottom split           | Built; to try   |
| 2     | Game logic on the block map; new speed model            | Proposed        |
| 3     | Bike sprites, explosion, camera                         | Proposed        |
| 4     | Music hook and effect sharing, placeholder tune         | Proposed        |
| 5     | Status pane, radar, palettes                            | Proposed        |
| 6     | Arenas, several computer cycles, pick-ups, derez        | Proposed        |
| 7     | Menus, options, hi-score table and disk saving          | Proposed        |
| 8     | Title picture, real music, PAL/NTSC pass                | Proposed        |
| 9     | Release: `.prg`, `.d64`, handbook                       | Proposed        |

Phase 1 is deliberately a throwaway-quality test of the two risky things: scrolling a block map in eight directions,
and holding a steady pane under it on both PAL and NTSC. The decision between scrolling, locked single screens, and
falling back to Option B is made at the end of that phase, on what the test shows.

Phase 2 is where the faithful port's routines are replaced. `PixelSet` and `PlotXY` become block versions with the
same contracts, so the computer player and the crash path can move across before they're improved.

Everything to do with how it plays, sounds and handles on a joystick stays unverified until I've tried it by hand.

---

## Phase 1: The Scroll Test

The test is its own program, `tests/scroll/scrolltest.s`, so the game in `src/` still builds byte for byte as before.
Two cycles wander a 128×64-character world leaving trails, the view follows the first one, and a four-row pane sits
underneath showing the view's position. Joystick 2 steers the first cycle and fire boosts it; left alone it steers
itself.

![The scroll test on PAL in VICE, with the view at the world's bottom right corner](images/scrolltest.png)

```bash
make run-scrolltest
```

```bash
make run-scrolltest STD=ntsc
```

### How the Screen Is Put Together

| Raster lines | What's there                                           |
|:-------------|:-------------------------------------------------------|
| 55–207       | Arena: 304×153 pixels, which is 76×38 blocks           |
| 208–215      | Black gap, where the vertical scroll is reset          |
| 216–247      | Pane: four rows of ordinary text, 40 columns           |

The arena runs in 38-column mode with 24-row timing, so both fine scrolls are hidden by the border at the top and
sides. There's no border between the arena and the pane, so the arena is cut off at line 207 by switching the VIC into
a display mode that shows black. That's the one write in the program that has to be timed: it must land in the side
border, and line 207 is a line where the VIC stops the processor for 40-odd cycles whenever the vertical scroll is 7,
so the wait before the write has two lengths. The 8-line gap is needed whatever I do, because that's where the
vertical scroll is stepped round to suit the pane.

When the view crosses a character boundary the whole arena is copied from the map into the hidden screen, and the two
screens swap at the next frame. The copy is about 7,400 processor cycles, a bit over a third of a PAL frame. Colour
RAM is set once and never touched.

### What the Test Showed

These are from headless VICE runs (`make shots-scrolltest`), 14 captures to 89 million cycles on PAL and NTSC, plus 32
frames with the timed write redirected to the border colour so I could see where it landed.

| Check                            | Result                                      |
|:---------------------------------|:--------------------------------------------|
| Gap position and height          | Lines 208–215 in every capture              |
| Pane position                    | Fixed, four full rows                       |
| Timed write                      | In the side border or beyond, every frame   |
| Frames missed by the main loop   | None (`LATE 00`)                            |
| Marker sprite against its block  | Exactly round it, both systems              |
| Trails plotted off screen        | Present when scrolled into view             |

### What It Hasn't Shown

- How it looks in motion. Screenshots can't tell me whether the scroll is smooth or whether anything flickers, so
  this needs watching in VICE, and trying on the joystick.
- Real hardware. VICE's `x64sc` is cycle-exact, but it has only been run there.
- Sprites crossing line 207. A sprite on that line takes cycles from the processor and pushes the timed write later.
  Two small sprites should fit in the margin; six big ones may not, and may need the write timed a different way.
- Sprites below the arena. With no border at the bottom, a sprite near the lower edge hangs into the black gap. The
  marker is small enough not to matter; a full bike will need clipping.
- A coloured pane. The pane's background has to be black as it stands, because the switch into text mode isn't timed.
- Music. Nothing is playing from the interrupt yet, so its cost isn't in the frame count above.
