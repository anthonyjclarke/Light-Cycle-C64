# Light Cycle C64 Remix – The Arenas

Every arena in the game, drawn as a plan, and how each one is built. There are five for a game against the computer and
five smaller ones for two players. This is how things stand at 0.19.0.

In the plans, player 1 starts somewhere along the yellow line heading right and player 2 somewhere along the cyan line
heading left. The height is random each round. The walls are drawn in one colour here; in the game they're red, blue,
purple or green, picked at random each round. The dots are only there to give an idea of scale, one every 8 blocks.

The [bouncer](GAMEPLAY.md#the-bouncer) roams all of them except Classic and Open, the first of each set.

---

## Against the Computer

These are 256×128 blocks, which is 1024×512 pixels, so the view scrolls round them. The outside wall is 3 blocks thick.
A game starts on Classic and works down the list, then goes back to the top.

### Classic

![Plan of the Classic arena: an empty floor with a wedge pointing in from the middle of each side](images/arenas/classic.png)

The nearest to the Oric's arena, with a wedge in the middle of each side. It's the only one that isn't fixed: the
wedges' width and depth are random each round, and the plan has them all at the middle of their range.

### Pillars

![Plan of the Pillars arena: fifteen squares in three rows of five](images/arenas/pillars.png)

Fifteen pillars, each 8 blocks square, with 24 blocks between them.

### Bars

![Plan of the Bars arena: two broken horizontal bars with a block between them](images/arenas/bars.png)

Two bars across the arena with a 16-block gap in the middle of each, and a block sitting between the gaps.

### Gates

![Plan of the Gates arena: two vertical walls with a gap in each and a short bar between](images/arenas/gates.png)

Two walls down the arena with a 24-block gate in each. The bar in the middle means you can't run straight through both.

### Corners

![Plan of the Corners arena: four L-shaped pieces round the middle](images/arenas/corners.png)

Four corner pieces round an open middle, with a way in on every side.

---

## Two Players

These are 76×38 blocks, wall included, so the whole arena fits on the screen. The outside wall is 2 blocks thick and so
are the walls inside. They're the same ideas as the big ones, redrawn for the space, and the order's the same.

### Open

![Plan of the one-screen Open arena: nothing inside the wall](images/arenas/duel-open.png)

Nothing inside the wall. This takes Classic's place at the start of the list.

### Pillars for Two

![Plan of the one-screen Pillars arena: six squares in two rows of three](images/arenas/duel-pillars.png)

Six pillars, each 4 blocks square.

### Bars for Two

![Plan of the one-screen Bars arena: two broken bars with a block between them](images/arenas/duel-bars.png)

The bars are 12 blocks long each side of a 12-block gap.

### Gates for Two

![Plan of the one-screen Gates arena: two walls with a gap in each and a bar between](images/arenas/duel-gates.png)

The gates are 10 blocks wide. You can also get past the walls at the top and bottom.

### Corners for Two

![Plan of the one-screen Corners arena: four L-shaped pieces round the middle](images/arenas/duel-corners.png)

The same four corner pieces, with 16 blocks between them across and 6 down.

---

## How a Layout Is Built

All the layouts are in `src/arena.s`. Apart from Classic, each is a list of solid rectangles, and a rectangle is four
numbers: left, top, right and bottom, in blocks, counting from 0 at the top left of the map. This is the big Bars arena:

```asm
Bars:   wall    56, 40, 119, 43
        wall    136, 40, 199, 43
        wall    56, 84, 119, 87
        wall    136, 84, 199, 87
        wall    120, 58, 135, 69
        .byte   $FF
```

The first line is a bar from x 56 to 119 and y 40 to 43, so 64 blocks long and 4 thick. `$FF` ends the list. A
rectangle takes four bytes in the finished program, so Bars is 21 bytes in all. Pillars uses the assembler's `.repeat`
to write its fifteen rectangles from one line.

At the start of a round `DrawBorder` puts the outside wall into the block map, then `DrawArena` moves on to the next
arena and fills in its rectangles. From there a wall is just blocks in the map like everything else, so the crash test,
the computer player and the radar need to know nothing about layouts. The studs are drawn by the wall characters
themselves ([Graphics](GRAPHICS.md)).

Classic is worked out instead. `DrawObstacles` picks each wedge's width and depth at random and fills it with lines
from its foot to its point, using the Oric's own line routine.

The two-player arenas sit in the middle of the same map, from x 90 to 165 and y 44 to 81, so their numbers are map
positions too and not measured from the arena's corner. Those edges are the `DUEL_` constants in `src/hw.inc`.

---

## Adding or Changing One

`wall` is for the big arenas and `dwall` for the two-player ones. The assembler stops with an error if a rectangle
breaks one of these rules:

| Rule              | `wall`                 | `dwall`                       |
|:------------------|:-----------------------|:------------------------------|
| Left and top      | Even numbers           | Even numbers                  |
| Right and bottom  | Odd numbers            | Odd numbers                   |
| Left, at least    | 48                     | 110                           |
| Right, at most    | 207                    | 145                           |
| Top and bottom    | Not checked            | Inside the wall, y 46–79      |

Even and odd keep a wall on whole characters, 2 blocks by 2, so its studs come out complete. The limits left and right
keep walls away from where the cycles start.

To change a layout, edit its rectangles and run `make`. To add one, write its list, put its label in `LayoutLo` and
`LayoutHi` (big) or `DuelLo` and `DuelHi` (two players), and raise `ARENAS`. The two sets share that count, so a new
arena needs one of each.

```bash
make arenas
```

That redraws the plans on this page. `scripts/make_arena_pictures.py` reads the rectangles out of `src/arena.s`, so the
pictures always match the game. A new layout needs its label adding to the list at the top of that script.
