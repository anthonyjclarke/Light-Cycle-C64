# Light Cycle C64 - build, run and package
#
#   make          build/lightcycle-c64.prg
#   make d64      disk image
#   make run      start it in VICE, labels loaded into the monitor
#   make shots    headless boot in VICE, screenshots to build/shots/
#   make clean    remove build/
#
# The Phase 1 scroll test (tests/scroll/) is a separate program:
#
#   make scrolltest        build/scrolltest.prg
#   make run-scrolltest    start it in VICE (add STD=ntsc for NTSC)
#   make shots-scrolltest  headless PAL and NTSC screenshots to build/shots-scrolltest/
#
# Needs cc65 (ca65, ld65), VICE (x64sc, c1541) and Python 3.

NAME   := lightcycle-c64
PRG    := build/$(NAME).prg
D64    := build/$(NAME).d64
CFG    := config/game.cfg

# basic_stub must link first so main's CODE starts at $080D (SYS 2061)
SOURCES := basic_stub.s main.s intro.s game.s player.s ai.s arena.s explosion.s bonus.s score.s hud.s oric_tables.s \
           platform.s video.s plot.s timing.s input.s sound.s zp.s
OBJECTS := $(addprefix build/obj/,$(SOURCES:.s=.o))
INCLUDES := $(wildcard src/*.inc)

.PHONY: all d64 run shots clean scrolltest run-scrolltest shots-scrolltest

all: $(PRG)

build/obj:
	mkdir -p $@

build/obj/intro.o: src/intro.rle

build/obj/%.o: src/%.s $(INCLUDES) | build/obj
	ca65 -I src --bin-include-dir src -g -o $@ $<

$(PRG): $(OBJECTS) $(CFG)
	ld65 -C $(CFG) -m build/$(NAME).map -Ln build/$(NAME).lbl -o $@ $(OBJECTS)

d64: $(D64)
$(D64): $(PRG)
	c1541 -format "light cycle c64,lc" d64 $@ -write $(PRG) "light cycle" >/dev/null

run: $(PRG)
	x64sc -moncommands build/$(NAME).lbl -autostart $(PRG)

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

clean:
	rm -rf build
