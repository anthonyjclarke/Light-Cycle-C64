# The Oric Original

This is a short summary of the 1983 game the remix comes from, kept here for reference. The full story, the tape and
the commented source are in the [Light-Cycle-Oric](https://github.com/anthonyjclarke/Light-Cycle-Oric) repository.

---

## The 1983 Game

I wrote *Light Cycle* in 1983 on an original Oric-1. I wrote the program out by hand on paper and typed it in with
Oric-Mon, my machine code monitor, and Personal Software Services (PSS) of Coventry published it on cassette at
£6.95. It's 100% machine code, for one or two players, and PSS sold it on the *Tron* setting. The release is
catalogued on [Oric.org](https://www.oric.org/software/light_cycle-1432.html).

![The Oric game in play: one screen, line trails, a wedge in each wall](images/oric-game-screen.png)

Two cycles race round a walled arena that fits on one screen, each leaving a trail that never fades, and touching any
lit pixel is a crash. Each wall has a wedge of random size pointing inward, the paper colour is picked at random, and
every so often a new block lands in an empty spot, so the arena slowly fills up. Holding boost makes a cycle go
faster. Player 1 rides against a second player or the computer. When one cycle crashes, the other player scores the
running `TIME` plus 200, each player has five lives, and the higher score at the end earns a place among the eight
*Light Cycle Heroes*.

![The instruction sheet from the PSS cassette](images/oric-cassette-instructions.jpg)

PSS advertised it with the rest of its Oric-1 range. This is the advert, with the *Light Cycle* inlay top left and
the game listed as available soon at £6.95. [*Hopper*](https://github.com/anthonyjclarke/Hopper-Oric) and Oric-Mon
on the same page are mine as well.

![The PSS advert for its Oric-1 range, with the Light Cycle inlay](images/oric-pss-advert.jpg)

---

## The Oric and the Remix Side by Side

The Remix column is the game as it stands now, not where it's heading.

| Part          | Oric original, 1983          | C64 Remix, so far               |
|:--------------|:-----------------------------|:--------------------------------|
| Machine       | Oric-1 and Atmos, 1 MHz 6502 | Commodore 64, PAL and NTSC      |
| Arena         | One 240×200 HIRES screen     | 1024×512 pixels, scrolling      |
| Two players   | The same screen              | One-screen arenas of their own  |
| Layouts       | Four random wedges           | Five arenas, in a set order     |
| Trails        | One-pixel lines              | 4×4-pixel blocks, two colours   |
| Player 2      | Dotted trail                 | Cyan trail                      |
| Cycles        | The end of the trail         | Multicolour sprites             |
| Walls         | A one-pixel frame            | Three blocks of studs           |
| Scores, lives | Status rows under the arena  | A fixed pane with a map         |
| Sound chip    | AY-3-8912                    | SID                             |
| Menus         | Volume, players, speed       | One menu: players, pace, sound  |
| Hi-scores     | Eight Light Cycle Heroes     | Eight, kept in memory           |
| Boost         | As long as it's held         | A bar that drains and refills   |
| Pick-ups      | None                         | Half a bar of boost             |
| Hazards       | All stand still              | A bouncer that roams the arena  |
| Pace          | Set from the menu            | Goes up each round              |
| Computer      | Turns toward the other cycle | Turns to the roomier side       |

The rules and the scoring are still the Oric's underneath. The computer player was too, up to 0.13.0.

---

## Where to Find It

| What                       | Where                                    |
|:---------------------------|:-----------------------------------------|
| The 1983 tape, `CYCLE.TAP` | [Light-Cycle-Oric][oric]                 |
| The commented 6502 source  | `oric/` there; a copy in `reference/`    |
| The faithful C64 version   | `c64/` there, frozen at 0.3.0            |
| The release, adverts       | That repository's docs                   |

[oric]: https://github.com/anthonyjclarke/Light-Cycle-Oric

The Oric source there assembles with cc65 back into a tape that's byte-identical to the original, so it loads in any
Oric emulator. The copy of `game.s` in [`reference/oric/`](../reference/README.md) is the one I work from here, and
it's read-only.
