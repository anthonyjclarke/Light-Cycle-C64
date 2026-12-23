; Light Cycle C64 Remix — arena: random numbers, lines, walls, obstacles, starts
;
; Random and DrawLine are the Oric's, instruction for instruction (DrawLine
; still depends on the carry its own compares leave). The walls, wedges and
; start positions are the Oric's ideas resized for the block arena, 256 x
; 128 blocks, with the carry set explicitly.

        .include "hw.inc"
        .include "zp.inc"

        .import PlotXY
        .export Random, SeedRandom, DrawLine, LineStep, DrawBorder, DrawArena, ArenaNo
        .export SetArenaColours, RandomStarts, ArenaWall

MID_X           = $80                   ; where the top and bottom wedges point
MID_Y           = $40                   ; ...and the side ones
LAST_X          = $FF
LAST_Y          = ARENA_H - 1
WALL_DEPTH      = 3                     ; blocks
DUEL_START      = 8                     ; blocks from the one-screen arena's edge to a cycle's start

        .segment "CODE"

; Oric Random ($0DDB): each of the four bytes becomes the previous byte's
; old value plus itself plus carry. Callers read zRnd2 / zRnd3.
Random:
        ldy     #$29
        ldx     #$FC
@loop:  tya
        ldy     zRndEnd,x               ; X = $FC..$FF wraps to the 4 bytes below zRndEnd
        adc     zRndEnd,x
        sta     zRndEnd,x
        inx
        bne     @loop
        rts

; C64: A, X, Y = seed bytes (the Oric used whatever the ROM left at $D0-$D3).
SeedRandom:
        sta     zRndEnd - 4
        stx     zRndEnd - 3
        sty     zRnd2
        eor     #$5A
        sta     zRnd3
        rts

; Oric DrawLine ($0A89): Bresenham from (zLX0, zLY0) to (zLX1, zLY1),
; plotting every point. With zLineStep set it returns after one step and
; LineStep continues from the saved state (the explosion uses this).
DrawLine:
        ldx     #$01
        sec
        lda     zLX1
        sbc     zLX0
        bcs     :+
        eor     #$FF
        adc     #$01
        ldx     #$FF
:       sta     zLDX
        sta     zLErrY
        stx     zLSX
        ldx     #$01
        sec
        lda     zLY1
        sbc     zLY0
        bcs     :+
        eor     #$FF
        adc     #$01
        ldx     #$FF
:       sta     zLDY
        sta     zLErrX
        stx     zLSY
LinePlot:
        ldx     zLX0                    ; Oric PlotLinePoint
        ldy     zLY0
        jsr     PlotXY
LineStep:
        lda     zLErrY
        cmp     zLErrX
        bcc     @stepY
        clc
        lda     zLErrX
        adc     zLDY
        sta     zLErrX
        clc
        lda     zLX0
        adc     zLSX
        sta     zLX0
        lda     zLErrX
        cmp     zLErrY
        bcc     @clearX
@stepY: clc
        lda     zLErrY
        adc     zLDX
        sta     zLErrY
        clc
        lda     zLY0
        adc     zLSY
        sta     zLY0
        lda     zLErrX
        cmp     zLErrY
        bcc     @clearX
        sbc     zLErrY
        sta     zLErrX
        lda     #$00
        sta     zLErrY
        beq     @next
@clearX:
        sec
        lda     zLErrY
        sbc     zLErrX
        sta     zLErrY
        lda     #$00
        sta     zLErrX
@next:  lda     zLineStep
        beq     @more
        rts
@more:  lda     zLX0
        cmp     zLX1
        bne     LinePlot
        lda     zLY0
        cmp     zLY1
        bne     LinePlot
        rts

; A solid wall of blocks round the edge of the map, WALL_DEPTH blocks deep
; so there's room on it for the studs. With two players it goes round the
; one-screen arena, two blocks deep in the view and two more outside it for
; when a crash shakes the view.
DrawBorder:
        lda     zAI
        bne     @big
        lda     #<DuelBorder
        sta     zPtr
        lda     #>DuelBorder
        sta     zPtr + 1
        jmp     DrawRects
@big:
        lda     #BLOCK_WALL
        sta     zPlotState
        ldx     #0
@hz:    .repeat WALL_DEPTH, n
        ldy     #n
        jsr     PlotXY
        ldy     #LAST_Y - n
        jsr     PlotXY
        .endrepeat
        inx
        bne     @hz
        ldy     #WALL_DEPTH
@vt:    .repeat WALL_DEPTH, n
        ldx     #n
        jsr     PlotXY
        ldx     #LAST_X - n
        jsr     PlotXY
        .endrepeat
        iny
        cpy     #LAST_Y - WALL_DEPTH + 1
        bne     @vt
        rts

; A solid wedge on the top or bottom wall: a line from every block of its
; foot, x zObA to zObC on row A, to its point at (MID_X, X).
FillH:  sta     zObB
        stx     zObE
        lda     zObA
        sta     zObD
@line:  lda     zObD
        sta     zLX0
        lda     zObB
        sta     zLY0
        lda     #MID_X
        sta     zLX1
        lda     zObE
        sta     zLY1
        jsr     DrawLine
        lda     zObD
        cmp     zObC
        beq     @done
        inc     zObD
        jmp     @line
@done:  rts

; The same on a side wall: foot y zObB to zObD on column A, point at (X, MID_Y).
FillV:  sta     zObA
        stx     zObF
        lda     zObB
        sta     zObC
@line:  lda     zObC
        sta     zLY0
        lda     zObA
        sta     zLX0
        lda     #MID_Y
        sta     zLY1
        lda     zObF
        sta     zLX1
        jsr     DrawLine
        lda     zObC
        cmp     zObD
        beq     @done
        inc     zObC
        jmp     @line
@done:  rts

; After the Oric's SetPaperColour ($0E1C), which picked a random paper for
; the round. The background has to stay black here (the pane's switch
; relies on it), so the round's colour is the walls'.
SetArenaColours:
        jsr     Random
        lda     zRnd3
        and     #$03
        tay
        lda     WallColours,y
        sta     ArenaWall
        rts

; The round's arena, inside the border. Each round moves on to the next
; one and after the last it's the first again. Arena 0 is the classic one,
; the Oric's four random wedges. The rest are designed: a list of solid
; rectangles of wall, four bytes each (left, top, right, bottom, in blocks),
; ending with $FF. Set ArenaNo to $FF before a game's first round. Two
; players have a set of their own, the same five ideas on one screen, where
; the classic one is an open floor.
DrawArena:
        ldx     ArenaNo
        inx
        cpx     #ARENAS
        bcc     :+
        ldx     #0
:       stx     ArenaNo
        lda     zAI
        bne     @big
        lda     DuelLo,x
        sta     zPtr
        lda     DuelHi,x
        sta     zPtr + 1
        jmp     DrawRects
@big:   txa
        bne     :+
        sec                             ; as DrawBorder leaves it: Random adds the carry in, and
        jmp     DrawObstacles           ; the classic arena's wedges should come out as they did
:       lda     LayoutLo - 1,x
        sta     zPtr
        lda     LayoutHi - 1,x
        sta     zPtr + 1
        ; fall through

; Fill the list of rectangles at zPtr with wall.
DrawRects:
        lda     #BLOCK_WALL
        sta     zPlotState
@rect:  ldy     #3
@take:  lda     (zPtr),y
        sta     zObA,y                  ; zObA-zObD: left, top, right, bottom
        dey
        bpl     @take
        ldx     zObA
        inx
        beq     @done                   ; left = $FF: the list's end
        ldy     zObB
@row:   ldx     zObA
@col:   jsr     PlotXY                  ; keeps X and Y
        cpx     zObC
        beq     @eol
        inx
        bne     @col
@eol:   cpy     zObD
        beq     @next
        iny
        bne     @row
@next:  lda     zPtr
        clc
        adc     #4
        sta     zPtr
        bcc     @rect
        inc     zPtr + 1
        bne     @rect
@done:  rts

; After the Oric's DrawObstacles ($0B0B): a V-shaped wedge at the middle of
; each wall, pointing inward, with random depth and width. The Oric's were
; two lines; these are filled in.
DrawObstacles:
        lda     #BLOCK_WALL
        sta     zPlotState
        lda     #$00
        sta     zLineStep
        jsr     Random
        lda     zRnd2
        and     #$0F
        clc
        adc     #$62
        sta     zObA                    ; top and bottom wedges: left foot, x 98-113
        eor     #$FF
        sta     zObC                    ; right foot, mirrored
        jsr     Random
        lda     zRnd2
        and     #$07
        clc
        adc     #$05 + WALL_DEPTH - 1
        sta     zObF                    ; depth, 5-12 blocks out from the wall
        lda     #$00                    ; top wedge
        ldx     zObF
        jsr     FillH
        lda     #LAST_Y                 ; bottom wedge
        sec
        sbc     zObF
        tax
        lda     #LAST_Y
        jsr     FillH
        jsr     Random
        lda     zRnd2
        and     #$0F
        clc
        adc     #$30
        sta     zObB                    ; side wedges: upper foot, y 48-63
        lda     #LAST_Y
        sec
        sbc     zObB
        sta     zObD                    ; lower foot, mirrored
        jsr     Random
        lda     zRnd2
        and     #$07
        clc
        adc     #$0E + WALL_DEPTH - 1
        sta     zObE                    ; depth, 14-21 blocks out from the wall
        lda     #LAST_X                 ; right wedge
        sec
        sbc     zObE
        tax
        lda     #LAST_X
        jsr     FillV
        lda     #$00                    ; left wedge
        ldx     zObE
        jmp     FillV

; After the Oric's RandomStarts ($0E48): player 1 near the left wall heading
; right, player 2 near the right wall heading left, each at a random height
; 8-119. Both start clear of the side wedges, which reach in 23 blocks. In
; the one-screen arena they're DUEL_START blocks in from the edge, at a
; height from 47 to 78.
RandomStarts:
        lda     zAI
        bne     @p1
        jsr     Random
        lda     zRnd3
        and     #$1F
        clc
        adc     #DUEL_TOP + 3
        sta     zP1Y
        jsr     Random
        lda     zRnd2
        and     #$1F
        clc
        adc     #DUEL_TOP + 3
        sta     zP2Y
        lda     #DUEL_LEFT + DUEL_START
        ldx     #DUEL_RIGHT - DUEL_START
        bne     @place
@p1:    jsr     Random
        lda     zRnd3
        cmp     #$70
        bcs     @p1
        adc     #$08
        sta     zP1Y
@p2:    jsr     Random
        lda     zRnd2
        cmp     #$70
        bcs     @p2
        adc     #$08
        sta     zP2Y
        lda     #$18
        ldx     #$E7
@place: sta     zP1X
        stx     zP2X
        ldx     #IN_RIGHT
        stx     zP1Dir
        inx
        stx     zP2Dir                  ; IN_LEFT
        lda     #$00
        sta     zProgP1
        sta     zProgP2
        sta     zWantP1
        sta     zWantP2
        rts

        .segment "RODATA"

; The Oric's papers were red, blue, magenta and black. Multicolour text
; takes its wall colour from colours 0-7.
; The designed arenas. A wall is four blocks thick and everything sits on
; even blocks, so the studs come out whole. Nothing is nearer than 48 blocks
; to a side wall: the cycles start 24 blocks in, at any height.
.macro  wall    left, top, right, bottom
        .assert (left) .mod 2 = 0 .and (top) .mod 2 = 0, error, "a wall starts on an even block"
        .assert (right) .mod 2 = 1 .and (bottom) .mod 2 = 1, error, "a wall ends on an odd block"
        .assert (left) >= 48 .and (right) <= 207, error, "a wall is too near where the cycles start"
        .byte   left, top, right, bottom
.endmacro

; 1: fifteen square pillars, five across and three down.
Pillars:
        .repeat 3, row
        .repeat 5, column
        wall    60 + column * 32, 28 + row * 32, 67 + column * 32, 35 + row * 32
        .endrepeat
        .endrepeat
        .byte   $FF

; 2: two broken bars across the arena with a block between them.
Bars:   wall    56, 40, 119, 43
        wall    136, 40, 199, 43
        wall    56, 84, 119, 87
        wall    136, 84, 199, 87
        wall    120, 58, 135, 69
        .byte   $FF

; 3: two walls down the arena, each with a gate in the middle, and a bar
; between them.
Gates:  wall    84, 16, 87, 51
        wall    84, 76, 87, 111
        wall    168, 16, 171, 51
        wall    168, 76, 171, 111
        wall    104, 62, 151, 65
        .byte   $FF

; 4: four corner pieces round the middle.
Corners:
        wall    72, 28, 111, 31
        wall    72, 32, 75, 51
        wall    144, 28, 183, 31
        wall    180, 32, 183, 51
        wall    72, 96, 111, 99
        wall    72, 76, 75, 95
        wall    144, 96, 183, 99
        wall    180, 76, 183, 95
        .byte   $FF

; The one-screen arenas. Their walls are a character thick, two blocks, and
; stay 20 blocks from the arena's edge at each side: the cycles start 8 in.
.macro  dwall   left, top, right, bottom
        .assert (left) .mod 2 = 0 .and (top) .mod 2 = 0, error, "a wall starts on an even block"
        .assert (right) .mod 2 = 1 .and (bottom) .mod 2 = 1, error, "a wall ends on an odd block"
        .assert (left) >= DUEL_LEFT + 20 .and (right) <= DUEL_RIGHT - 20, error, "a wall is too near where the cycles start"
        .assert (top) >= DUEL_TOP + 2 .and (bottom) <= DUEL_BOTTOM - 2, error, "a wall is outside the arena"
        .byte   left, top, right, bottom
.endmacro

DuelBorder:
        .byte   DUEL_LEFT - 2, DUEL_TOP - 2, DUEL_RIGHT + 2, DUEL_TOP + 1
        .byte   DUEL_LEFT - 2, DUEL_BOTTOM - 1, DUEL_RIGHT + 2, DUEL_BOTTOM + 2
        .byte   DUEL_LEFT - 2, DUEL_TOP + 2, DUEL_LEFT + 1, DUEL_BOTTOM - 2
        .byte   DUEL_RIGHT - 1, DUEL_TOP + 2, DUEL_RIGHT + 2, DUEL_BOTTOM - 2
DuelOpen:                               ; 0: nothing inside the wall
        .byte   $FF

; 1: six square pillars.
DuelPillars:
        .repeat 2, row
        .repeat 3, column
        dwall   110 + column * 16, 52 + row * 18, 113 + column * 16, 55 + row * 18
        .endrepeat
        .endrepeat
        .byte   $FF

; 2: two broken bars and a block between them.
DuelBars:
        dwall   110, 54, 121, 55
        dwall   134, 54, 145, 55
        dwall   110, 70, 121, 71
        dwall   134, 70, 145, 71
        dwall   124, 60, 131, 65
        .byte   $FF

; 3: two walls with a gate in each, and a bar between them.
DuelGates:
        dwall   114, 50, 115, 57
        dwall   114, 68, 115, 75
        dwall   140, 50, 141, 57
        dwall   140, 68, 141, 75
        dwall   122, 62, 133, 63
        .byte   $FF

; 4: four corner pieces.
DuelCorners:
        dwall   110, 52, 119, 53
        dwall   110, 54, 111, 59
        dwall   136, 52, 145, 53
        dwall   144, 54, 145, 59
        dwall   110, 72, 119, 73
        dwall   110, 66, 111, 71
        dwall   136, 72, 145, 73
        dwall   144, 66, 145, 71
        .byte   $FF

DuelLo:         .byte   <DuelOpen, <DuelPillars, <DuelBars, <DuelGates, <DuelCorners
DuelHi:         .byte   >DuelOpen, >DuelPillars, >DuelBars, >DuelGates, >DuelCorners

ARENAS          = 5                     ; with the classic one
LayoutLo:       .byte   <Pillars, <Bars, <Gates, <Corners
LayoutHi:       .byte   >Pillars, >Bars, >Gates, >Corners

WallColours:    .byte   COL_RED, COL_BLUE, COL_PURPLE, COL_GREEN

        .segment "BSS"

ArenaNo:        .res 1             ; the round's arena, 0 to ARENAS - 1
ArenaWall:      .res 1             ; the round's wall colour
