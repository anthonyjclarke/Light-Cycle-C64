# Changelog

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
