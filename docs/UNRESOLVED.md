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
| 11 | Resolved 0.9.0: the Oric timing went, pace rises by round  | –              |
| 12 | Do the program, disk and repo take the Remix name?         | Before release |
| 13 | Resolved 0.5.0: studded walls (the glow went in 0.8.2)     | –              |

**5.** Part answered on 22-12-2026: designed arenas of walls and pillars are added, played in a set order, all full
size ([remix plan](REMIX_PLAN.md#the-arenas-as-built)). Several computer cycles, pick-ups, derez and boost energy are
still to decide.

**8.** One-screen arenas for two players, split screen, or a shared view. The plan proposes one-screen arenas first.

**9.** The plan assumes GoatTracker 2. The tunes could be mine, drafted for me to judge by ear, or someone else's with
permission.
From 0.6.0 a placeholder plays: a small player and a four-bar tune, both there only to get the hook in.

**8** is now holding up two-player games: in 0.3.0 the view only follows player 1.

**11.** Resolved in 0.9.0. The Oric's speeds were too slow for a scrolling arena even at its fastest setting, so the
pace is now the remix's own: 100 pixels a second in the first round, rising to 160 by the fifth. The numbers are a
first go and want tuning by play.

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
