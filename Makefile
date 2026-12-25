# Light Cycle C64 - build, run and package
#
#   make          build/lightcycle-c64.prg
#   make d64      disk image
#   make run      start it in VICE, labels loaded into the monitor, with build/scores.d64 in drive 8
#   make shots    headless boot in VICE, screenshots to build/shots/
#   make clean    remove build/
#
#   make docs-html     docs/LIGHT_CYCLE_C64.html from the Markdown (docs/HTML_DOCUMENTATION.md)
#   make docs-watch    the same, again on every change
#   make docs-check    fail if the saved handbook is stale
#   make test-docs     the handbook tests
#   make handbook-art  the handbook's sidebar picture and tab icon
#   make badges        the README badges
#   make bikes         src/bikes.inc and the preview picture, from the drawings in scripts/make_bikes.py
#   make arenas        the arena plans in docs/images/arenas/, from the walls in src/arena.s
#   make logo          src/logo.inc, the menu's logo and trail characters
#   make readme-shots  make shots, copied into docs/images/
#
# The Phase 1 scroll test (tests/scroll/) is a separate program:
#
#   make scrolltest        build/scrolltest.prg
#   make run-scrolltest    start it in VICE (add STD=ntsc for NTSC)
#   make shots-scrolltest  headless PAL and NTSC screenshots to build/shots-scrolltest/
#
# Needs cc65 (ca65, ld65), VICE (x64sc, c1541) and Python 3. The docs need Node.js 20 or later.

NAME   := lightcycle-c64
PRG    := build/$(NAME).prg
D64    := build/$(NAME).d64
SCORES := build/scores.d64
CFG    := config/game.cfg

# basic_stub must link first so main's CODE starts at $080D (SYS 2061)
SOURCES := basic_stub.s main.s menu.s intro.s music.s game.s player.s ai.s arena.s explosion.s bonus.s pickup.s bouncer.s score.s hud.s oric_tables.s \
           platform.s video.s plot.s scroll.s timing.s input.s sound.s disk.s zp.s
OBJECTS := $(addprefix build/obj/,$(SOURCES:.s=.o))
INCLUDES := $(wildcard src/*.inc)

NODE   ?= node
PYTHON ?= python3

.PHONY: all d64 run shots clean scrolltest run-scrolltest shots-scrolltest \
        docs-html docs-watch docs-check test-docs handbook-art badges bikes arenas logo readme-shots

all: $(PRG)

build/obj:
	mkdir -p $@

build/obj/intro.o: src/intro.rle
build/obj/menu.o: src/logo.inc

build/obj/%.o: src/%.s $(INCLUDES) | build/obj
	ca65 -I src --bin-include-dir src -g -o $@ $<

$(PRG): $(OBJECTS) $(CFG)
	ld65 -C $(CFG) -m build/$(NAME).map -Ln build/$(NAME).lbl -o $@ $(OBJECTS)

d64: $(D64)
$(D64): $(PRG)
	c1541 -format "light cycle c64,lc" d64 $@ -write $(PRG) "light cycle" >/dev/null

# A blank disk for the hi-score table, made once and then left alone, so scores last from run to run.
$(SCORES): | build/obj
	c1541 -format "lc scores,lc" d64 $@ >/dev/null

# Mode 1 puts the program straight into memory. VICE's default starts it from a disk of its own in drive 8, which
# clashes with the scores disk (?FILE NOT FOUND).
run: $(PRG) $(SCORES)
	x64sc -moncommands build/$(NAME).lbl -8 $(SCORES) -autostartprgmode 1 -autostart $(PRG)

shots: $(PRG)
	python3 scripts/capture_screens.py

# Phase 1 scroll test
TEST_PRG := build/scrolltest.prg
STD      ?= pal

scrolltest: $(TEST_PRG)
$(TEST_PRG): tests/scroll/scrolltest.s config/scrolltest.cfg src/hw.inc | build/obj
	ca65 -I src -g -o build/obj/scrolltest.o tests/scroll/scrolltest.s
	ld65 -C config/scrolltest.cfg -m build/scrolltest.map -Ln build/scrolltest.lbl -o $@ build/obj/scrolltest.o

run-scrolltest: $(TEST_PRG)
	x64sc -$(STD) -moncommands build/scrolltest.lbl -autostart $(TEST_PRG)

shots-scrolltest: $(TEST_PRG)
	python3 scripts/capture_scrolltest.py

# The HTML handbook
docs-html:
	$(NODE) scripts/build_docs.mjs

docs-watch:
	$(NODE) scripts/build_docs.mjs --watch

docs-check:
	$(NODE) scripts/build_docs.mjs --check

test-docs:
	$(NODE) --test tests/docs/test_docs.mjs

handbook-art:
	$(PYTHON) scripts/make_handbook_art.py

badges:
	$(PYTHON) scripts/make_badges.py

bikes:
	$(PYTHON) scripts/make_bikes.py

arenas:
	$(PYTHON) scripts/make_arena_pictures.py

# The demo plays the same way every run, but check the pictures after any change to the game.
readme-shots: shots
	cp build/shots/intro.png docs/images/readme-intro.png
	cp build/shots/menu.png docs/images/readme-menu.png
	cp build/shots/hiscores.png docs/images/readme-hiscores.png
	cp build/shots/demo-early.png docs/images/readme-demo.png
	cp build/shots/demo-later.png docs/images/block-arena.png

logo:
	$(PYTHON) scripts/make_logo.py

clean:
	rm -rf build
