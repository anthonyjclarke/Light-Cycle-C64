# Build and Run

How to build *Light Cycle C64 Remix*, run it in VICE and rebuild its docs.

---

## Requirements

| Tool     | Used for                          | I'm using  |
|:---------|:----------------------------------|:-----------|
| cc65     | `ca65` and `ld65` build the game  | 2.18       |
| VICE     | `x64sc` runs it, `c1541` the disk | 3.10       |
| Python 3 | Screenshots, badges, handbook art | Any recent |
| Node.js  | The handbook, 20 or later         | 26         |

On macOS with Homebrew:

```bash
brew install cc65 vice
```

Python and Node are only needed for the screenshots and the docs. The Python scripts use the standard library alone.

---

## Building

```bash
make
```

This assembles everything in `src/` and links `build/lightcycle-c64.prg`, with a map file and a label file beside it.
`config/game.cfg` is the memory layout. `basic_stub.s` and `main.s` link first so that `Start` lands at `$080D`, where
the BASIC line's `SYS 2061` points. The program has to stay below `$4000`, because the VIC's graphics live in bank 1
from there up. Its variables aren't in the file and sit at `$C100`.

The game works out for itself whether it's on a PAL or an NTSC machine, so there's one build for both.

---

## Running

```bash
make run
```

`make run` starts the game in `x64sc` with the build's labels loaded into the VICE monitor, so routines can be found
by name there. It uses whatever video standard VICE is set to. To try the other one, run VICE directly:

```bash
x64sc -ntsc -autostart build/lightcycle-c64.prg
```

`make run` also puts `build/scores.d64` in drive 8 for the hi-score table to be saved on. It's a blank disk made the
first time and then left alone, so your scores are still there after a rebuild. `make clean` deletes it.

### The Disk

```bash
make d64
```

This writes `build/lightcycle-c64.d64` with the game on it as `LIGHT CYCLE`. Load it with `LOAD"LIGHT CYCLE",8` and
`RUN`. The hi-score table is saved on the same disk. `make d64` makes the disk afresh whenever the game has changed,
and any scores on it go.

### Screenshots

```bash
make shots
```

`make shots` boots the game headless at full speed five times and saves a screen from each to `build/shots/`: the
intro picture, the menu, the hi-score table and two moments from the demo. Each is taken at a fixed cycle count, and
the demo starts from a fixed random seed, with no disk drive attached, so the pictures come out the same every run
until the game changes.

VICE can't press the C64's keys from the command line, so a headless run only ever sees the picture, the menu, the
table and the demo. A screenshot shows that the game started and drew what it should. It isn't a play-through.

For the menu and the name entry there's a build switch, `TEST_KEYS`. Assemble `main.s` and `menu.s` with
`-D TEST_KEYS` and the program skips the intro, puts two scores on the table, and feeds the name entry and the menu a
script of keys, one every half second. It's only for checking those screens from screenshots.

`TEST_DUEL` does the same for two-player games. Assemble `main.s` with `-D TEST_DUEL` and the program goes straight
into one, with both cycles turning from a script, and starts another when it ends.

`make bikes` turns the bike drawings in `scripts/make_bikes.py` into `src/bikes.inc` and
`docs/images/bike-designs.png`, along with the four frames of the crash blast. Run it after changing a drawing, then
`make`.

`make logo` does the same for the menu: `scripts/make_logo.py` writes the logo's and the trail's characters to
`src/logo.inc`.

`make arenas` draws the plans in [The Arenas](ARENAS.md) from the walls in `src/arena.s`. Run it after changing a
layout.

```bash
make readme-shots
```

`make readme-shots` takes the same shots and copies them into `docs/images/` for the README and the handbook. I check
them by eye afterwards, because any change to the game moves what's on screen at those moments. `make badges` redraws
the README's badges from the list in `scripts/make_badges.py`.

---

## The Scroll Test

`tests/scroll/scrolltest.s` is a separate program, the Phase 1 test of the scrolling arena and its pane. I've kept it
as the place to try changes to the screen split on their own, away from the game.

| Command                 | Does                                        |
|:------------------------|:--------------------------------------------|
| `make scrolltest`       | Builds `build/scrolltest.prg`               |
| `make run-scrolltest`   | Starts it in VICE; add `STD=ntsc` for NTSC  |
| `make shots-scrolltest` | Saves PAL and NTSC screens, headless        |

Joystick 2 steers the first cycle. The [remix plan](REMIX_PLAN.md#phase-1-the-scroll-test) says what the test showed.

It has assembly options for checking the split, set with `-D` on the `ca65` line:

| Option            | Does                                             |
|:------------------|:-------------------------------------------------|
| `SHOW_RASTERTIME` | Colours the border while the main loop works     |
| `SHOW_CUT`        | Shows in the border where the timed write lands  |
| `SPRITES_ON_CUT`  | Parks both sprites across the split line         |
| `JITTER`          | Varies the split interrupt's timing each frame   |
| `FORCE_YS0`       | Holds the vertical scroll at 0                   |

The last three together are the worst case for the split, and the one to run after changing the interrupt. The pane
should come out the same in every frame.

The game has two of its own. `CHECK_LATE` in `game.s` turns the border red if a tick's work overruns its frame, and
`BIKE_LOW` in `scroll.s` keeps player 1 at the foot of the view, to check the bikes are cut off at the last arena line.

---

## The Handbook

```bash
make docs-html
```

This rebuilds `docs/LIGHT_CYCLE_C64.html` from the Markdown. [Maintaining the HTML
Documentation](HTML_DOCUMENTATION.md) has the details, the watcher and the freshness check.

---

## Cleaning Up

```bash
make clean
```

This removes `build/`. The files in `reference/` are read-only and never touched by the build. Check them with:

```bash
cd reference && shasum -a 256 -c SHA256SUMS
```
