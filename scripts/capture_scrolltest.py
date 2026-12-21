#!/usr/bin/env python3
"""Capture VICE screenshots of the Phase 1 scroll test on PAL and NTSC.

  python3 scripts/capture_scrolltest.py [--out DIR]

Boots build/scrolltest.prg in a fresh, headless x64sc for each capture and saves the screen after a fixed number of
CPU cycles. The test steers itself, so the captures are repeatable. Default output: build/shots-scrolltest/.
Standard library only.
"""
import argparse
import os
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
PRG = os.path.join(ROOT, 'build', 'scrolltest.prg')

# Millions of cycles. Boot and autostart take about 2.5 M; a second is about 1 M.
CAPTURES = (4, 8, 13, 21, 34, 55, 89)


def capture(standard, millions, out):
    target = os.path.join(out, '%s-%03d.png' % (standard, millions))
    if os.path.exists(target):
        os.remove(target)
    subprocess.run(['x64sc', '-default', '-' + standard, '-console', '-warp', '-sounddev', 'dummy',
                    '+autostart-delay-random', '-limitcycles', str(millions * 1_000_000),
                    '-exitscreenshot', target, '-autostartprgmode', '1', '-autostart', PRG],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
    if not os.path.exists(target):
        sys.exit('capture failed: ' + target)
    print(os.path.relpath(target, ROOT))


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--out', default=os.path.join(ROOT, 'build', 'shots-scrolltest'))
    args = parser.parse_args()
    if not os.path.exists(PRG):
        sys.exit('%s not found: run make scrolltest first' % os.path.relpath(PRG, ROOT))
    os.makedirs(args.out, exist_ok=True)
    for standard in ('pal', 'ntsc'):
        for millions in CAPTURES:
            capture(standard, millions, args.out)


if __name__ == '__main__':
    main()
