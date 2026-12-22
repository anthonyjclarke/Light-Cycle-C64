# Light Cycle C64 Remix

![Release v0.10.0](docs/images/badges/release.svg)
![Platform Commodore 64](docs/images/badges/platform.svg)
![Video PAL and NTSC](docs/images/badges/video.svg)
![Toolchain cc65](docs/images/badges/toolchain.svg)
![Emulator VICE 3.10](docs/images/badges/emulator.svg)
![Status Remix in development](docs/images/badges/status.svg)

![The intro picture, carried over from the faithful version](docs/images/readme-intro.png)
![The demo a few seconds into a round, with the map in the pane](docs/images/readme-demo.png)
![Later in the round: player 1 heading right, the wall and a wedge coming into view](docs/images/block-arena.png)

The intro picture, then the demo as it is now, in VICE: two computer players on the scrolling arena, with the scores,
lives and a map of the whole arena in the pane underneath.

**Light Cycle C64 Remix** is my 1983 Oric game *Light Cycle*, remixed for the Commodore 64. Two cycles race round a
walled arena, each leaving a trail that never fades, and the first to touch anything solid crashes. The remix keeps
that game and stops trying to look like the Oric: the arena scrolls and is several screens across, the cycles are
multicolour sprites, and a soundtrack is planned.

---

## Background

I wrote *Light Cycle* in 1983 on an Oric-1, and Personal Software Services (PSS) published it on cassette. There's a
short summary of that game in [The Oric Original](docs/ORIC_ORIGINAL.md).

Before this project I did a faithful Commodore 64 version, which runs the Oric's game logic routine by routine on a
C64 platform layer. I froze it at 0.3.0 on 21-12-2026 with the menus and the hi-score table still to port, and it
lives with the Oric tape and source in [Light-Cycle-Oric](https://github.com/anthonyjclarke/Light-Cycle-Oric).

The remix started from a copy of that code. Here I want to push the graphics as far as the C64 will go, with a
scrolling arena, proper sprites for the cycles along the lines of the little bikes in my C16 version, and music, and
then expand the game from there. Staying faithful to the Oric is no longer a rule.

---

## Where It's Up To

Phases 0 and 1 are done and Phase 2 is part done. The game runs on the scrolling arena: the trails are built from
4×4-pixel character blocks, the arena is 1024×512 pixels, and the view follows player 1 around it. The scores, lives
and `TIME` sit in a fixed four-row pane under the arena, with a radar in the middle of it that shows the whole arena:
the walls, both trails and where both cycles are. It runs on PAL and NTSC from the one build.

Underneath, the rules and the pace are still the Oric's. The bikes are a first drawing,
and the hi-score table isn't saved to disk yet. The music hook is in, playing a short placeholder tune, and
the menu sets the pace and what a game plays: music and effects, music only or effects only. I've played it by
hand once, on the keyboard: the scroll is smooth and turning on the grid feels right. The joysticks and the sound are
still to check.

| Phase | What                                | State     |
|:------|:------------------------------------|:----------|
| 0     | Project set up from the frozen copy | Done      |
| 1     | The scroll test                     | Done      |
| 2     | The game on the block map           | Part done |
| 3     | Bike sprites, explosion, camera     | Part done |
| 4     | Music hook, placeholder tune        | Part done |
| 5     | Status pane, radar, palettes        | Part done |
| 6     | Arenas, more cycles, pick-ups       | Part done |
| 7     | Menu, pace setting, hi-score table  | Part done |
| 8–9   | Title, real music, release          | Proposed  |

One thing is holding up the rest of Phase 2, and it's mine to decide: how two players share a scrolling arena.
It's question 8 in the [open questions](docs/UNRESOLVED.md). The
[remix plan](docs/REMIX_PLAN.md) has every phase, the decisions and the options I weighed up, and the
[handbook](docs/LIGHT_CYCLE_C64.html) collects all of the docs in one HTML file that opens offline.

---

## Controls

| Control | Player 1 | Player 2      |
|:--------|:---------|:--------------|
| Up      | `2`      | `@`           |
| Down    | `A`      | Right `SHIFT` |
| Left    | `W`      | `:`           |
| Right   | `E`      | `;`           |
| Boost   | `R`      | `L`           |
| Stick   | Port 2   | Port 1        |

Fire on the joystick is boost. Any key on the intro picture brings up the menu. On the menu, `1`, SPACE or fire starts a game
against the computer and `2` starts a two-player game. RUN/STOP ends a game. The volume is fixed at 10 until
the menus are in, each round is quicker than the last up to the fifth, and in a two-player game the view stays with player 1 for now. [How to
Play](docs/GAMEPLAY.md) has the rules, the scoring and what the pane shows.

---

## Building and Running

You'll need cc65 (`ca65` and `ld65`), VICE 3.10 (`x64sc` and `c1541`) and Python 3. On macOS with Homebrew:

```bash
brew install cc65 vice
```

```bash
make run
```

| Command               | Does                                      |
|:----------------------|:------------------------------------------|
| `make`                | Builds `build/lightcycle-c64.prg`         |
| `make run`            | Starts it in VICE, labels in the monitor  |
| `make d64`            | Writes `build/lightcycle-c64.d64`         |
| `make shots`          | Headless screenshots to `build/shots/`    |
| `make docs-html`      | Rebuilds the handbook (needs Node.js 20)  |
| `make run-scrolltest` | Runs the Phase 1 scroll test              |
| `make clean`          | Removes `build/`                          |

[Build and Run](docs/BUILD_AND_RUN.md) has the rest, including the scroll test's options and the docs commands.

---

## What's Here

| Path              | What's there                                 |
|:------------------|:---------------------------------------------|
| `src/`            | The game, ca65 source                        |
| `config/`         | ld65 memory layouts                          |
| `scripts/`        | Screenshots, badges, the handbook builder    |
| `tests/scroll/`   | The Phase 1 scroll test, a separate program  |
| `tests/docs/`     | Handbook tests                               |
| `docs/`           | The handbook and its chapters                |
| `reference/oric/` | The Oric game's source, read-only            |
| `reference/c16/`  | The C16 version's bikes, read-only           |

[Platform layer](docs/PLATFORM_LAYER.md) covers the C64 routines the game calls, and the
[changelog](CHANGELOG.md) has what changed in each version.

---

## The Oric Original

The 1983 game, the tape, its full disassembly and the faithful C64 version are in
[Light-Cycle-Oric](https://github.com/anthonyjclarke/Light-Cycle-Oric). [The Oric Original](docs/ORIC_ORIGINAL.md)
has a summary of it and a table of how the remix differs so far.
