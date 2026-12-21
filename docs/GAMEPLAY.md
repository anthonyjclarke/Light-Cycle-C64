# How to Play

This is how *Light Cycle C64 Remix* plays at 0.7.0, part way through Phases 2 to 5. The game underneath is still my Oric
one: the same rounds, lives, scoring and computer player. What's new is where it happens, a scrolling arena several
screens across. I've played it once by hand in VICE, on the keyboard. The joysticks and the sound are still to check.

---

## Starting a Game

The game starts on the intro picture, which is the Oric's. Leave it for 8 seconds and the instructions come up, and
after 10 seconds on those the demo runs, with the computer riding both cycles for four rounds. Then it goes round
again.

![The instructions screen, a placeholder until the menus are done](images/readme-instructions.png)

| Key              | Does                                     |
|:-----------------|:-----------------------------------------|
| 1, SPACE or fire | One player against the computer          |
| 2                | Two players                              |
| M                | Next sound setting (instructions only)   |
| RUN/STOP         | Ends the game and goes back to the start |

A short placeholder tune plays over the intro picture and the instructions. What a game plays is a setting, and `M`
on the instructions screen steps through the three choices. The screen shows which one is set, and it starts on music
and effects.

| Setting           | In a game                                       |
|:------------------|:------------------------------------------------|
| Music and effects | The tune on two voices, the crash on the third  |
| Music only        | The tune on all three voices, no crash sound    |
| Effects only      | Both engines and the crash, no music            |

The SID has three voices, so the engine drones only play with effects only. The demo is always silent.

Any of the start keys works on the picture, the instructions or during the demo. There are no menus yet, so the
volume is fixed at 10 and the speed at 5, and there's no hi-score table.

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

![The demo: player 1 heading right, the wall and a wedge coming into view](images/block-arena.png)

A wall runs round the outside, and in the middle of each side a V-shaped wedge of random size points inward. The
walls take a different colour each round: red, blue, purple or green. Player 1 starts near the left wall heading
right and player 2 near the right wall heading left, each at a random height.

The grey dots are a grid to judge speed and distance by. They aren't obstacles.

---

## The Rules

Each cycle leaves a trail that never fades, yellow for player 1 and cyan for player 2. Ride into anything solid and
you crash: a wall, a wedge, either trail or a bonus block. The test is the block the cycle is about to enter.

Hold boost to go faster. Every so often a bonus block appears somewhere empty, flashes through the Oric's patterns and
then stays put as an obstacle, 6 blocks square, so the arena slowly fills up. When a cycle crashes, everything stops
for a moment, the bike goes up in a blast, its trail burns out, the arena flashes and shakes, sparks fly out and clear
the blocks they cross, and then a new round starts in a fresh arena. If it was player 2 that crashed, the view cuts
across to show it.

Each cycle is a little bike, yellow or cyan to match its trail, seen from the side when it's heading left or right
and from above when it's heading up or down. The bike's nose is the block that counts. You crash when the nose rides
into something, never because the bike's picture overlaps a trail beside it.

![The eight bike images: both players, four headings each](images/bike-designs.png)

The pace still comes from the Oric's timing, and a cycle now takes four of the Oric's frames to cover a block. That
works out at about 6 blocks a second in the demo and around 10 in a two-player game, 15 when boosting, so crossing the
arena takes a while. Replacing that is open question 11 in [Open Questions](UNRESOLVED.md).

---

## The Pane

The four rows under the arena stay put while it scrolls.

| Where  | Shows                                           |
|:-------|:------------------------------------------------|
| Left   | Player 1's name, score and lives                |
| Next   | `TIME` for the round                            |
| Middle | The map of the whole arena                      |
| Right  | Player 2's name, score and lives                |

The map is the arena at one pixel to four blocks, drawn in the round's wall colour. It shows the walls and their
wedges, both trails as they're laid, and the bonus blocks as they land, so you can see where the arena is filling up.
Player 1 is a flashing yellow dot and player 2 a flashing cyan one. Both trails are in the one colour, because a
character on the text screen can only have one.

Each life is a small cycle icon, five to start with. Player 1's run from the left and player 2's from the right.

Each round picks one of four wall colours, and the glow behind the grid changes to go with it: blue lines for red or
purple walls, red for blue walls, and orange and brown for green ones.

---

## The Computer

The computer looks 3 blocks ahead. When the way is blocked it turns toward the other cycle on the other axis, and if
that turn is blocked too it takes the opposite one. It boosts whenever it's 30 or more blocks from the other cycle on
either axis.

That judgement was written for the Oric's single screen. In an arena this size the two cycles can go a long time
without meeting, and the computer usually ends a round by running into a wall or a wedge it saw too late.

---

## Scoring

`TIME` counts up while a round is played. When a cycle crashes, the other player scores `TIME` + 200, `TIME` starts
again from 0 and the crashed player loses one of their 5 lives. When either player has no lives left, the higher score
wins and a tie goes to player 1. The winner's name flashes, then it's back to the intro picture.

---

## Two Players

A two-player game runs, but the view only follows player 1, so player 2 is riding blind whenever the cycles are more
than a screen apart. The map helps a little. How two players share a scrolling arena is open question 8 in
[Open Questions](UNRESOLVED.md), and the [remix plan](REMIX_PLAN.md#two-players-and-a-scrolling-screen) has the
approaches I'm weighing up.
