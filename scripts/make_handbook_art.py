#!/usr/bin/env python3
"""Draw the handbook's sidebar picture and tab icon in the block arena's own style.

  python3 scripts/make_handbook_art.py

Writes docs/images/handbook-sidebar.png (352x224), docs/images/handbook-icon.png (176x176) and
docs/images/handbook-header.png (960x128). All three are made of the arena's 4x4-pixel blocks, shown
four times size, in the colours VICE gives the game. The sidebar and the header have the two bike
sprites, taken from scripts/make_bikes.py, with their trails behind them: inside the wall in the sidebar,
passing each other in the header. The icon is too small for a bike, so its trail still ends in the
white box marker the game used before the bikes.
Standard library only.
"""
import os
import struct
import zlib

import make_bikes

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
BLACK, WALL, YELLOW, CYAN, WHITE, DOT = (0, 0, 0), (98, 213, 50), (255, 255, 70), (126, 243, 214), (255, 255, 255), (70, 70, 70)
SCALE = 4       # screen pixels to picture pixels
BLOCK = 4       # screen pixels to a block


class Picture:
    def __init__(self, blocks_wide, blocks_high):
        self.w, self.h = blocks_wide * BLOCK, blocks_high * BLOCK
        self.px = [[BLACK] * self.w for _ in range(self.h)]
        for y in range(0, self.h, 8):               # the grid dot in each empty character
            for x in range(0, self.w, 8):
                self.px[y][x] = DOT

    def block(self, bx, by, colour):
        for y in range(by * BLOCK, by * BLOCK + BLOCK):
            for x in range(bx * BLOCK, bx * BLOCK + BLOCK):
                self.px[y][x] = colour

    def line(self, x0, y0, x1, y1, colour):
        """Blocks from (x0, y0) to (x1, y1), which share a row or a column."""
        for bx in range(min(x0, x1), max(x0, x1) + 1):
            for by in range(min(y0, y1), max(y0, y1) + 1):
                self.block(bx, by, colour)

    def trail(self, points, colour):
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            self.line(x0, y0, x1, y1, colour)
        self.marker(*points[-1])

    def marker(self, bx, by):
        """The game's marker sprite: a 6x6 hollow box round the cycle's block."""
        x0, y0 = bx * BLOCK - 1, by * BLOCK - 1
        for i in range(6):
            for x, y in ((x0 + i, y0), (x0 + i, y0 + 5), (x0, y0 + i), (x0 + 5, y0 + i)):
                self.px[y][x] = WHITE

    def bike(self, x0, y0, heading, own):
        """A bike sprite with its top left at screen pixel (x0, y0); a sprite pixel is two wide."""
        image = dict(make_bikes.bikes())[heading]
        for y, row in enumerate(image):
            for x, c in enumerate(row):
                if c != '.':
                    colour = own if c == 'C' else make_bikes.COLOURS[c]
                    self.px[y0 + y][x0 + 2 * x] = self.px[y0 + y][x0 + 2 * x + 1] = colour

    def wall(self):
        bw, bh = self.w // BLOCK, self.h // BLOCK
        self.line(0, 0, bw - 1, 0, WALL)
        self.line(0, bh - 1, bw - 1, bh - 1, WALL)
        self.line(0, 0, 0, bh - 1, WALL)
        self.line(bw - 1, 0, bw - 1, bh - 1, WALL)

    def save(self, name):
        raw = b''.join(b'\x00' + b''.join(bytes(p) * SCALE for p in row) for row in self.px for _ in range(SCALE))

        def chunk(kind, data):
            return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data))

        path = os.path.join(ROOT, 'docs', 'images', name)
        with open(path, 'wb') as f:
            f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', self.w * SCALE, self.h * SCALE, 8, 2, 0, 0, 0))
                    + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))
        print(os.path.relpath(path, ROOT))


def main():
    side = Picture(22, 14)                          # 352x224
    side.wall()
    for (x0, y0), (x1, y1) in (((2, 3), (6, 3)), ((6, 3), (6, 6)), ((6, 6), (8, 6))):
        side.line(x0, y0, x1, y1, YELLOW)
    side.bike(36, 20, 'right', YELLOW)
    for (x0, y0), (x1, y1) in (((19, 4), (19, 10)), ((19, 10), (13, 10))):
        side.line(x0, y0, x1, y1, CYAN)
    side.bike(28, 36, 'left', CYAN)
    side.save('handbook-sidebar.png')

    icon = Picture(11, 11)                          # 176x176
    icon.wall()
    icon.trail([(2, 8), (2, 5), (5, 5), (5, 2), (8, 2)], YELLOW)
    icon.save('handbook-icon.png')

    head = Picture(60, 8)                           # 960x128: the bikes are two blocks high
    head.line(0, 0, 59, 0, WALL)
    head.line(0, 7, 59, 7, WALL)
    head.line(0, 3, 26, 3, YELLOW)                  # player 1 from the left
    head.bike(108, 8, 'right', YELLOW)
    head.line(33, 5, 59, 5, CYAN)                   # player 2 from the right
    head.bike(108, 16, 'left', CYAN)
    head.save('handbook-header.png')


if __name__ == '__main__':
    main()
