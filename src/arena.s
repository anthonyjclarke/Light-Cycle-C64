; Light Cycle C64 Remix — arena: random numbers, lines, walls, obstacles, starts
;
; Random and DrawLine are the Oric's, instruction for instruction (DrawLine
; still depends on the carry its own compares leave). The walls, wedges and
; start positions are the Oric's ideas resized for the block arena, 256 x
; 128 blocks, with the carry set explicitly.

        .include "hw.inc"
        .include "zp.inc"

        .import PlotXY, SetGlow
        .export Random, SeedRandom, DrawLine, LineStep, DrawBorder, DrawObstacles
        .export SetArenaColours, RandomStarts, ArenaWall

MID_X           = $80                   ; where the top and bottom wedges point
MID_Y           = $40                   ; ...and the side ones
LAST_X          = $FF
LAST_Y          = ARENA_H - 1
WALL_DEPTH      = 3                     ; blocks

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
; so there's room on it for the studs.
DrawBorder:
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
        ldx     GlowDim,y
        lda     GlowBright,y
        jmp     SetGlow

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
; 8-119. Both start clear of the side wedges, which reach in 23 blocks.
RandomStarts:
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
        sta     zP1X
        lda     #$E7
        sta     zP2X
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
; The round's palette: the walls, and the two colours of the glow behind
; the grid. No wall has a glow of its own colour.
WallColours:    .byte   COL_RED, COL_BLUE, COL_PURPLE, COL_GREEN
GlowBright:     .byte   COL_LIGHTBLUE, COL_LIGHTRED, COL_LIGHTBLUE, COL_ORANGE
GlowDim:        .byte   COL_BLUE, COL_RED, COL_BLUE, COL_BROWN

        .segment "BSS"

ArenaWall:      .res 1             ; the round's wall colour
