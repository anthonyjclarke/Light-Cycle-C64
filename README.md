# Light Cycle C64 Remix

![Release v0.20.0](docs/images/badges/release.svg)
![Platform Commodore 64](docs/images/badges/platform.svg)
![Video PAL and NTSC](docs/images/badges/video.svg)
![Toolchain cc65](docs/images/badges/toolchain.svg)
![Emulator VICE 3.10](docs/images/badges/emulator.svg)
![Status Remix in development](docs/images/badges/status.svg)

![The intro picture, carried over from the faithful version](docs/images/readme-intro.png)
![The demo a few seconds into a round, with the map in the pane](docs/images/readme-demo.png)
![Later in the round: player 1 has cut across in front of player 2 and turned back](docs/images/block-arena.png)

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

Phases 0 and 1 are done and phases 2 to 7 are each part done. The game runs on the scrolling arena: the trails are
built from 4×4-pixel character blocks, the arena is 1024×512 pixels, and the view follows player 1 around it. The
scores, lives and `TIME` sit in a fixed four-row pane under the arena, with a radar in the middle of it that shows the
whole arena: the walls, both trails and where both cycles are. Two-player games have arenas of their own that fit on
one screen, so both of you can see everything. It runs on PAL and NTSC from the one build.

Underneath, the rules are still the Oric's. The pace is the remix's own and goes up each round. The cycles are sprites
with a sprite blast when one crashes, boost runs out and there are pick-ups to top it up, a bouncer roams the later
rounds, there are five arenas to ride through, and there's a menu with a hi-score table. There's a
tune for the menu and another for the game, and the menu sets the pace and what a game plays: music and effects, music
only or effects only. None of the artwork or sound is final. I've played it on the keyboard, and the effects and both
tunes are good. The joysticks are still to check.

What I haven't settled is in the [open questions](docs/UNRESOLVED.md). The
[remix plan](docs/REMIX_PLAN.md) has every phase and its state, the decisions and the options I weighed up, and the
[handbook](docs/LIGHT_CYCLE_C64.html) collects all of the docs in one HTML file that opens offline.

---

## Instructions

*Written the way it would be on the inlay card, if the remix had come on a cassette. The box is a mock-up, laid out like
my 1985 C16 games, and there's a picture of [the whole card](docs/mockups/cassette-inlay.png) as well.*

![A mock-up of the remix as a boxed C64 cassette, with the tape beside the case](docs/mockups/cassette-boxed.png)

**LIGHT CYCLE: C64 REMIX**

Commodore 64 · 1 or 2 players · Keyboard or joysticks

**You can't stop. You can't go back. All you can do is turn.**

The gates are shut and there are two cycles in the arena. Behind each one runs a solid wall of light, and it stays
there until somebody hits it. Every turn you make leaves less room to ride in, for the other rider and for you. Box
them in before they box you in, and keep some boost for when it goes wrong.

### Loading

Put the disk in the drive and type:

```text
LOAD"LIGHT CYCLE",8
RUN
```

Press RETURN after each line, and wait for `READY.` before typing `RUN`. Your hi-scores stay until you
switch the C64 off.

### Starting a Game

Press any key at the title picture and the menu appears.

| Press            | To                                        |
|:-----------------|:------------------------------------------|
| `1` or SPACE     | Ride against the computer                 |
| `2`              | Ride against a friend                     |
| `D`              | Watch the demo                            |
| `M`              | Choose music, effects or both             |
| Cursor keys      | Move round the menu and change a setting  |
| RETURN           | Start the game or demo the cursor is on   |
| RUN/STOP         | Give up and go back to the menu           |

A joystick in port 2 works the menu too. New riders should set PACE to SLOW. FAST is for people who've done this before.

### Controls

|       | Player 1, yellow | Player 2, cyan |
|:------|:-----------------|:---------------|
| Up    | `2`              | `@`            |
| Down  | `A`              | Right `SHIFT`  |
| Left  | `W`              | `:`            |
| Right | `E`              | `;`            |
| Boost | `R`              | `L`            |
| Stick | Port 2           | Port 1         |

Fire on the joystick is boost. Player 1 starts on the left and player 2 on the right. If you're riding alone, the
computer is player 2.

### The Arena

Against the computer the arena is over three screens wide, and the view follows you round it. Keep an eye on the map at
the bottom of the screen: you're the yellow dot, and the cyan one is coming for you. Two players share a single screen,
so there's nowhere to hide.

There are five layouts for each game and you move on to the next after every crash. The pace goes up each round as well,
until it reaches top speed.

| Look out for      | What it does                                 |
|:------------------|:---------------------------------------------|
| Walls and pillars | Solid. Hit one and you crash                 |
| Trails            | Just as solid, and that includes your own    |
| Flashing blocks   | Land in empty spaces, then stay there        |
| A bolt in a ring  | Safe. Ride over it for half a bar of boost   |
| A spinning blade  | Deadly. It turns at whatever it hits         |

The first round is free of the blade. After that there's always one about, or one on its way. More blocks come in the
later rounds.

### Boost

Hold boost and your cycle goes a third faster. The bar under your lives shows how much is left, and it fills up again
when you let go. Run it right down and boost cuts out until you release the button.

Bolts don't wait for ever. When one starts to blink it's about to go, and another will turn up somewhere else.

### Scoring

You have five lives each. When a cycle crashes, the other rider scores the `TIME` on the clock plus 200, so a long round
is worth more than a short one. When either rider runs out of lives the higher score wins. Beat one of the eight scores
on the hi-score table and you can put your name on it. Against the computer that counts even if you lose, but with two
players it's only for the winner.

### Riding Tips

- Let go of boost just before the bar runs out and it's there again as soon as you need it.
- Take a bolt even when your bar is full. The other rider can't have it then.
- The computer turns toward open space, but it only looks along straight lines. Lead it into a pocket.
- The blade only goes at half your pace, and your trail stops it. Wall it in if you can.
- Ask for your turn slightly early. Your cycle takes it at the next block.

**Written by A.J. Clarke.** The original *Light Cycle* was written for the Oric-1 in 1983.

That's the inlay. [How to Play](docs/GAMEPLAY.md) has the full rules, with the speeds, the timings and how the computer
plays.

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

[The Arenas](docs/ARENAS.md) has a plan of every layout and how they're built.
[Graphics](docs/GRAPHICS.md) and [Sound and Music](docs/SOUND.md) list every picture and sound with the numbers
behind them. [Platform layer](docs/PLATFORM_LAYER.md) covers the C64 routines the game calls, and the
[changelog](CHANGELOG.md) has what changed in each version.
