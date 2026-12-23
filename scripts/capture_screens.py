#!/usr/bin/env python3
"""Capture VICE screenshots of the C64 build at fixed points in time.

  python3 scripts/capture_screens.py [--out DIR] [--only NAME]

Each capture boots build/lightcycle-c64.prg in a fresh, headless x64sc (warp, no sound, default settings) and saves
the screen after a fixed number of CPU cycles. Fixed cycle counts, with VICE's random autostart delay turned off,
make the captures repeatable: nothing in the harness depends on input or on the wall clock. Default output:
build/shots/. Standard library only.
"""
import argparse
import os
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
PRG = os.path.join(ROOT, 'build', 'lightcycle-c64.prg')

# name: (cycles, what it shows). Boot and autostart take ~2.5 M cycles; then the attract cycle runs untouched:
# the intro picture for 8 s, the menu for 15 s, the hi-score table for 6 s, then demo mode (fixed random seed, so
# repeatable).
CAPTURES = {
    'intro': (4_000_000, 'The intro picture after the cassette inlay'),
    'menu': (14_000_000, 'The menu'),
    'hiscores': (30_500_000, 'The hi-score table, its frame nearly drawn'),
    'demo-early': (35_500_000, 'Demo mode: the first round, a few seconds in'),
    'demo-later': (51_500_000, 'Demo mode: later in the round, the view scrolled across the arena'),
}


def capture(name, cycles, out):
    target = os.path.join(out, name + '.png')
    if os.path.exists(target):
        os.remove(target)
    # No drive, so the hi-score table is always the default one.
    subprocess.run(['x64sc', '-default', '-drive8type', '0', '-console', '-warp', '-sounddev', 'dummy', '+autostart-delay-random',
                    '-limitcycles', str(cycles), '-exitscreenshot', target,
                    '-autostartprgmode', '1', '-autostart', PRG],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
    if not os.path.exists(target):
        sys.exit('capture failed: ' + name)
    print('%-14s %s' % (name, os.path.relpath(target, ROOT)))


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--out', default=os.path.join(ROOT, 'build', 'shots'))
    parser.add_argument('--only', choices=sorted(CAPTURES))
    args = parser.parse_args()
    if not os.path.exists(PRG):
        sys.exit('%s not found: run make first' % os.path.relpath(PRG, ROOT))
    os.makedirs(args.out, exist_ok=True)
    for name, (cycles, _) in CAPTURES.items():
        if args.only in (None, name):
            capture(name, cycles, args.out)


if __name__ == '__main__':
    main()
