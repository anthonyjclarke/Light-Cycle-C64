# Light Cycle C64 – Open Questions

What I haven't settled yet. When one is answered it moves to Resolved, with the date.

---

## Open

| #  | Question                                                   | Needed by      |
|:---|:-----------------------------------------------------------|:---------------|
| 1  | How big are the bikes?                                     | Phase 3        |
| 2  | Does the crash test stay on the trail or use the bike?     | Phase 3        |
| 3  | Which two colours do both bikes share?                     | Phase 3        |
| 5  | Which of the Oric's rules change, and what gets added?     | Phase 6        |
| 6  | Does the PSS name stay on the intro picture?               | Before release |
| 8  | How do two players share a scrolling arena?                | Phase 3        |
| 9  | Who writes the music, and in what tracker?                 | Phase 4        |
| 10 | How are the SID's three voices shared during a game?       | Phase 4        |
| 11 | Does the Oric timing budget go?                            | Phase 2        |
| 12 | Do the program, disk and repo take the Remix name?         | Before release |

**1.** Multicolour halves the detail across, so the C16's 9×5 side view would be four or five pixels wide. A bigger bike
looks better but covers more of the trails around it.

**2.** Leaving the test as it is means a cycle crashes only when its one-pixel position hits something. With a bigger
bike you'd see it overlap a trail without crashing. The C16 lives with that, but its bikes are small.

**3.** Each sprite has one colour of its own, and two more are shared by every sprite. The own colour would be the
player's.

**1 and 2** are reshaped by choosing the scrolling character arena. Bikes sit on a 4-pixel grid, so a sprite 16 to 20
pixels long suits the trail, and the natural crash test is the block under the bike.

**8.** One-screen arenas for two players, split screen, or a shared view. The plan proposes one-screen arenas first.

**9.** The plan assumes GoatTracker 2. The tunes could be mine, drafted for me to judge by ear, or someone else's with
permission.

**10.** Music on all three voices leaves nothing for engines and crashes. The choices are music on two voices with
effects on the third, no music during play, or a menu setting.

**11.** The budget reproduces the Oric's speeds, including a one-player game being slower than a two-player one. A
plain speed per frame is simpler and fairer, but the game would no longer run at the Oric's pace.

**12.** The program is still `lightcycle-c64.prg`, and the folder and README title are Light Cycle C64.

**6.** The starting code still has the faithful version's intro picture, which is based on the PSS cassette inlay and
carries the PSS logo. For the C16 version I decided on my own picture with no publisher's name.

---

## Resolved

| #  | Question                                              | Answer                          | Date       |
|:---|:------------------------------------------------------|:--------------------------------|:-----------|
| 4  | Does the arena stay hires, or go multicolour as well? | Multicolour characters          | 21-12-2026 |
| 7  | Which playing area: hires, multicolour, or scrolling? | Scrolling character arena       | 21-12-2026 |

Both are subject to the Phase 1 scroll test holding up when I try it by hand ([remix plan](REMIX_PLAN.md)).

---

## Not Tested

The keyboard, joysticks and SID sounds had never been tried by hand when the faithful version was frozen. That's still
the case for the code here.
