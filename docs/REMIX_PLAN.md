# Light Cycle C64 Remix – Plan

This is where I'm taking *Light Cycle* on the C64 now that the faithful version is done. The remix is called **Light
Cycle C64 Remix**. As of 0.3.0 the game runs on the scrolling block arena, with the Oric's rules and pace still
underneath.

The first half of this page is what's settled and what the starting code looks like. The second half is the options
I looked at and a proposed way through them, drawn up on 21-12-2026. I've chosen the playing area (Option C). The
rest of the proposals aren't decided until they move into the Decisions table.

---

## Where It Starts From

`src/` is a copy of the C64 version in my LightCycle project at its 0.3.0 freeze. It has the whole Oric game: the arena
and wedges, both cycles, the computer player, bonus blocks, the explosion, scores, lives and the winner. It also has an
intro picture and a demo. The menus and the hi-score table were never ported, so they're still to do here.

![The starting point: the faithful C64 version's demo on its single hires screen](images/starting-point.png)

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
| Voices         | A setting: music and effects, music, or effects    | 22-12-2026 |
| Arenas         | Designed walls and pillars, in a set order         | 22-12-2026 |
| Arena size     | Full size only for now                             | 22-12-2026 |
| Playing area   | Option C: scrolling character arena, tested first  | 21-12-2026 |
| Starting point | The frozen C64 version, copied                     | 21-12-2026 |
| Toolchain      | cc65 and VICE, as before                           | 21-12-2026 |

---

## What the Starting Code Ties Me To

Three things in the faithful version shape every option below.

The arena is a 240×200 hires bitmap and the trails are single pixels in it. The crash test (`PixelSet`) and the
computer player both read that bitmap, so the picture on screen is also the game's only record of where the walls and
trails are.

Until 0.9.0 the speed came from a time budget measured on the Oric (`RunTick`), which reproduced the Oric's quirks: a
one-player game ran slower than a two-player one, and boost was about 1.5 times normal speed. From 0.9.0 the budget
is still how `RunTick` works, but the costs are the remix's own: a round's pace is 100 to 160 pixels a second,
which is two or three pixels per C64 frame.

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

### What Was Built

From 0.6.0 the hook is in (`src/music.s`). This is what's there now, which is less than the proposal above.

| Piece        | As built                                             |
|:-------------|:-----------------------------------------------------|
| `MusicInit`  | Starts tune 0 on X voices: 3, or 2 without voice 3   |
| `MusicPlay`  | Once a frame from both frame interrupts              |
| `MusicStop`  | Stops, and gives the SID back to the engines         |
| Player       | A small placeholder: three tracks, a sound each      |
| Tune         | Four bars, A minor, F, C, G; about 7.7 s a loop      |
| Lives at     | In the main program, about 380 bytes                 |
| NTSC         | Every sixth call left out; pitch about 4% sharp      |
| Plays during | The intro, the instructions, and a game if it's set  |

The player and the tune are placeholders. I don't have GoatTracker set up, so the two things I wanted to confirm
about it are still unconfirmed, and the real player still belongs under the BASIC ROM at `$A000`. The placeholder is
in the main program because it's small. To make room I moved the variables out to `$C100`, so the program now has
about 360 bytes free below `$4000`.

How the voices are shared during a game is a setting, which I decided on 22-12-2026. It's `SoundMode`, and from 0.10.0
it's the SOUND row on the menu.

| Setting           | Voices 1 and 2 | Voice 3     |
|:------------------|:---------------|:------------|
| Music and effects | Bass and lead  | Crash noise |
| Music only        | Bass and lead  | The pad     |
| Effects only      | Both engines   | Crash noise |

With music and effects there are no engine drones and the tune loses its third part. The plan allowed for one engine
on the shared voice at most; I haven't built that, so it's still an option. The round-start engine sweep is skipped
while music plays, but the round waits the same 2.6 seconds. Effects aren't going through a tracker player's effect
channel, since there's no tracker player yet. The demo plays the same as it did before.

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

### The Arenas As Built

From 0.8.0 the game has five arenas, which I decided on 22-12-2026: designed layouts of walls and pillars with no
wedges, played in a set order, all at the full 256×128 blocks.

| # | Arena   | What's in it                                        |
|:--|:--------|:----------------------------------------------------|
| 0 | Classic | The Oric's four random wedges                       |
| 1 | Pillars | Fifteen square pillars, five across and three down  |
| 2 | Bars    | Two broken bars across, with a block between them   |
| 3 | Gates   | Two walls down the arena, each with a gate; a bar   |
| 4 | Corners | Four corner pieces round the middle                 |

![The Pillars arena in the demo's second round, with the pillars on the radar](images/arena-pillars.png)

A designed arena is a list of rectangles, four bytes each, so adding one costs a few bytes and no code. Walls are
four blocks thick and sit on even blocks so the studs come out whole, and nothing is nearer than 48 blocks to a side
wall, because the cycles start 24 blocks in at any height. The assembler checks all three.

Each round moves to the next arena and every game starts on the classic one. The demo runs four rounds, so it shows
the first four. Smaller arenas, including one-screen ones for two players, are left for later, so open question 8
still stands. Several computer cycles, pick-ups and derez aren't started.

The program is nearly full: about 70 bytes were left below `$4000` at 0.8.0, and about 190 once the glow came out in
0.8.2. The next thing of any size needs room made first,
most likely by moving the music or the tables out to the RAM at `$A000`.

The Oric timing budget would go. Cycle speed becomes a number of sixteenths of a pixel per frame, corrected for PAL and
NTSC, so a one-player game is no longer slower than a two-player one and boost can be whatever plays best.

What 0.9.0 built is simpler than that. The budget in `RunTick` stayed and only its costs changed: a game-loop frame
costs the same whoever is playing, the cost comes from the round's level, and a cycle moves 2 pixels at a time. The
first round is 100 pixels a second and each round after is 15 quicker, up to 160. I measured how often the Oric's
game loop can run on a C64 before ticks start to overrun, and about 150 times a second is the limit, which is why
the extra speed comes from the bigger step and not from running the loop more often.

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
| `$A000–$BFFF` | Intro picture data (0.10.0); music later          |
| `$C000–$C0FF` | Hi-score table                                    |
| `$C100–$CFFF` | The variables (from 0.6.0), and arena layouts     |

The arena character set is generated by a small script, since it's 256 variations on one rule. The linker config gets
extra areas for the map, the music and the overflow.

---

## Proposed Phases

| Phase | Scope                                                   | State           |
|:------|:--------------------------------------------------------|:----------------|
| 0     | Project set up, starting build checked                  | Done 21-12-2026 |
| 1     | Test build: block arena, scroll, bottom split           | Done 21-12-2026 |
| 2     | Game logic on the block map; new speed model            | Part done       |
| 3     | Bike sprites, explosion, camera                         | Part done       |
| 4     | Music hook and effect sharing, placeholder tune         | Part done       |
| 5     | Status pane, radar, palettes                            | Part done       |
| 6     | Arenas, several computer cycles, pick-ups, derez        | Part done       |
| 7     | Menus, options, hi-score table and disk saving          | Part done       |
| 8     | Title picture, real music, PAL/NTSC pass                | Proposed        |
| 9     | Release: `.prg`, `.d64`, handbook                       | Proposed        |

### Proposed: Graphics and Sound Export

Not started, and not scheduled against a phase yet. I want to be able to hand the game's graphics and sound to
people helping from outside, and take their work back, without them needing the source or the tools.

What I'd expect it to cover:

- **Graphics out:** the bike sprites, the crash blast and shards, the wall and block characters, the pane's font and
  icons, the menu's logo and trail pieces, and the intro picture, as PNGs at a sensible size with the C64 palette,
  plus the raw data in a form a C64 graphics editor can open.
- **Sound out:** the tune's note data in a readable form, the instrument settings, the effects' settings, and a
  recording of each as a WAV.
- **A way back in:** edited sprites and characters read back into the generated include files, the way
  `make bikes` already does from the drawings in `scripts/make_bikes.py`.
- **One command and one zip**, with a short README for the helper saying what each file is and what the limits are
  (sizes, colours per sprite, voices).

Dork's Dilemma and Tycoon Tex already have a pack like this, so the first step is to see how much of theirs carries
over. Still to decide: which formats the helpers want, and whether music goes out before the real player is chosen
(open question 9).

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

From 0.3.2 the cut is two writes. The first one changes only the vertical scroll, early in line 207 where it shows
nothing and needs no timing. The second turns the picture black and is the timed one. As a single write it had a
fault: with the vertical scroll at 0, a write that slipped a few cycles into line 208 made the VIC count a row too
many, and the pane came out a row too high for that frame. That was the glitching I saw in the pane while riding up
and down. With the scroll set first, a late second write does no harm. I've played the fixed build and the pane
held steady.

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
  (0.3.2 took the risk out of this: the write that's left to be late is the harmless one, and the test holds with
  both sprites parked on the line.)
- Sprites below the arena. With no border at the bottom, a sprite near the lower edge hangs into the black gap. The
  marker is small enough not to matter; a full bike will need clipping.
- A coloured pane. The pane's background has to be black as it stands, because the switch into text mode isn't timed.
- Music. Nothing is playing from the interrupt yet, so its cost isn't in the frame count above.

---

## Phase 2: The Game on the Block Map

The scroll engine has moved out of the test into the game (`src/scroll.s`), and the game's own modules now work in
blocks. The scroll test is still there as a place to try changes to the split on their own.

![The demo on the block arena: player 1 heading right, the wall and a wedge coming into view](images/block-arena.png)

### What Changed

| Part            | Now                                                        |
|:----------------|:-----------------------------------------------------------|
| Arena           | 256×128 blocks, walled, with the four wedges resized       |
| Cycles          | On a block, gliding a pixel at a time toward the next      |
| Turning         | Asked for at any time, taken at the next block             |
| Reversing       | Ignored; on the Oric it was an instant crash               |
| Crash test      | The block being entered, read from the map                 |
| Trails          | Both solid, yellow and cyan; no dotted trail for player 2  |
| Bonus blocks    | The Oric's 6×6 patterns in blocks, so 24 pixels square     |
| Explosion       | The Oric's particles as blocks, in the crasher's colour    |
| Round colour    | Walls red, blue, purple or green; the background is black  |
| Status          | Names, scores, lives and TIME in the pane                  |
| Map             | The whole arena in the pane, with a dot for each cycle     |
| View            | Follows player 1; cuts to player 2 when player 2 crashes   |
| Cycle graphics  | A white box marker until 0.4.0, then the Phase 3 bikes     |

The computer player, the line drawing, the scoring and the sound are the same code as before, working in blocks
through the same three plotting routines.

### The Map in the Pane

The view shows about a third of the arena's width, so the pane has a map of all of it: a 64×32-pixel box in the
round's wall colour, at one pixel to four blocks. Player 1 is a yellow dot and player 2 a cyan one. The dots are
sprites 2 and 3, because a character cell on the text screen can only hold one colour and two dots can land in the
same cell. The map shows positions and the arena's edges only; trails, wedges and bonus blocks aren't on it. It's the
radar I'd pencilled in for Phase 5, brought forward because the game needed it as soon as I played it.

From 0.7.0 the map is a proper radar. Its 8×4 characters are redefined as a small bitmap, as first proposed, and
every block the game sets lights a pixel in it, so the walls, wedges, trails and bonus blocks all show. Nothing is
ever put out until the next round, which is why the crash's flying debris is kept off it. The dots flash. The
characters are still one colour each, so both trails are in the wall colour and only the dots tell the players apart.

The same release did the rest of what Phase 5 could do without new rules. Lives are a row of icons. A round had a
palette of its wall colour and the glow's two colours until the glow came out in 0.8.2, so it's the wall colour
alone again. Three things from the proposal are left: a custom font, boost bars, and raster colour bars. Boost bars need a
boost that runs out, which is a rule change for [open question 5](UNRESOLVED.md). Colour bars behind the pane aren't
possible while its background has to stay black, though its text could be coloured row by row.

The pane also stays on screen between rounds now. It used to blank with the arena while each new round was built.
I took that for the flicker I'd seen when I first played this build, and it wasn't: the real cause was the cut at
line 207, fixed in 0.3.2 and described under Phase 1 above.

### What Phase 2 Hasn't Done

- **The speed model.** The plan put a new one in this phase, but that's open question 11, so the Oric time budget is
  still in charge. A cycle covers a block every four Oric frames it moves in, which makes it about 6 blocks a second
  in the demo and around 10 in a two-player game, 15 when boosting. On a 256-block arena that's slow: over 40 seconds
  to cross it in the demo. Done in 0.9.0: the Oric's timing went and a round has its own pace.
- **Two players.** The view only follows player 1, so player 2 can't see where they are in a two-player game. That
  waits on open question 8.
- **The computer player's judgement.** It still only looks three blocks ahead and turns when it's blocked. In an arena
  this size the two cycles can go a long time without meeting.

### What's Been Checked

From headless VICE captures of the demo on PAL and NTSC: rounds start, both cycles leave trails, crashes are scored
and lives come off, bonus blocks appear, and the pane stays put. A debug build that marks any tick whose work runs
past the frame (`-D CHECK_LATE`) showed one late tick a round and no more.

I've since played it. The scroll is smooth and turning on the grid feels right. The map and the steadier pane came
out of that session and have only been checked from captures so far. The sound and the joysticks are still to try
properly.

---

## Phase 3: The Bikes

The box markers are gone and each cycle is a multicolour sprite. This is the first part of Phase 3; the sprite
explosion and the camera tuning are still to do.

![The eight bike images: both players, four headings each](images/bike-designs.png)

| Part          | Now                                                       |
|:--------------|:----------------------------------------------------------|
| Side view     | 12×8 sprite pixels, 24×8 on screen: six blocks by two     |
| Top view      | 4×20 sprite pixels, 8×20 on screen                        |
| Colours       | White and dark grey shared; yellow or cyan the bike's own |
| Position      | Nose on the cycle's block, body back along its own trail  |
| Crash test    | Unchanged: the block the nose is entering                 |
| Bottom edge   | Lines below raster 207 are left out of the bike's shape   |

I'd meant every heading to be 24 pixels long. A sprite is only 21 lines tall, so the bike seen from above stops at
20, and it's drawn as a top view where the other is a side view.

The drawings are text in `scripts/make_bikes.py`, one character to a sprite pixel, and `make bikes` turns them into
`src/bikes.inc` and the picture above. They're a first pass and I expect to redraw them.

The arena has no border underneath it, so a bike low in the view would hang down over the gap and the pane. Each
bike has its own shape in RAM, copied from the image for its heading with the lines past line 207 left out. It's only
copied again when the heading or the number of lines changes.

A bike is shown while its nose is in view. That means player 2's bike appears and disappears a whole bike at a time
at the left and top edges of the view, where the border would otherwise hide it gradually. I've left that until the
two-player view is decided.

### The Crash

The Oric's explosion, 32 blocks flying out from the crash, looked small on an arena this size. 0.4.1 put a blast, a
flash and a shake on top, and in play that still wasn't enough, so 0.4.2 goes further. It runs for about a second:

| Part   | What it does                                                   |
|:-------|:---------------------------------------------------------------|
| Hit    | Everything stops for four frames with the arena white          |
| Blast  | The bike becomes a ball, then a ring, then sparks, at 48×42    |
| Shards | Four sprites fly out up to 143 pixels, white fading to red     |
| Trail  | The crashed bike's trail burns white down to red and stays red |
| Flash  | Arena and border go white, yellow, orange, red, brown, black   |
| Shake  | The view jumps by up to 7 pixels, easing to 3, then 1, then 0  |
| Noise  | The explosion's noise starts high and falls in pitch           |

![A crash: the ring, the shards on their way out and the flash at red](images/crash-blast.png)

The blast uses the crashed bike's own sprite and the shards use sprites 4 to 7, which nothing else needs yet. More
than two bikes would want those sprites back. The pane neither flashes nor shakes. The blast borrows the bikes' shared
dark grey as its orange, so the other bike's wheels turn orange until it's over. The trail burn is one colour
register, which is why the whole trail goes at once. I've only seen this in captures and can't hear them.

Checked from headless captures on PAL: the bike sits on its trail, both headings draw, and with the view pushed so
player 1 rides along its foot the bike is cut off cleanly at the last arena line with nothing in the gap. I haven't
seen it in motion yet.

---

## Phase 7: The Menu and the Hi-Score Table

Before anything could be added the program needed room: it had about 190 bytes left below `$4000`. The intro
picture's data was the biggest single thing in it at 5,054 bytes, and it's only read when the picture is drawn, so it
moved to the RAM at `$A000`. The file carries it from `$4000` and the game copies it up as it starts.

I chose three things on 22-12-2026: one menu screen with a cursor, a pace setting as the only new option, and a
hi-score table with names that's kept in memory for now.

![The menu as built, with the bikes part way round](images/readme-menu.png)

The menu replaces the instructions screen and keeps the controls on it. The pace setting starts a game two levels
lower or higher on the same ladder of speeds, so every game still ends up at 160 pixels a second. The table is eight
entries as on the Oric, with the Oric's default name, `P.S.S.`.

### Dressing the Menu: Options

The menu as first built was plain text and looked bland next to the game. These four were the mock-ups to choose
from, drawn by `scripts/make_menu_mockups.py`. I picked C with D's logo on 22-12-2026, and that's what 0.10.0 has:
the banded logo, the grid dots, and the bikes riding round to draw the frame. D's grid to the horizon wasn't built.

| Mock-up | What it adds                                        | Cost                    |
|:--------|:----------------------------------------------------|:------------------------|
| A       | Big logo in colour bands, a bike as the cursor      | Small                   |
| B       | A, inside a studded wall like the arena's           | Small                   |
| C       | The two bikes ride round, their trails the frame    | Medium: it's animated   |
| D       | A picture on top: logo over a grid to the horizon   | Largest: a raster split |

![A: a banded logo, trail lines and a bike for the cursor](mockups/menu-a-logo-and-bike-cursor.png)

![B: the same inside a studded wall](mockups/menu-b-studded-wall.png)

![C: the bikes ride round the menu and their trails make the frame](mockups/menu-c-bikes-draw-the-frame.png)

![D: the logo over a grid running to the horizon, bikes crossing it](mockups/menu-d-picture-top.png)

Still to do in this phase: saving the table to disk, which needs the KERNAL banked in for the save and the load, and
a custom font for the menu's text. Volume, starting arena and lives aren't on the menu. I've checked the menu and
the name entry with a scripted test build, since headless VICE can't press keys, but not by hand.

---

## Dressing the Edges

The walls and wedges are bare blocks, and the wedge's 2-in-1 slope shows every step. These are mock-ups of what could
be done about it, drawn by `scripts/make_edge_mockups.py` to the game's real limits. A character's picture can depend
only on its own four blocks, a multicolour pixel is two screen pixels wide, and a character has black, yellow, cyan
and the wall colour. None of it is in the game; which to build is open question 13.

![As it is now: a one-block wall, a stepped wedge and a dot in each character](mockups/0-current.png)

**Wedges at 45°.** Stepped, then with each pair of corner-to-corner blocks drawn as a slope. The double-width pixels
limit how smooth it gets, and the wedge has to start on an even block for the pairs to fall inside characters.

![A 45° wedge, stepped](mockups/1a-wedge-45-stepped.png)
![A 45° wedge with its steps drawn as slopes](mockups/1b-wedge-45-smooth.png)

**A two-block wall with a pattern.** The character that is all wall gets its own 8×8 picture. Bonus blocks would
take the same pattern.

![Wall as panels](mockups/2a-wall-panel.png)
![Wall as a tube](mockups/2b-wall-tube.png)
![Wall as bricks](mockups/2c-wall-brick.png)

**The grid.** Full lines, a dot for every block, or small crosses.

![Grid lines](mockups/3a-grid-lines.png)
![A dot for every block](mockups/3b-grid-block-dots.png)
![Crosses](mockups/3c-grid-cross.png)

**Together.** The panel wall, a smoothed 45° wedge and block dots.

![Panel wall, smoothed 45° wedge and block dots together](mockups/4-combined.png)

### What Was Built

From 0.5.0 the game has the studs, and until 0.8.2 it had the glow as well.

![The game with studded walls, a solid wedge and the glow behind the grid](images/studs-and-glow.png)

Three things came out differently from the mock-up. The mock-up's darker blue isn't a C64 colour, so the glow is
light blue and blue lines on black. The grid stayed as dots, because crosses on every character were far too busy at
full size. And the glow switches off for the first second of a crash, since the shard sprites take the processor
time its colour changes need.

I took the glow out in 0.8.2 after playing with it. It was fixed to the screen at one height and didn't scroll with
the arena, so it read as a stripe across the picture and had nothing to do with the game. It also took a third
interrupt and about 5% of every frame. The studs, the deeper wall and the solid wedges stay.

The outer wall went from 1 block deep to 3 and the wedges were filled in, which is what gives the studs room. The
wedges keep the Oric's random width and depth and weren't changed to 45°.

### Textured Walls

The first set was all lines, so this set goes further. The wall is three blocks deep and the wedge is a solid
triangle, which gives whole characters of wall to carry a texture. The textures use a second colour: cyan for
highlights and black for shadow. Cyan is player 2's trail colour, because the two trail colours are the only spare
ones a character has, so player 2's trail matches the walls' highlights.

![Hollow walls, lit along the inside edge](mockups/5a-neon-outline.png)
![Bevelled studs](mockups/5b-studs.png)
![Pipes, lit from above](mockups/5c-pipes.png)
![Bricks](mockups/5d-bricks.png)
![Riveted plate](mockups/5e-riveted-plate.png)

Two things can go on top of any of them. The background colour can change line by line down the screen, for a glow
behind the grid, and spare sprites can be ornaments that sit on the obstacles:

![Studs with a blue glow behind the grid and crosses for the grid](mockups/5f-studs-with-backdrop.png)
![Studs with a beacon sprite on the wedge's tip and on a bonus block](mockups/5g-studs-with-beacons.png)

What a still can't show is movement. A texture is eight bytes, so rewriting it every few frames would make the walls
pulse or flow for almost nothing.

What can't be done is a different picture in each part of the wall. Every character code is taken up by the collision
data, so there's one texture for solid wall and it repeats. Real pictures have to go where there's no collision: the
pane, which has a whole character set of its own, and the title and menu screens.

