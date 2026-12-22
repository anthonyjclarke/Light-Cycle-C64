#!/usr/bin/env python3
"""Mock-ups of the menu screen for docs/mockups/: four ways to dress it up.

Pictures to choose from, not the game's code. The text is drawn with the C64's own font from VICE's
character ROM, and the bikes are the game's sprites from make_bikes.py.

    python3 scripts/make_menu_mockups.py
"""
import glob
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from make_bikes import COLOURS, ROOT, bikes, draw, save_png  # noqa: E402

BLACK, WHITE, RED, CYAN = (0, 0, 0), (255, 255, 255), (175, 60, 88), (126, 243, 214)
PURPLE, GREEN, BLUE, YELLOW = (170, 64, 245), (98, 213, 50), (44, 61, 236), (255, 255, 70)
ORANGE, BROWN, LRED, DGREY = (183, 99, 30), (119, 83, 0), (231, 154, 132), (69, 69, 69)
GREY, LGREEN, LBLUE, LGREY = (123, 123, 123), (195, 255, 147), (136, 126, 255), (180, 180, 180)
W, H, BORDER, SCALE = 320, 200, 24, 2

ROM = sorted(glob.glob('/opt/homebrew/Cellar/vice/*/share/vice/C64/chargen-901225-01.bin'))
FONT = open(ROM[-1], 'rb').read() if ROM else None


def code(ch):
    return ord(ch) - 64 if 'A' <= ch <= 'Z' else (0 if ch == '@' else ord(ch))


def text(px, s, col, row, colour, sx=1, sy=1, x0=0, y0=0, bands=None):
    """Print s at character (col, row), each font pixel sx by sy screen pixels. bands gives a colour by line."""
    for n, ch in enumerate(s):
        glyph = FONT[code(ch) * 8:code(ch) * 8 + 8]
        for gy in range(8):
            for gx in range(8):
                if glyph[gy] & (0x80 >> gx):
                    for dy in range(sy):
                        for dx in range(sx):
                            x, y = x0 + col * 8 + (n * 8 + gx) * sx + dx, y0 + row * 8 + gy * sy + dy
                            if 0 <= x < W and 0 <= y < H:
                                px[y][x] = bands[(gy * sy + dy) * len(bands) // (8 * sy)] if bands else colour


def menu_text(px, top=6, cursor=True):
    rows = [('ONE PLAYER V COMPUTER', None), ('TWO PLAYERS', None), ('PACE', 'NORMAL'), ('SOUND', 'MUSIC AND EFFECTS')]
    for n, (label, value) in enumerate(rows):
        text(px, label, 7, top + n * 2, WHITE)
        if value:
            text(px, value, 14, top + n * 2, YELLOW if n == 2 else CYAN)
    if cursor:
        text(px, '>', 5, top, WHITE)
    text(px, '         UP DOWN LEFT RIGHT BOOST', 3, top + 9, GREY)
    text(px, 'PLAYER 1  2   A    W    E     R', 3, top + 10, GREY)
    text(px, 'PLAYER 2  @  RSH   :    ;     L', 3, top + 11, GREY)
    text(px, 'JOYSTICKS: PORT 2 = P1, PORT 1 = P2', 3, top + 13, DGREY)


def stud(px, cx, cy, wall=RED, light=CYAN):
    """One 8 by 8 wall character in the arena's studded style."""
    for y in range(8):
        for x in range(8):
            c = wall
            if x in (0, 7) or y in (0, 7):
                c = BLACK if (x in (0, 7) and y in (0, 7)) else wall
            if 2 <= x <= 3 and 2 <= y <= 3:
                c = light
            if 4 <= x <= 5 and 4 <= y <= 5:
                c = DGREY
            px[cy * 8 + y][cx * 8 + x] = c


def wall_border(px, wall=RED):
    for cx in range(40):
        stud(px, cx, 0, wall)
        stud(px, cx, 24, wall)
    for cy in range(25):
        stud(px, 0, cy, wall)
        stud(px, 39, cy, wall)


def trail(px, x0, x1, y, colour):
    for x in range(min(x0, x1), max(x0, x1)):
        for dy in range(4):
            px[y + dy][x] = colour


def logo(px, row, bands, sx=3, sy=3):
    text(px, 'LIGHT CYCLE', 0, row, WHITE, sx, sy, x0=(W - 11 * 8 * sx) // 2, bands=bands)


def finish(name, px, sprites=()):
    full = [[BLACK] * (W + BORDER * 2) for _ in range(H + BORDER * 2)]
    for y in range(H):
        full[y + BORDER][BORDER:BORDER + W] = px[y]
    big = [[full[y // SCALE][x // SCALE] for x in range(len(full[0]) * SCALE)] for y in range(len(full) * SCALE)]
    for image, x, y, colour in sprites:
        draw(big, image, x + BORDER, y + BORDER, colour, SCALE)
    save_png(os.path.join(ROOT, 'docs', 'mockups', name + '.png'), big)


def blank():
    return [[BLACK] * W for _ in range(H)]


def main():
    if not FONT:
        sys.exit('needs the C64 character ROM from a Homebrew VICE install')
    up, right, down, left = (image for _, image in bikes())
    ice = [WHITE, CYAN, CYAN, LBLUE, LBLUE, BLUE]
    fire = [WHITE, YELLOW, YELLOW, ORANGE, RED, RED]

    # A: a big logo in colour bands, and a bike for the cursor
    px = blank()
    logo(px, 1, ice)
    trail(px, 28, 292, 42, YELLOW)
    trail(px, 28, 292, 48, CYAN)
    menu_text(px, 9, cursor=False)
    finish('menu-a-logo-and-bike-cursor', px, [(right, 28, 72, YELLOW)])

    # B: A inside a studded wall, as the arena's
    px = blank()
    wall_border(px)
    logo(px, 2, ice)
    trail(px, 28, 292, 50, YELLOW)
    trail(px, 28, 292, 56, CYAN)
    menu_text(px, 9, cursor=False)
    finish('menu-b-studded-wall', px, [(right, 28, 72, YELLOW)])

    # C: the two bikes ride round the menu and their trails make its frame
    px = blank()
    logo(px, 1, fire)
    for y in range(48, 196, 8):                                # the arena's grid dots
        for x in range(12, 312, 8):
            px[y][x] = DGREY
    trail(px, 12, 308, 52, YELLOW)
    for y in range(52, 150):
        px[y][304:308] = [YELLOW] * 4
    trail(px, 110, 308, 188, CYAN)
    for y in range(90, 192):
        px[y][12:16] = [CYAN] * 4
    trail(px, 12, 110, 188, CYAN)
    menu_text(px, 9)
    finish('menu-c-bikes-draw-the-frame', px, [(down, 302, 150, YELLOW), (up, 10, 70, CYAN)])

    # D: a picture in the top third: the logo over a grid running to the horizon
    px = blank()
    horizon, floor = 44, 88
    for y in range(horizon, floor):
        depth = (y - horizon) / float(floor - horizon)
        for line in range(-14, 15):
            x = int(160 + line * (6 + depth * 44))
            if 0 <= x < W:
                px[y][x] = BLUE
    for step in (1, 4, 8, 14, 22, 32, 43):
        px[horizon + step] = [LBLUE if step > 8 else BLUE] * W
    px[horizon] = [PURPLE] * W
    px[horizon - 1] = [LRED if 96 < x < 224 else PURPLE for x in range(W)]
    logo(px, 1, [WHITE, WHITE, YELLOW, YELLOW, ORANGE, RED], 3, 4)
    trail(px, 0, 70, 70, YELLOW)
    trail(px, 250, W, 80, CYAN)
    px[floor] = px[floor + 1] = [CYAN] * W
    menu_text(px, 13, cursor=False)
    finish('menu-d-picture-top', px, [(right, 28, 104, YELLOW), (right, 70, 68, YELLOW), (left, 226, 78, CYAN)])

if __name__ == '__main__':
    main()
