#!/usr/bin/env python3
"""Draw a plan of every arena from the lists of walls in src/arena.s.

  python3 scripts/make_arena_pictures.py

Writes docs/images/arenas/*.png: the five big arenas (one player) and the five one-screen ones (two players).
The walls are read from the source, so the plans can't drift from the game: run `make arenas` after changing a
layout. Player 1's starting line is yellow and player 2's is cyan; a cycle starts somewhere along it.

The classic arena's wedges are random. Its plan has every wedge at the middle of its range.

Standard library only.
"""
import os
import re

from make_bikes import ROOT, save_png

BACK, WALL, GRID, P1, P2 = (0, 0, 0), (110, 100, 230), (45, 45, 60), (255, 255, 70), (126, 243, 214)
BIG = {'pillars': 'Pillars', 'bars': 'Bars', 'gates': 'Gates', 'corners': 'Corners'}
DUEL = {'open': 'DuelOpen', 'pillars': 'DuelPillars', 'bars': 'DuelBars', 'gates': 'DuelGates', 'corners': 'DuelCorners'}


def read(name):
    with open(os.path.join(ROOT, 'src', name)) as f:
        return f.read()


def constants():
    """The numbers in hw.inc and arena.s that the layouts and the starting lines use."""
    values = {}
    for line in (read('hw.inc') + read('arena.s')).splitlines():
        m = re.match(r'(\w+)\s*=\s*([^;]+)', line)
        if m:
            try:
                values[m[1]] = eval(m[2].replace('$', '0x').replace('/', '//'), {}, values)
            except (NameError, SyntaxError):
                pass
    return values


def layout(label, values):
    """The rectangles at a label, with .repeat worked out: (left, top, right, bottom) in blocks."""
    lines = read('arena.s').split('\n%s:' % label, 1)[1].splitlines()
    rects = []

    def run(i, names):
        while True:
            line = lines[i].split(';')[0].strip()
            words = line.split(None, 1)
            if line.startswith('.byte') and '$FF' in line or line.startswith('.endrepeat'):
                return i
            if line.startswith('.repeat'):
                count, name = [w.strip() for w in words[1].split(',')]
                for n in range(int(count)):
                    end = run(i + 1, dict(names, **{name: n}))
                i = end
            elif words and words[0] in ('wall', 'dwall', '.byte'):
                rects.append(tuple(eval(w, {}, dict(values, **names)) for w in words[1].split(',')))
            i += 1

    run(0, {})
    return rects


def plan(name, scale, view, rects, starts, wedges=()):
    """Save the blocks of view (left, top, right, bottom) at scale pixels to a block."""
    left, top, right, bottom = view
    blocks = {}
    for x in range(left, right + 1):
        for y in range(top, bottom + 1):
            if x % 8 == 0 and y % 8 == 0:
                blocks[x, y] = GRID
    for x, y0, y1, colour in starts:
        blocks.update({(x, y): colour for y in range(y0, y1 + 1)})
    for x0, y0, x1, y1 in rects:
        blocks.update({(x, y): WALL for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)})
    for (ax, ay), (bx, by), (cx, cy) in wedges:
        def side(px, py, qx, qy, x, y):
            return (qx - px) * (y - py) - (qy - py) * (x - px)
        for x in range(min(ax, bx, cx), max(ax, bx, cx) + 1):
            for y in range(min(ay, by, cy), max(ay, by, cy) + 1):
                s = [side(ax, ay, bx, by, x, y), side(bx, by, cx, cy, x, y), side(cx, cy, ax, ay, x, y)]
                if min(s) >= 0 or max(s) <= 0:
                    blocks[x, y] = WALL
    pixels = [[blocks.get((left + x // scale, top + y // scale), BACK) for x in range((right - left + 1) * scale)]
              for y in range((bottom - top + 1) * scale)]
    folder = os.path.join(ROOT, 'docs', 'images', 'arenas')
    os.makedirs(folder, exist_ok=True)
    save_png(os.path.join(folder, name + '.png'), pixels)


def main():
    v = constants()
    d = v['WALL_DEPTH'] - 1
    border = [(0, 0, 255, d), (0, 127 - d, 255, 127), (0, 0, d, 127), (255 - d, 0, 255, 127)]
    starts = [(0x18, 8, 119, P1), (0xE7, 8, 119, P2)]
    wedges = [((106, 0), (149, 0), (128, 11)), ((106, 127), (149, 127), (128, 116)),
              ((0, 56), (0, 71), (20, 64)), ((255, 56), (255, 71), (235, 64))]
    plan('classic', 3, (0, 0, 255, 127), border, starts, wedges)
    for name, label in BIG.items():
        plan(name, 3, (0, 0, 255, 127), border + layout(label, v), starts)
    left, top, right, bottom = (v['DUEL_' + side] for side in ('LEFT', 'TOP', 'RIGHT', 'BOTTOM'))
    border = [(left, top, right, top + 1), (left, bottom - 1, right, bottom),
              (left, top, left + 1, bottom), (right - 1, top, right, bottom)]
    starts = [(left + v['DUEL_START'], top + 3, top + 34, P1), (right - v['DUEL_START'], top + 3, top + 34, P2)]
    for name, label in DUEL.items():
        plan('duel-' + name, 8, (left, top, right, bottom), border + layout(label, v), starts)


if __name__ == '__main__':
    main()
