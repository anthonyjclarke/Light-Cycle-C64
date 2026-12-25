# How to Play

This is how *Light Cycle C64 Remix* plays at 0.17.0, part way through Phases 2 to 7. The game underneath is still my
Oric one: the same rounds, lives and scoring. What's new is where it happens, a scrolling arena several screens
across, and a computer player that puts up more of a fight. I've played it by hand in VICE, on the keyboard, and the
sound is fine. The joysticks are still to check.

---

## Starting a Game

The game starts on the intro picture, which is the Oric's. Press any key or fire, or leave it for 8 seconds, and the
menu comes up. Any key the menu doesn't use goes back to the picture, so the two swap back and forth, as they do on
my Dork's Dilemma and Tycoon Tex remixes.

Left alone, the menu gives way after 15 seconds to the hi-score table, which shows for 6, and then the demo runs,
with the computer riding both cycles for four rounds. Then it goes round again from the picture. A key or fire
during the demo stops it and brings up the menu.

![The menu, with the two bikes part way round drawing its frame](images/readme-menu.png)

The two bikes ride round the menu and their trails draw its frame, then they do it again, and every 4 seconds a
white glint crosses the logo. That's only for show.

The menu has a cursor and four rows. Move it with the joystick in port 2 or the cursor keys (up and left need SHIFT,
as they always do on a C64).

| On the menu      | Does                                            |
|:-----------------|:------------------------------------------------|
| Up, down         | Move the cursor                                 |
| Fire or RETURN   | Start that game, or step that setting           |
| Left, right      | Change the setting the cursor is on             |
| 1 or SPACE       | One player against the computer, straight away  |
| 2                | Two players, straight away                      |
| M                | Next sound setting                              |
| Any other key    | Back to the intro picture                       |

A game only starts from the menu. Any key or fire on the intro picture or the hi-score table brings the menu up.
RUN/STOP ends a game and goes back to the menu.

PACE sets how fast the first round is: SLOW, NORMAL or FAST. It starts on NORMAL.

A short placeholder tune plays over the intro picture, the menu and the table. What a game plays is the SOUND
setting, which has three choices and starts on music and effects.

| Setting           | In a game                                       |
|:------------------|:------------------------------------------------|
| Music and effects | The tune on two voices, the crash on the third  |
| Music only        | The tune on all three voices, no crash sound    |
| Effects only      | Both engines and the crash, no music            |

The SID has three voices, so the engine drones only play with effects only. The demo is always silent.

The volume is fixed at 10.

### The Hi-Score Table

![The hi-score table as it starts, the eight default riders, with the bikes finishing its frame](images/readme-hiscores.png)

The table holds eight scores, the top three in gold, silver and bronze, and it comes up after every game that's played
out. Against the computer your score counts whether you win or lose. With two players only the winner's does. If it
beats one of the eight, the new score flashes and you type a name: up to eight characters, DEL to go back, RETURN to
finish. The computer never goes on the table, and nor does a game ended with RUN/STOP.

Until there are scores to show, the rows belong to eight made-up riders with nothing scored: RASTER, SPRITE, VECTOR,
TURBO, PIXEL, BLADE, STATIC and GLITCH.

Then the table is saved to disk, as a file called `LC SCORES` on the drive the game loaded from, and it's loaded again
the next time the game starts. If the game didn't come from a disk it uses drive 8. A line under the table says
whether it worked:

| Message                    | What it means                                          |
|:---------------------------|:-------------------------------------------------------|
| SAVED TO DISK              | It's on the disk                                       |
| NOT SAVED. CHECK THE DISK  | No drive, no disk, or the disk is protected or full    |

When it isn't saved the scores are still in memory and stay until the C64 is switched off, and the next name typed
saves the whole table. The music stops whilst the disk is working.

---

## Controls

Each player has five keys, in the shape of the Oric layout, and a joystick that works alongside them.

| Control | Player 1 | Player 2      |
|:--------|:---------|:--------------|
| Up      | `2`      | `@`           |
| Down    | `A`      | Right `SHIFT` |
| Left    | `W`      | `:`           |
| Right   | `E`      | `;`           |
| Boost   | `R`      | `L`           |
| Stick   | Port 2   | Port 1        |

Fire is boost. A cycle only takes a turn when exactly one direction is held, as on the Oric. The turn happens when
the cycle reaches its next block, so you can ask for it a little early. Asking to go straight back the way you came
does nothing. On the Oric that was an instant crash, and I may yet put it back.

---

## The Arena

The arena is 256 blocks across and 128 down, and a block is 4 pixels square. That makes it 1024×512 pixels, a bit over
three screens wide and three high. The screen shows a 304×153-pixel window onto it that follows player 1, looking
ahead in the direction the cycle is going.

A wall runs round the outside, and in the middle of each side a V-shaped wedge of random size points inward. The
walls take a different colour each round: red, blue, purple or green. Player 1 starts near the left wall heading
right and player 2 near the right wall heading left, each at a random height.

That's the classic arena, and every game against the computer starts there. Two players have
[smaller arenas of their own](#two-players). Each round after it moves on to the next of four designed
arenas, then back to the classic one.

| Round | Arena   | What's in it                                       |
|:------|:--------|:---------------------------------------------------|
| 1     | Classic | Four wedges of random size                         |
| 2     | Pillars | Fifteen square pillars                             |
| 3     | Bars    | Two broken bars across, with a block between them  |
| 4     | Gates   | Two walls with a gate in each, and a bar between   |
| 5     | Corners | Four corner pieces round the middle                |

The designed arenas have no wedges, and their walls are the same every time. The radar shows the layout from the
start of the round. [The Arenas](ARENAS.md) has a plan of each one.

![The Pillars arena, with the pillars showing on the radar](images/arena-pillars.png)

The grey dots are a grid to judge speed and distance by. They aren't obstacles.

---

## The Rules

Each cycle leaves a trail that never fades, yellow for player 1 and cyan for player 2. Ride into anything solid and
you crash: a wall, a wedge, either trail, a bonus block or the [bouncer](#the-bouncer). The test is the block the cycle is about to enter.

Hold boost to go faster, for as long as [the bar](#boost) lasts. Every so often a bonus block appears somewhere empty,
flashes through the Oric's patterns and then stays put as an obstacle, 6 blocks square, so the arena slowly fills up.
How often depends on the [pace](#the-pace). When a cycle crashes, everything stops for a moment, the bike goes up in a
blast, its trail burns out, the arena flashes and shakes, sparks fly out and clear the blocks they cross, and then a
new round starts in a fresh arena. If it was player 2 that crashed, the view cuts across to show it.

Each cycle is a little bike, yellow or cyan to match its trail, seen from the side when it's heading left or right
and from above when it's heading up or down. The bike's nose is the block that counts. You crash when the nose rides
into something, never because the bike's picture overlaps a trail beside it.

The bike drawings are in [Graphics](GRAPHICS.md#the-cycles).

### Boost

From 0.15.0 boost runs out. The bar under your lives is what's left, and it drains whilst you hold boost and refills
whilst you don't. Each round starts with a full one.

| What                       | How much                                       |
|:---------------------------|:-----------------------------------------------|
| A full bar                 | 64 blocks of boosting, a quarter of the arena  |
| Refilling from empty       | 4 times as long to refill as it takes to use   |
| At 100 pixels a second     | About 2 seconds to use, 5 to refill            |
| At 160 pixels a second     | About 1.2 seconds to use, 3 to refill          |

If you use it all, boost cuts out and won't come back until you let go of the button. You can use what's there at any
time and don't have to wait for a full bar. In a two-player arena 64 blocks is nearly the whole way across.

### Pick-Ups

From 0.16.0 there are boost pick-ups, a bolt in a glowing ring. Ride over one and it puts half a bar back. Either
player can take it, so you can grab one just to stop the other cycle having it. With one player it also has a dot on
the pane's map, which stays lit where the cycles' dots flash.

There's only ever one at a time. If nobody takes it, it blinks, goes, and another turns up somewhere else.

| What                         | At 100 pixels a second | At 160       |
|:-----------------------------|:-----------------------|:-------------|
| The first one in a round     | After 2.6 seconds      | 1.6 seconds  |
| How long it stays            | 15 seconds             | 10 seconds   |
| Of that, blinking            | 2.6 seconds            | 1.6 seconds  |
| The next, once one has gone  | After 5 seconds        | 3 seconds    |

Boosting stretches these a little. A pick-up is 4 blocks square and you can't crash into it. Touching the edge with
the side of the bike is enough. It won't free a boost button that's locked out after running dry, so let go of the
button first.

### The Bouncer

From 0.17.0 something else moves in the arena. The bouncer is a spinning blade, flashing white and light red, and it's
the first thing in the game that can come and get you. It goes in a straight line at half a cycle's pace until something
solid is in its way, and then it turns. Walls, pillars, trails and bonus blocks all turn it. You crash if your nose
touches it, whether you ride into it or it runs into you.

![The bouncer coming down on player 1's cycle in the Pillars arena, with its dot on the pane's map](images/bouncer.png)

It turns to the side one of the cycles is on, and takes the two of you in turn, so it doesn't favour either. If that
side's blocked it tries the other, and then goes back the way it came. It starts at least 16 blocks from both cycles and
no more than 56 from one of them, heading that one's way.

| What                         | At 100 pixels a second | At 160       |
|:-----------------------------|:-----------------------|:-------------|
| The first one in a round     | After 5 seconds        | 3 seconds    |
| How long it stays            | 13 seconds             | 8 seconds    |
| Of that, blinking            | 2.6 seconds            | 1.6 seconds  |
| The next, once one has gone  | After 5 seconds        | 3 seconds    |

There's only ever one at a time. It's 4 blocks square and still deadly whilst it's blinking. Only your nose counts, as
with everything else, so it can pass over a bike's tail without doing any harm. You can wall it in with your trail, and
if it can't move at all it goes. With one player it has a dot on the pane's map in its own colours.

Classic and Open, the first arena in each set, don't have it. That keeps the first round clear, and every fifth one
after it.

### The Pace

From 0.9.0 the pace is the remix's own and goes up as a game goes on. Each crash ends a round, and the next round is
15 pixels a second quicker until it reaches 160, where it stays. The menu's PACE setting picks where the first round
starts.

| PACE   | Round 1 | Reaches 160 in | Across the arena, round 1 |
|:-------|:--------|:---------------|:--------------------------|
| SLOW   | 70      | Round 7        | 15 seconds                |
| NORMAL | 100     | Round 5        | 10 seconds                |
| FAST   | 130     | Round 3        | 8 seconds                 |

The speeds are in pixels a second. At 160 a cycle crosses the arena in about 6 seconds.

Boost is a third quicker again, and the other cycle slows a little whilst one boosts. One-player and two-player
games run at the same pace.

The pace also sets how long it is before the next bonus block. Early rounds have few of them and the later ones have a
lot more.

| Pace, pixels a second | Wait for a bonus block |
|:----------------------|:-----------------------|
| 70                    | 14 seconds             |
| 85                    | 11 seconds             |
| 100                   | 8 seconds              |
| 115                   | 6 seconds              |
| 130                   | 4 seconds              |
| 145                   | 3 seconds              |
| 160                   | 1.6 seconds            |

The wait starts once the last block has finished flashing, which takes another second or two, and boosting shifts it
slightly. If the spot it picks isn't empty, no block appears and the wait starts again.

---

## The Pane

The four rows under the arena stay put while it scrolls.

| Where  | Shows                                           |
|:-------|:------------------------------------------------|
| Left   | Player 1's name, score, lives and boost         |
| Next   | `TIME` for the round                            |
| Middle | The map of the whole arena, with one player     |
| Right  | Player 2's name, score, lives and boost         |

The map is the arena at one pixel to four blocks, drawn in the round's wall colour. It shows the walls and their wedges,
both trails as they're laid, and the bonus blocks as they land, so you can see where the arena is filling up. A pick-up
is a steady green and white dot, and the bouncer a white and light red one. Player 1 is a flashing yellow dot and player 2 a flashing cyan one. Both trails are in
the one colour, because a character on the text screen can only have one.

Each life is a small cycle icon, five to start with. Player 1's run from the left and player 2's from the right. The bar
under them is boost, and it runs down toward the outside edge of the screen.

---

## The Computer

From 0.13.0 the computer isn't the Oric's any more. It still looks 3 blocks ahead, and when the way is blocked it
turns to whichever side has more room. If a side is blocked within 3 blocks it won't go that way.

When the way is clear it comes after you. If you're further away to its side than you are ahead of it, or you're
behind it, it turns across toward you, as long as there's room there. It does that once every 12 blocks at most, so
there's a moment after each turn when you know where it's going.

It has a boost bar like yours. If you're 30 or more blocks away, up and down or across, and its bar is at least three
quarters full, it boosts until it's close or the bar runs out. You can see when it has none left.

From 0.16.0 it goes for a pick-up when its bar is under half and the pick-up is within 24 blocks. It leaves the rest
to you, because when I let it go further it gave up too much ground.

From 0.17.0 it steers round the bouncer once it's within 12 blocks, as if it were a wall. It's caught out now and then,
usually when it has nowhere else to go.

It can still be beaten. It judges room by looking along three lines and doesn't count the space, so it can be led into
a pocket that looks open from the way in. It doesn't work out where you're heading either, only where you are.

---

## Scoring

`TIME` counts up while a round is played. When a cycle crashes, the other player scores `TIME` + 200, `TIME` starts
again from 0 and the crashed player loses one of their 5 lives. When either player has no lives left, the higher score
wins and a tie goes to player 1. The winner's name flashes, the hi-score table shows, and
then it's back to the menu.

---

## Two Players

A two-player game is played in arenas that fit on one screen. The view stays put, both cycles are always on it, and
the pane has no map because there's nothing it could show that you can't already see.

The arena is 72 blocks across and 34 down inside its wall. Player 1 starts near the left wall and player 2 near the
right, each at a random height. The rounds go through five arenas in order and then start again.

| Round | Arena   | What's in it                                      |
|:------|:--------|:--------------------------------------------------|
| 1     | Open    | Nothing inside the wall                           |
| 2     | Pillars | Six square pillars                                |
| 3     | Bars    | Two broken bars across, with a block between them |
| 4     | Gates   | Two walls with a gate in each, and a bar between  |
| 5     | Corners | Four corner pieces round the middle               |

![The one-screen Pillars arena, with both cycles and a pick-up in view](images/arena-duel.png)

Everything else is the same as against the computer: the pace, boost, pick-ups, the bouncer, bonus blocks, lives and
scoring. The arena is a lot smaller though, so it plays much quicker. At 100 pixels a second a cycle is across it in about 3 seconds,
and at 160 in under 2. If that's too much, SLOW on the menu starts at 70. I've played it and the pace is good as it is.
The plans of all five are in [The Arenas](ARENAS.md#two-players).
