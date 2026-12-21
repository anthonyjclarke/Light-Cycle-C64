# Light Cycle C64

This is my Commodore 64 remix of *Light Cycle*, the two-player light-cycle game I wrote for the Oric-1 in 1983. I've
already done a faithful C64 version, which runs the Oric's game logic routine by routine. That one is finished with, and
this project picks up from a copy of it.

The difference is that I'm no longer trying to stay true to the Oric. I want proper multicolour hardware sprites for the
cycles, along the lines of the little bikes in my C16 version, and then I want to expand the game from there.

**Where it's up to:** the game that runs today is still the faithful version, byte for byte. The first remix code is
a separate test program for the scrolling arena I've decided on, where the trails are built from character blocks and
the view follows your cycle around a world bigger than the screen. The [remix plan](docs/REMIX_PLAN.md) has the
details.

![The starting point: the faithful C64 version's demo in VICE](docs/images/starting-point.png)

---

## Building and Running

You'll need cc65, VICE and Python 3. On macOS with Homebrew:

```bash
brew install cc65 vice
```

```bash
make run
```

| Command      | Does                                                  |
|:-------------|:------------------------------------------------------|
| `make`       | Builds `build/lightcycle-c64.prg`                     |
| `make run`   | Starts it in VICE with the labels in the monitor      |
| `make d64`   | Writes a disk image, `build/lightcycle-c64.d64`       |
| `make shots` | Boots it headless and saves screens to `build/shots/` |
| `make clean` | Removes `build/`                                      |

The scroll test has its own commands:

| Command                 | Does                                              |
|:------------------------|:--------------------------------------------------|
| `make scrolltest`       | Builds `build/scrolltest.prg`                     |
| `make run-scrolltest`   | Starts it in VICE; add `STD=ntsc` for NTSC        |
| `make shots-scrolltest` | Saves PAL and NTSC screens, headless              |

---

## Controls in the Starting Version

| Keys              | Does                                                |
|:------------------|:----------------------------------------------------|
| 2 W E A           | Player 1: up, left, right, down; or joystick port 2 |
| R                 | Player 1 boost (fire on the joystick)               |
| @ : ; Right SHIFT | Player 2: up, left, right, down; or joystick port 1 |
| L                 | Player 2 boost (fire on the joystick)               |
| 1, SPACE or fire  | Start a one-player game against the computer        |
| 2                 | Start a two-player game                             |
| RUN/STOP          | End the game                                        |

There are no menus or hi-score table yet. The volume is fixed at 10 and the speed at 5.

---

## What's Here

| Path              | What's there                                 |
|:------------------|:---------------------------------------------|
| `src/`            | The game, ca65 source                        |
| `config/`         | ld65 memory layout                           |
| `scripts/`        | VICE screen captures                         |
| `tests/scroll/`   | The Phase 1 scroll test, a separate program  |
| `docs/`           | The plan, open questions, the platform layer |
| `reference/oric/` | The Oric game's source, read-only            |
| `reference/c16/`  | The C16 version's bikes, read-only           |

The [remix plan](docs/REMIX_PLAN.md) says what's decided and what comes first, and [open
questions](docs/UNRESOLVED.md) lists what isn't settled. [Platform layer](docs/PLATFORM_LAYER.md) covers the C64
routines the game calls.

The faithful C64 version, the Oric tape and its full disassembly are in
[Light-Cycle-Oric](https://github.com/anthonyjclarke/Light-Cycle-Oric), frozen at 0.3.0.
