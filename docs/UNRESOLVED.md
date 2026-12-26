# Light Cycle C64 Remix – Open Questions

What I haven't settled yet about the remix. When one is answered it moves to Resolved, with the date.

---

## Open

| #  | Question                                                   | Needed by      |
|:---|:-----------------------------------------------------------|:---------------|
| 5  | Which of the Oric's rules change, and what gets added?     | Phase 6        |
| 6  | Does the PSS name stay on the intro picture?               | Before release |
| 12 | Do the program, disk and repo take the Remix name?         | Before release |

**5.** Part answered on 22-12-2026: designed arenas of walls and pillars are added, played in a set order, all full size
([remix plan](REMIX_PLAN.md#the-arenas-as-built)). Boost energy was added on 23-12-2026 ([remix
plan](REMIX_PLAN.md#boost-energy-as-built)), and boost pick-ups the same day ([remix
plan](REMIX_PLAN.md#pick-ups-as-built)). The first moving object to avoid, the bouncer, came the same day as
well ([remix plan](REMIX_PLAN.md#the-bouncer-as-built)). Several computer cycles, derez, any other kinds of pick-up and
any other [moving objects](REMIX_PLAN.md#proposed-moving-objects-to-avoid) are still to decide.

**6.** The starting code still has the faithful version's intro picture, which is based on the PSS cassette inlay and
carries the PSS logo. For the C16 version I decided on my own picture with no publisher's name.

**12.** The program is still `lightcycle-c64.prg`, the disk is `LIGHT CYCLE` and the repo is `Light-Cycle-C64`. The
docs already use the full name.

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
| 11 | Does the pace stay on the Oric's timing?              | No, its own, rising by round    | 22-12-2026 |
| 13 | What goes on the walls and the grid?                  | Studs; the glow came out        | 21-12-2026 |
| 8  | How do two players share a scrolling arena?           | They get one-screen arenas      | 23-12-2026 |
| 9  | Who writes the music, and in what tracker?            | Drafted for me, with no tracker | 26-12-2026 |

4 and 7 rested on the Phase 1 scroll test, which held up, and the game has run on the scrolling arena since 0.3.0
([remix plan](REMIX_PLAN.md#phase-1-the-scroll-test)).

On 8, they're built in 0.11.0 ([remix plan](REMIX_PLAN.md#one-screen-arenas-as-built)). Split screen could still come
later. I've played it since and the pace is right. Bonus blocks were too frequent, and from 0.11.1 how often
they come depends on the pace.

On 9, there are two tunes from 0.18.0, played by the remix's own player ([Sound and Music](SOUND.md#the-music)). I've
played it since and the music feels right.

On 10, "both" is the tune on two voices and the crash on the third, with no engine drones. Whether one engine should
share that third voice with the crash is still to try. From 0.10.0 the setting is the SOUND row on
the menu.

On 11, the Oric's speeds were too slow for a scrolling arena even at their fastest. A game starts at 70, 100 or 130
pixels a second, by the menu's PACE setting, and rises to 160. I've played it and the pace is good.

On 13, the studs came in at 0.5.0 with a glow behind the grid, and the glow came out again in 0.8.2. The other mock-ups
are in the [remix plan](REMIX_PLAN.md#dressing-the-edges).

On 1, I'd settled on 24×8 for every heading, but a sprite is only 21 lines tall, so the bike seen from above is 8×20.

---

## Not Tested

The keyboard, joysticks and SID sounds had never been tried by hand when the faithful version was frozen. That's still
the case for the joysticks here. I've played the remix on the keyboard, and the effects, the tunes and typing a
name into the hi-score table are all fine.
