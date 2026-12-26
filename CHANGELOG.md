# Changelog

---

## [0.20.0] 26-12-2026 – Demo on the menu

### Added

- DEMO is the third row on the menu, and D starts it from anywhere on there. It still starts by itself after 30 seconds.

### Changed

- The menu's rows moved up a line to make room, and the joysticks line went under the frame with the other help.

### Fixed

- A key or fire tapped during a crash in the demo was missed, because nothing read the keyboard until the next round. It's
  noted now, and the menu comes up when the crash has finished.

---

## [0.19.0] 26-12-2026 – Demo from the menu

### Changed

- Leave the menu alone for 30 seconds and the demo starts, computer against computer. It used to be 15 seconds and then
  the hi-score table first. The table now comes after the demo.
- The waits on the picture, the menu and the table are the same length on NTSC as on PAL. They ran a sixth short.

---

## [0.18.0] 26-12-2026 – Two tunes

### Added

- A tune for the intro picture, the menu and the hi-score table: 24 bars in D minor, 54 seconds before it repeats.
- A faster one for the game, 32 bars in E minor, 51 seconds long, with the drums and bass sharing a voice.

### Changed

- The music player is new. It has patterns that can be moved to another key, instruments with drums, chords, vibrato
  and sweeping pulse widths, and the SID's filter. The tunes are in `src/tunes.inc`.
- The tunes and the table of pitches sit under the BASIC ROM.
- The hi-score table stays in memory until the C64 is switched off. The game starts without the pause to look for a
  disk, and `make run` no longer needs a scores disk.

### Removed

- The four-bar placeholder tune.
- Saving the hi-score table to disk and loading it again, with its messages, to free the memory: about 440 bytes of the
  program, which has about 1,900 left, and 130 under the BASIC ROM.

---

## [0.17.0] 23-12-2026 – The bouncer

### Added

- A bouncer: a spinning blade that rides across the arena in a straight line at half a cycle's pace and turns at
  whatever it hits. Touch it with the bike's nose and you crash. There's one at a time, in one-player and two-player
  games, with a dot for it on the pane's map. It stays for a while, blinks and goes, and another comes later.
- The first arena of each set, Classic and Open, is free of it, so a game's first round is as it was.
- The computer steers round it.

### Changed

- The menu's text and the pictures of the bikes, the pick-up and the bouncer load into the RAM under the BASIC ROM.
  That made about 1,200 bytes of room for the bouncer and leaves about 1,700 free.
- Bonus blocks won't grow on top of the bouncer.
- The hi-score table starts with eight riders, RASTER, SPRITE, VECTOR, TURBO, PIXEL, BLADE, STATIC and GLITCH, in
  place of the Oric's `P.S.S.` on every row. Its heading is now LIGHT CYCLE HEROES, as it was on the Oric.

### Fixed

- Losing to the computer kept you off the hi-score table however good your score was. Against the computer your score
  now counts win or lose. With two players it's still the winner's.

---

## [0.16.0] 23-12-2026 – Boost pick-ups

### Added

- Boost pick-ups: a bolt in a ring that puts half a bar back for whichever cycle gets there first. There's one at a
  time, in one-player and two-player games, with a dot for it on the pane's map. If nobody takes it, it blinks and
  goes, and another turns up somewhere else.
- A rising chime when one's taken, unless the music has all three voices.
- The computer goes for a pick-up when it's within 24 blocks and its bar is under half.

### Changed

- Bonus blocks won't grow on top of a pick-up.

---

## [0.15.0] 23-12-2026 – Boost runs out

### Added

- Each player has a bar of boost in the pane, under their lives. Boosting drains it and it refills by itself, four
  times slower. A full bar is good for 64 blocks and every round starts with one.

### Changed

- When the bar runs out boost stops, and the button has to be let go before it works again.
- The computer has the same bar. It waits until it's three quarters full before it boosts, where it used to boost
  nearly all the time.

### Fixed

- `make run` stopped at `?FILE NOT FOUND`. VICE was looking for the game on the scores disk, so it now puts the game
  straight into memory.

---

## [0.14.0] 23-12-2026 – The hi-score table matches the menu

### Changed

- The hi-score table has the menu's logo with its glint, the grid dots, and the two bikes riding round to draw the
  frame. The rows are closer together to fit inside it.
- First, second and third are gold, silver and bronze, and the rest are grey.
- A new entry flashes whilst the name is typed and until the table goes.
- The bikes stop and disappear for the moment it takes to save to disk, then carry on.

---

## [0.13.0] 23-12-2026 – A smarter computer player

### Changed

- When the way ahead is blocked the computer turns toward whichever side has more room. It used to turn toward the
  other cycle however tight it was there.
- With a clear run it goes after the other cycle, turning across to it when it's further away to the side than ahead.
  The two meet much more often and rounds are shorter.
- It checks all three blocks ahead when something's near, and the block right in front every time. It used to check
  only the third, so it could run into a cycle that had just cut across.

---

## [0.12.0] 23-12-2026 – Hi-scores saved to disk

### Added

- The hi-score table is saved to disk after a name is typed and loaded again when the game starts. It's a file called
  `LC SCORES` on the drive the game loaded from, or drive 8 if it didn't come from a disk.
- The table says SAVED TO DISK, or NOT SAVED. CHECK THE DISK if there's no drive or no disk, or it's write-protected
  or full. The game carries on either way.
- `make run` starts VICE with `build/scores.d64` in drive 8, a blank disk made the first time, so scores last from one
  run to the next.

### Changed

- The game shows LOADING HI-SCORES for a moment before the intro picture.
- `make shots` runs with no disk drive, so the table in the pictures is always the default one.

---

## [0.11.1] 23-12-2026 – Bonus blocks by level, and the trail stays behind

### Added

- A handbook chapter, `docs/ARENAS.md`, with a plan of all ten arenas, how a layout is built and how to add one.
- `scripts/make_arena_pictures.py` and `make arenas`, which draw those plans from the walls in `src/arena.s`.

### Changed

- Bonus blocks depend on the pace. At the slowest there's about 14 seconds between one and the next, and the wait gets
  shorter with each step up to about 1.6 seconds at 160 pixels a second. Before, it was the Oric's 255 frames at every
  pace, which was 3.6 seconds in a slow first round.
- The front of the side-view bike is filled in at trail height. It had a see-through corner that the trail showed
  through.

### Fixed

- The trail showed in front of the bike. A new trail block went on the screen straight away and the bike only moved up
  to it on the next frame. The trail is now drawn once the bike has moved. Crashes are unaffected.
- When a bike turned, its new picture appeared a frame before it was in the right place.
- A bonus block that was still flashing when a round ended carried on into the next round's arena.
- A sweep through all the docs for anything out of date. The Oric comparison still had the menus and hi-scores as not
  in yet, answered questions were still listed as open, and the plan described some finished work as still to do.

---

## [0.11.0] 23-12-2026 – One-screen arenas for two players

### Added

- A two-player game is played in arenas the size of the screen, so both cycles are always in view. The arena is
  76×38 blocks with a wall two blocks thick, which leaves 72×34 to ride in. The view doesn't scroll.
- Five of them in a set order, after the big arenas' ideas: Open, Pillars, Bars, Gates and Corners.
- A `TEST_DUEL` build switch that plays two-player games from a script of turns, since headless VICE can't press keys.

### Changed

- With two players the pane has no map and no dots on it, because the whole arena is on the screen.
- With two players the cycles start 8 blocks in from the arena's edges, and bonus blocks only appear inside it.

One-player games and the demo are unchanged.

---

## [0.10.1] 22-12-2026 – A glint on the logo

### Added

- A white glint crosses the LIGHT CYCLE logo on the menu every 4 seconds, two characters wide.
- Two handbook chapters, `docs/GRAPHICS.md` and `docs/SOUND.md`: every picture and sound in the game, where its data
  comes from and the numbers behind it. The other projects' pages have a player for each sound and a way out to
  CharPad and SpritePad; these don't yet.

### Changed

- The handbook read as repetitive, so each thing now has one home. The chapters run the game as it is (README, How to
  Play, Graphics, Sound), then the plan and how it's built. The README lost its controls table, phase table and
  closing Oric section to the chapters that follow it, and the plan lost the tables and pictures that Graphics, Sound
  and How to Play already have. The plan's Phase 7 section moved to the end, after the earlier phases.
- The plan has two more proposals, neither built: moving objects to avoid, and dressing up the hi-score table.
- The README's "Where It's Up To" said the pace was still the Oric's and the bikes a first drawing. Brought up to date.
- `docs/PLATFORM_LAYER.md` said `GetKey` returns 0 for no key. It returns with the Z flag set.

---

## [0.10.0] 22-12-2026 – Phase 7: the menu and the hi-score table

### Added

- A menu in place of the instructions screen (`src/menu.s`). A cursor moves up and down four rows: one player against
  the computer, two players, PACE and SOUND. Fire or RETURN starts a game or steps a setting, and left and right
  change a setting. The cursor keys and the joystick in port 2 both work it. On the menu, `1`, SPACE, `2` and `M`
  still do what they did.
- The menu's look, which is mock-up C with D's logo: LIGHT CYCLE in big letters banded white, yellow, orange and
  red, the arena's grid dots behind the text, and the two bike sprites riding round the menu so that their trails
  draw its frame. Yellow takes the top and the right, cyan the bottom and the left. The finished frame stays for
  5 seconds and then they ride again.
- `scripts/make_logo.py` and `make logo`, which generate the logo's and the trail's characters into `src/logo.inc`.
- A PACE setting: SLOW, NORMAL or FAST. The first round is 70, 100 or 130 pixels a second, and every game still
  gets quicker each round up to 160.
- A hi-score table of eight entries, kept in memory until power off. A human winner whose score beats an entry types
  a name of up to eight characters, with DEL to go back and RETURN to finish. The table starts with the Oric's
  default name, `P.S.S.`, on every row.
- The table shows for 6 seconds in the attract cycle, between the menu and the demo, and after every played-out
  game.
- The flow follows my Dork's Dilemma and Tycoon Tex remixes. Any key or fire on the intro picture or the table
  brings up the menu, and any key the menu doesn't use goes back to the picture. A game starts from the menu only,
  and a finished or abandoned game comes back to it. Left alone, the picture, the menu and the table show in turn
  and then the demo plays; a key or fire during the demo goes to the menu.
- A `TEST_KEYS` build switch that feeds the menu and the name entry a script of keys, since headless VICE can't
  press any.

### Changed

- The intro picture's data moved out of the main program to the RAM at `$A000`. The file carries it from `$4000` and
  `Start` copies it up before the video memory is set up (the `HIGH` segment in `config/game.cfg`). That freed about
  5,000 bytes, and after this release the program has about 3,800 free below `$4000`.
- The menu stays up for 15 seconds without a key, where the instructions had 10.
- `make shots` takes five pictures: the intro, the menu, the hi-score table and two of the demo.

---

## [0.9.0] 22-12-2026 – The remix's own pace

### Changed

- The Oric's timing has gone. The pace used to come from costs measured on the Oric code, which topped out at about
  44 pixels a second against the computer. A round now has a pace of its own: 100 pixels a second in the first round
  of a game, then 115, 130, 145 and 160, where it stays.
- A cycle moves 2 pixels at a time, not 1 (`MOVE_PIXELS` in `player.s`). The Oric's game loop can't run often enough
  on a C64 to reach these speeds a pixel at a time.
- A one-player game and a two-player game run at the same pace. On the Oric's timing two players were quicker.
- Boost is 1.33 times the round's pace, and the other cycle slows a little whilst one boosts. It was about 1.5 times.
- TIME and the bonus blocks count the game loop's frames, so both run faster as the pace goes up.
- The view can move 6 pixels a frame.

### Fixed

- The speeds in the 0.8.1 and 0.8.3 entries below were four times too high. Speed 5 was about 30 pixels a second,
  speed 3 about 36 and speed 1 about 44.

---

## [0.8.3] 22-12-2026 – Quicker again

### Changed

- The game runs at the Oric's speed 1, its fastest, where 0.8.1 had set it to 3. Against the computer a cycle covers
  about 44 pixels a second on PAL (not the 180 I first wrote here): 23% more than at speed 3 and 46% more than the
  speed 5 it started at.
- The view can move 6 pixels a frame, up from 4, so it keeps up with a boosting cycle.

---

## [0.8.2] 22-12-2026 – The glow bars removed

### Removed

- The backdrop glow, the bars of colour behind the grid that came in with 0.5.0. They were fixed to the screen and
  didn't scroll with the arena, so they read as a stripe across the picture. `IrqGlow`, `SetGlow` and the glow
  colours in the round's palette have gone with them.

### Changed

- The arena is back to two interrupts a frame, `IrqFrame` and `IrqSplit`, which gives back about 5% of each frame.
- A round's palette is its wall colour again.
- The program has about 190 bytes free below `$4000`, up from 70.

---

## [0.8.1] 22-12-2026 – A quicker pace

### Changed

- The game runs at the Oric's speed 3, where it was fixed at 5. Against the computer a cycle covers about 19% more
  ground, around 145 pixels a second on PAL where it was 122, so the arena scrolls past that much faster.
- The view can move 4 pixels a frame, up from 3, so it keeps up with the quicker cycle and catches up sooner after a
  turn.

---

## [0.8.0] 22-12-2026 – Designed arenas

### Added

- Four designed arenas beside the classic one: Pillars, Bars, Gates and Corners. Each is a list of solid rectangles
  of wall in `src/arena.s`, drawn inside the border by the new `DrawArena`. They have no wedges.
- A game plays its arenas in a set order, a new one each round: classic, Pillars, Bars, Gates, Corners, then classic
  again. Every game and the demo start on the classic arena.

### Changed

- `RoundStart` calls `DrawArena` where it called `DrawObstacles`. The classic arena's wedges come out exactly as they
  did: `DrawArena` sets the carry flag for it as `DrawBorder` used to leave it, because `Random` adds the carry in.

---

## [0.7.0] 22-12-2026 – The radar, life icons and palettes

### Added

- The map in the pane is a real radar. Its 32 characters are a 64×32 bitmap, and every block that's set lights its
  pixel, so it shows the walls, the wedges, both trails and the bonus blocks. `RadarClear` wipes it each round.
- The cycles' dots on the map flash, off for four frames in sixteen, so they stand out from the trails.
- A round has a palette: its wall colour and the two colours of the glow. Blue walls get a red glow and green walls
  an orange and brown one; red and purple keep the blue. `SetGlow` sets the glow's colours.

### Changed

- Lives show as a row of small cycle icons, one a life, where the pane had the Oric's icon and a digit. Player 1's
  run from the left and player 2's from the right.
- The map's frame characters have gone: the arena's own wall is the map's edge.
- The crash's flying debris doesn't mark the map (`RadarOff`).

---

## [0.6.0] 22-12-2026 – The music hook

### Added

- The music hook (Phase 4, first part): `MusicInit`, `MusicPlay` and `MusicStop` in the new `src/music.s`. Both frame
  interrupts call `MusicPlay` once a frame while a tune is on. On NTSC every sixth call is left out, so the tempo is
  the same on both.
- A placeholder player and tune behind the hook: a four-bar loop on all three voices, about 7.7 seconds long. It
  plays through the intro picture and the instructions and stops for the demo.
- A sound setting for a game, `SoundMode`: music and effects, music only, or effects only. `M` on the instructions
  screen steps through them and the screen shows which is set. It starts on music and effects.
- With music and effects, the tune plays on voices 1 and 2 and the crash noise has voice 3. There are no engine
  drones while music plays. Music only gives the tune all three voices. Effects only is the sound as it was.
- `-D DEMO_SOUND` when assembling `main.s` leaves the demo's sound on, for checking the modes without a keyboard.
- `docs/ORIC_ORIGINAL.md`: a summary of the 1983 Oric game, a table of how the remix differs so far, and a link to
  the Light-Cycle-Oric repository. It's the handbook's last chapter.
- A Background section in the README.
- The handbook's header has a picture of the two bike sprites (`docs/images/handbook-header.png`, from
  `make handbook-art`). `heroArt` in `docs/handbook.json` names it.
- The PSS advert for its Oric-1 range in the Oric chapter.

### Changed

- The variables (BSS) moved from the end of the program to `$C100`, which frees about 400 bytes below `$4000`.
- `MusicInit` takes the number of voices in X: 3, or 2 to leave voice 3 to the crash.
- `IrqFrame` saves X and Y round its call to `MusicPlay`. The rest of it still uses A only.
- The handbook's sidebar picture shows the two bike sprites where it had the white box markers. It's 352×224, up
  from 224×160, to fit them.
- The handbook's first group is called "The game and the plan". It had the same name as its first chapter.
- The platform layer and open questions chapters have Remix in their titles.

---

## [0.5.0] 21-12-2026 – Studded walls and a glow

### Added

- Wall blocks are drawn as bevelled studs: a cyan highlight along the top and left, the wall colour for the face and
  a black shadow, with a cyan edge wherever wall meets an empty block inside a character. `InitScroll` works the
  256 characters out from one 8-byte tile.
- A backdrop glow behind the grid: the background colour changes line by line for 17 lines from raster 98, in light
  blue and blue lines that thin out going down. It's a third raster interrupt (`IrqGlow`). It switches off during a
  crash's flash and while the shards are flying.

### Changed

- The outer wall is 3 blocks deep, up from 1, so the studs have something to sit on. The playing area is 2 blocks
  smaller on every side.
- The four wedges are solid where they were two lines, and reach 2 blocks further in so they stand as far out from
  the deeper wall as before. Filling them adds a little to the time a round takes to set up.
- Player 2's trail and the walls' highlights are the same cyan, because it's one colour register. When player 2
  crashes, the highlights burn with the trail.

---

## [0.4.2] 21-12-2026 – A crash with more to it

### Changed

- The 0.4.1 crash wasn't impactful enough in play, so there's more of it and it lasts twice as long, about a second.
- Everything stops for four frames on the hit, with the arena white, before anything moves.
- Four shard sprites (sprites 4 to 7, at double size) fly out from the crash, up to 143 pixels, fading from white
  through yellow and orange to red.
- The crashed bike's trail burns white, yellow and orange and ends up red. It stays red until the next round.
- The flash lasts nine ticks in place of four and the shake 26 in place of 14.
- The explosion's noise starts high and falls in pitch. I can't hear the captures, so this is untested.

---

## [0.4.1] 21-12-2026 – A bigger crash

### Added

- The crash has a sprite blast, a flash and a shake on top of the flying blocks. The crashed bike turns into a ball
  that grows into a ring and breaks up into sparks, at double size (48×42 pixels). The arena and border flash white,
  yellow, orange and red over the first four ticks, and the view shakes by up to 7 pixels, dying away over about
  half a second. The pane doesn't flash or shake.
- `ViewShake` in `scroll.s`, and four blast frames worked out by `scripts/make_bikes.py`.
- `scripts/make_edge_mockups.py`, which draws the mock-ups in `docs/mockups/` of ways to dress the arena's edges.
  Nothing in the game uses them yet; it's open question 13. A second set has textured walls in two colours, a
  backdrop glow and sprite ornaments.

### Fixed

- Zero page is cleared at start-up. A game variable was being read before it was set, so the demo played out
  differently whenever a new variable moved the others along. I haven't tracked down which variable it is.

### Changed

- The bikes' dark grey turns orange while a blast is showing, so the other bike's wheels are orange for that half
  second.

---

## [0.4.0] 21-12-2026 – The bikes

### Added

- Each cycle is a multicolour sprite bike in place of the white box marker: 24×8 pixels seen from the side when it's
  heading left or right, 8×20 seen from above when it's heading up or down. Both bikes share white and dark grey, and
  each has its trail's colour as its own.
- `scripts/make_bikes.py` and `make bikes`: the bikes are drawn as text in the script, which writes `src/bikes.inc`
  and `docs/images/bike-designs.png`.
- A `-D BIKE_LOW` debug option in `scroll.s` that keeps player 1 at the foot of the view.

### Changed

- A bike low in the view is cut off at the last arena line, so it never hangs over the gap or the pane.
- The crash test is unchanged: the block the bike's nose is entering. Open questions 1, 2 and 3 are resolved.

### Not Changed Yet

- The explosion is still blocks, and the camera is as it was.
- A bike shows only while its nose is in view, so player 2's can pop in and out at the view's edges.

---

## [0.3.2] 21-12-2026 – The pane glitch

### Fixed

- The pane jumped up a row for single frames while the view scrolled vertically, losing its names row at the top and
  showing nothing in its bottom row. The cut at raster line 207 was one timed write that set the vertical scroll and
  blacked the picture together. With the vertical scroll at 0, a write that slipped into line 208 made the VIC count
  a row too many. The cut is now two writes: the scroll first, where timing doesn't matter, then the blackout. In a
  recording of play, 96 of 1766 frames had the fault. Played again after the fix, the pane held steady.

### Added

- `-D JITTER` and `-D FORCE_YS0` in the scroll test, which reproduce the fault on the old code. With them, and with
  both sprites on the split line, the pane now holds in every sampled frame on PAL and NTSC.

### Changed

- `*.avi` is ignored by git, so VICE recordings saved in the project folder stay out of the repo.

---

## [0.3.1] 21-12-2026 – A map in the pane

### Added

- A map of the whole arena in the middle of the pane: a 64×32-pixel box in the round's wall colour, with a yellow dot
  for player 1 and a cyan dot for player 2. It's one pixel to four blocks, so its edges are the arena's walls. The
  dots are sprites 2 and 3. Trails, wedges and bonus blocks aren't drawn on it.
- `ArenaHide` in `scroll.s`, which blacks the arena out and leaves the pane showing.
- A `-D SPRITES_ON_CUT` option in the scroll test that parks both sprites across the split line, for checking the
  cut.
- The HTML handbook, `docs/LIGHT_CYCLE_C64.html`, built from the Markdown by `make docs-html`. The generator, its
  templates and its tests are the ones from my Light Cycle C16 and Tycoon Tex repositories. `make docs-check` and
  `make test-docs` check it.
- New chapters: How to Play (`docs/GAMEPLAY.md`), Build and Run (`docs/BUILD_AND_RUN.md`) and Maintaining the HTML
  Documentation (`docs/HTML_DOCUMENTATION.md`).
- `make badges`, `make handbook-art` and `make readme-shots`, with README badges and fresh screenshots.

### Changed

- The pane stays up between rounds. Until now the whole screen blanked while each new arena was built and the pane
  was redrawn from scratch, which showed as a flicker. Only the arena goes black now.
- TIME has moved left, next to player 1's score, to make room for the map.
- The README is rewritten round the Remix name, with where the project is up to and a table of the phases.

### Fixed

- The scroll test didn't build after 0.3.0, because `hw.inc` had gained the same names it defined for itself. It now
  takes the map's address and size from `hw.inc`.

---

## [0.3.0] 21-12-2026 – The game on the block arena

### Added

- `src/scroll.s`: the scrolling arena and its fixed status pane, moved in from the scroll test.
- A `-D CHECK_LATE` debug option in `game.s` that turns the border red if a tick's work overruns its frame.

### Changed

- The arena is a 256×128-block map in place of the 240×200 hires bitmap. `PlotXY`, `UnplotPixel` and `PixelSet` keep
  their contracts and work on blocks, so the computer player, line drawing, bonus blocks and explosion run on them
  unchanged apart from sizes.
- Cycles move block to block, gliding a pixel at a time. A turn is taken at the next block and a reversal is ignored.
  The crash test is the block being entered.
- Both trails are solid, yellow for player 1 and cyan for player 2. The Oric's three-pixel arrowhead and player 2's
  dotted trail are gone; each cycle has a marker sprite for now.
- Walls, wedges and start positions are resized for the new arena. The round's random colour is the walls'; the
  background stays black.
- Names, scores, lives and TIME are in the four-row pane under the arena. The side panels are gone.
- The view follows player 1, and cuts to player 2 for player 2's crash.
- The build is no longer byte-identical to the 0.1.0 starting point.

### Not Changed Yet

- The pace still comes from the Oric time budget, which is slow across an arena this size.
- Two-player games run, but player 2 has no view of their own.

---

## [0.2.0] 21-12-2026 – Scroll test

### Added

- `tests/scroll/scrolltest.s`, a standalone test of the scrolling character arena: a 128×64-character block map
  scrolled in eight directions, two wandering cycles with marker sprites, and a fixed four-row pane under the arena.
  Runs on PAL and NTSC. Joystick 2 steers the first cycle.
- `make scrolltest`, `make run-scrolltest` and `make shots-scrolltest`, with `config/scrolltest.cfg` and
  `scripts/capture_scrolltest.py`.

### Changed

- The remix plan now sets out three options for the playing area, the soundtrack approach and a new phase order. The
  scrolling character arena is chosen, and the plan records what the test showed.
- The game in `src/` is unchanged and still builds byte-identical to the 0.1.0 starting point.

---

## [0.1.0] 21-12-2026 – Project set up

### Added

- The starting point, copied from my LightCycle project at its 0.3.0 freeze: the C64 source (`src/`), the memory layout
  (`config/game.cfg`), the VICE capture script and the platform layer chapter. Only comments and paths have changed, and
  the build is byte-identical to the frozen `lightcycle.prg`.
- A `Makefile` for this layout, building `build/lightcycle-c64.prg`.
- Read-only references: the Oric game's source, and the C16 version's bike code and designs, with checksums.
- `README.md`, the remix plan and the open questions.
