# Light Cycle C64 Remix – Open Questions

What I haven't settled yet about the remix. When one is answered it moves to Resolved, with the date.

---

## Open

| #  | Question                                                   | Needed by      |
|:---|:-----------------------------------------------------------|:---------------|
| 5  | Which of the Oric's rules change, and what gets added?     | Phase 6        |
| 6  | Does the PSS name stay on the intro picture?               | Before release |
| 8  | How do two players share a scrolling arena?                | Now            |
| 9  | Who writes the music, and in what tracker?                 | Phase 4        |
| 10 | Resolved 0.6.0: a setting for music, effects or both       | –              |
| 11 | Does the Oric timing budget go?                            | Now            |
| 12 | Do the program, disk and repo take the Remix name?         | Before release |
| 13 | Resolved 0.5.0: studded walls and a backdrop glow          | –              |

**8.** One-screen arenas for two players, split screen, or a shared view. The plan proposes one-screen arenas first.

**9.** The plan assumes GoatTracker 2. The tunes could be mine, drafted for me to judge by ear, or someone else's with
permission.
From 0.6.0 a placeholder plays: a small player and a four-bar tune, both there only to get the hook in.

**8** is now holding up two-player games: in 0.3.0 the view only follows player 1.

**11** is holding up the pace: with the Oric budget a cycle takes over 40 seconds to cross the arena in the demo.

**11.** The budget reproduces the Oric's speeds, including a one-player game being slower than a two-player one. A
plain speed per frame is simpler and fairer, but the game would no longer run at the Oric's pace.

**12.** The program is still `lightcycle-c64.prg`, and the folder and README title are Light Cycle C64.

**13.** A character's picture can only depend on its own four blocks, and it has black, yellow, cyan and the wall
colour to use. Within that: 45° wedges drawn as slopes, a two-block wall with a pattern of its own, and grid lines
or more dots in place of the one dot. A second set has textured walls in two colours, a glow behind the grid and
sprite ornaments. The mock-ups are in the [remix plan](REMIX_PLAN.md#dressing-the-edges).

**6.** The starting code still has the faithful version's intro picture, which is based on the PSS cassette inlay and
carries the PSS logo. For the C16 version I decided on my own picture with no publisher's name.

---

## Resolved

| #  | Question                                              | Answer                          | Date       |
|:---|:------------------------------------------------------|:--------------------------------|:-----------|
| 4  | Does the arena stay hires, or go multicolour as well? | Multicolour characters          | 21-12-2026 |
| 7  | Which playing area: hires, multicolour, or scrolling? | Scrolling character arena       | 21-12-2026 |
| 1  | How big are the bikes?                                | 24×8 side on, 8×20 from above   | 21-12-2026 |
| 2  | Does the crash test stay on the trail?                | Yes, the block being entered    | 21-12-2026 |
| 3  | Which two colours do both bikes share?                | White and dark grey             | 21-12-2026 |
| 10 | How are the SID's voices shared during a game?        | A setting: music, effects, both | 22-12-2026 |

4 and 7 are subject to the Phase 1 scroll test holding up when I try it by hand ([remix plan](REMIX_PLAN.md)).

On 10, "both" is the tune on two voices and the crash on the third, with no engine drones. Whether one engine should
share that third voice with the crash is still to try. The setting is on the `M` key on the instructions screen until
the menus are in.

On 1, I'd settled on 24×8 for every heading, but a sprite is only 21 lines tall, so the bike seen from above is 8×20.

---

## Not Tested

The keyboard, joysticks and SID sounds had never been tried by hand when the faithful version was frozen. That's still
the case for the code here.
