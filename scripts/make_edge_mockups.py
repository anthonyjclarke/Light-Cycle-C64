#!/usr/bin/env python3
"""Draw mock-ups of ways to dress the arena's edges, for choosing between by eye.

  python3 scripts/make_edge_mockups.py

Writes docs/mockups/*.png. Each picture is a 304x80-pixel piece of the arena, three times size: the top
wall, a wedge, a trail and a bike. They keep to what the game can really show. A character is four
blocks and its code is the collision data, so a character's picture can depend only on its own four
blocks; a multicolour pixel is two screen pixels wide; and a character has black, yellow, cyan and the
round's wall colour to use. Standard library only.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_bikes import COLOURS, ROOT, bikes, draw, save_png  # noqa: E402

BLACK, YELLOW, CYAN, WALL = (0, 0, 0), (255, 255, 70), (126, 243, 214), (184, 62, 201)
INK = {0: BLACK, 1: YELLOW, 2: CYAN, 3: WALL}
CW, CH = 38, 10                 # characters
BW, BH = CW * 2, CH * 2         # blocks
SCALE = 3


def arena(thick, slope):
    """The block map: a top wall `thick` blocks deep, a wedge whose arms run `slope` blocks across for
    each block down, and player 1's trail."""
    m = [[0] * BW for _ in range(BH)]
    for y in range(thick):
        m[y] = [3] * BW
    left, depth = 10 + (thick & 1 if slope == 1 else 0), 8     # a 45-degree arm has to pair up inside characters
    for i in range(depth):
        for k in range(slope):
            m[thick + i][left + i * slope + k] = 3
            m[thick + i][left + 2 * depth * slope - 1 - i * slope - k] = 3
    for x in range(0, 27):
        m[15][x] = 1
    return m


def solid(states, grid):
    """A character's 4x8 multicolour pixels from its four blocks (TL, TR, BL, BR): as the game is now."""
    px = [[BLACK] * 4 for _ in range(8)]
    for i, s in enumerate(states):
        if s:
            for y in range(4):
                for x in range(2):
                    px[(i // 2) * 4 + y][(i % 2) * 2 + x] = INK[s]
    grid(px, states)
    return px


def grid_dot(px, states):
    if not states[0]:
        px[0][0] = WALL


def grid_lines(px, states):
    """A line along the top and down the left of every empty block's share of the character."""
    for i, s in enumerate(states):
        if not s and i < 2:
            px[0][(i % 2) * 2] = px[0][(i % 2) * 2 + 1] = WALL
    for i in (0, 2):
        if not states[i]:
            for y in range(4):
                px[(i // 2) * 4 + y][0] = WALL


def grid_dotted(px, states):
    if not states[0]:
        px[0][0] = WALL
    if not states[1]:
        px[0][2] = WALL
    if not states[2]:
        px[4][0] = WALL


def grid_cross(px, states):
    if not states[0]:
        px[0][0] = px[0][1] = px[1][0] = WALL
    if not states[1]:
        px[0][3] = WALL
    if not states[2]:
        px[7][0] = WALL


def smooth(base):
    """As `base`, but a character holding just two wall blocks corner to corner is drawn as a slope."""
    def style(states, grid):
        if states == (3, 0, 0, 3) or states == (0, 3, 3, 0):
            px = [[BLACK] * 4 for _ in range(8)]
            for y in range(8):
                for x in range(4):
                    d = (x + 0.5) * 2 - (y + 0.5) if states[0] else (3.5 - x) * 2 - (y + 0.5)
                    if abs(d) < 2.6:
                        px[y][x] = WALL
            return px
        return base(states, grid)
    return style


def wall_art(pattern):
    """As solid, but the character that is all wall gets an 8-line pattern of its own."""
    art = [[WALL if c == '#' else BLACK for c in row] for row in pattern]

    def style(states, grid):
        if states == (3, 3, 3, 3):
            return [row[:] for row in art]
        return solid(states, grid)
    return style


PANEL = ['####', '#..#', '#..#', '#..#', '#..#', '#..#', '####', '....']
TUBE = ['####', '....', '####', '####', '####', '####', '....', '####']
BRICK = ['###.', '###.', '###.', '....', '#.##', '#.##', '#.##', '....']


# ---- themed walls
#
# A themed wall is three blocks deep and the wedge is a solid triangle, so there are whole characters of
# wall to carry a texture and half characters along the inside edge to carry a rim. Each theme is a
# function of a pixel's place in its character and how far it is from an empty block in that same
# character, which is all a character's picture can know.

def themed_arena():
    m = [[0] * BW for _ in range(BH)]
    for y in range(3):
        m[y] = [3] * BW
    for i in range(9):                              # a solid 45-degree wedge hanging from the wall
        for x in range(11 + i, 29 - i):
            m[3 + i][x] = 3
    for y in range(8, 12):                          # a bonus block, 6 blocks square in the game; 4 here
        for x in range(50, 54):
            m[y][x] = 3
    for x in range(0, 27):
        m[15][x] = 1
    for x in range(44, BW):
        m[17][x] = 2
    return m


def edge_distance(states, x, y):
    """Screen pixels from multicolour pixel (x, y) of a character to its nearest empty block, or 99."""
    best = 99
    for i, s in enumerate(states):
        if s:
            continue
        bx0, by0 = (i % 2) * 4, (i // 2) * 4        # the empty block, in screen pixels
        px, py = x * 2 + 1, y + 0.5
        dx = max(bx0 - px, 0, px - (bx0 + 4))
        dy = max(by0 - py, 0, py - (by0 + 4))
        best = min(best, max(dx, dy))
    return best


def theme(tile, rim=1):
    """Wall blocks take their pixels from an 8-line tile, in '#' the wall colour, 'c' cyan for
    highlights and '.' black for shadow, with a cyan edge `rim` pixels deep wherever the wall meets
    an empty block inside the character. Cyan is player 2's trail colour, the same register; a
    character can use it for anything."""
    ink = {'#': WALL, 'c': CYAN, '.': BLACK}

    def style(states, grid):
        px = solid(states, grid)
        for y in range(8):
            for x in range(4):
                if states[(y // 4) * 2 + x // 2] == 3:
                    px[y][x] = CYAN if edge_distance(states, x, y) < rim else ink[tile[y][x]]
        return px
    return style


NEON = theme(['....'] * 8, rim=2)                                               # hollow, lit along its edge
STUDS = theme(['cccc', 'c##.', 'c##.', 'c##.', 'c##.', 'c##.', 'c##.', '....'])  # bevelled blocks
PIPES = theme(['....', 'cccc', 'cccc', '####', '####', '####', '....', '....'])  # round bars, lit from above
BRICKS = theme(['ccc.', '###.', '###.', '....', 'c.cc', '#.##', '#.##', '....'])
PLATE = theme(['c###', '####', '##c#', '####', '####', '#c##', '####', '###.'])  # plate with rivets

# A sprite ornament, drawn like the bikes: W white, C cyan, G the wall colour.
BEACON = """
....WW......
...WCCW.....
..WCCCCW....
..WCWWCW....
..WCWWCW....
..WCCCCW....
...WCCW.....
....GG......
....GG......
...GGGG.....
"""


def render(name, m, style, grid=grid_dot, bike=True, glow=None, beacons=()):
    px = [[BLACK] * (CW * 8) for _ in range(CH * 8)]          # screen pixels
    for cy in range(CH):
        for cx in range(CW):
            states = (m[cy * 2][cx * 2], m[cy * 2][cx * 2 + 1], m[cy * 2 + 1][cx * 2], m[cy * 2 + 1][cx * 2 + 1])
            for y, row in enumerate(style(states, grid)):
                for x, colour in enumerate(row):
                    if colour == BLACK and glow:
                        colour = glow(cy * 8 + y)             # the background colour, changed line by line
                    px[cy * 8 + y][cx * 8 + x * 2] = px[cy * 8 + y][cx * 8 + x * 2 + 1] = colour
    big = [[px[y // SCALE][x // SCALE] for x in range(CW * 8 * SCALE)] for y in range(CH * 8 * SCALE)]
    for x, y in beacons:
        COLOURS['G'] = WALL
        draw(big, BEACON.strip().splitlines(), x, y, CYAN, SCALE)
        COLOURS['G'] = (80, 80, 80)
    if bike:
        draw(big, bikes()[1][1], 26 * 4 + 4 - 24, 15 * 4 - 2, YELLOW, SCALE)
    save_png(os.path.join(ROOT, 'docs', 'mockups', name + '.png'), big)


def main():
    render('0-current', arena(1, 2), solid)
    render('1a-wedge-45-stepped', arena(1, 1), solid)
    render('1b-wedge-45-smooth', arena(1, 1), smooth(solid))
    render('2a-wall-panel', arena(2, 2), wall_art(PANEL))
    render('2b-wall-tube', arena(2, 2), wall_art(TUBE))
    render('2c-wall-brick', arena(2, 2), wall_art(BRICK))
    render('3a-grid-lines', arena(1, 2), solid, grid_lines)
    render('3b-grid-block-dots', arena(1, 2), solid, grid_dotted)
    render('3c-grid-cross', arena(1, 2), solid, grid_cross)
    render('4-combined', arena(2, 1), smooth(wall_art(PANEL)), grid_dotted)

    t = themed_arena()
    render('5a-neon-outline', t, NEON)
    render('5b-studs', t, STUDS)
    render('5c-pipes', t, PIPES)
    render('5d-bricks', t, BRICKS)
    render('5e-riveted-plate', t, PLATE)
    blue, dark = (72, 58, 170), (36, 29, 85)
    horizon = lambda y: blue if y in (24, 26, 29, 33) else dark if y in (25, 27, 28, 30, 31, 34, 36, 39, 43) else BLACK
    render('5f-studs-with-backdrop', t, STUDS, grid_cross, glow=horizon)
    render('5g-studs-with-beacons', t, STUDS, beacons=[(19 * 4 - 8, 12 * 4 + 1), (51 * 4 - 2, 5 * 4 + 1)])

if __name__ == '__main__':
    main()
