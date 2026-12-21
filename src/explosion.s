; Light Cycle C64 Remix — the crash explosion
;
; Oric Explosion ($0C06) with PartLoadEnds / PartLoadState / PartSaveState,
; on blocks. 32 particles start at the crash point (zX, zY), each after a
; random delay of 5-20 ticks, and travel one Bresenham step per tick toward
; a target offset by ExplodeDX/DY, as a single moving block in zPlotState:
; each step empties the old block (so the explosion nibbles at trails and
; walls it crosses, as on the Oric) and sets the new one. A particle stops
; at its target or at the arena's edge. 35 ticks in all.
;
; On top of the Oric's particles. First everything stops for four frames
; with the arena white. Then, for 26 ticks (BlastTick): the crashed bike
; turns into a sprite blast that grows from a ball to a ring of sparks at
; double size; four shard sprites fly out across the view; the arena
; flashes white through yellow and orange to red; the crashed bike's trail
; burns white down to red; the noise falls in pitch; and the view shakes,
; hard at first and then dying away.
;
; The offsets are the Oric's, in blocks now, so the burst is four times the
; size it was in pixels. Its tick took about 42 ms on the Oric; two C64
; frames is 40 ms PAL.

        .include "hw.inc"
        .include "zp.inc"

        .import SoundMode, RadarOff
        .import Random, DrawLine, LineStep, PlotXY, UnplotPixel, WaitTicks, ViewShake
        .importzp zBlast, zBlastWho, zFlash, zShard
        .import ExplodeDX, ExplodeDY
        .export Explosion

PARTICLES       = 32
EXPLOSION_TICKS = $23
TICK_FRAMES     = 2

        .segment "CODE"

Explosion:
        lda     #$80                    ; the flying debris stays off the pane's map
        sta     RadarOff
        lda     zPlayer
        sta     zBlastWho
        lda     #COL_ORANGE             ; the blast's fire, in place of the bikes' dark grey
        sta     $D026
        lda     #$01
        sta     zLineStep
        lda     #EXPLOSION_TICKS
        sta     zObC
        lda     #PARTICLES - 1
        sta     zObA
        sta     zObB
@init:  jsr     Random
        lda     zRnd2
        and     #$0F
        adc     #$05
        ldx     zObB
        sta     PartLife,x              ; start delay 5-20 ticks
        lda     zX
        sta     PartX,x
        lda     ExplodeDX,x             ; target x, held inside 0-255
        bmi     @left
        clc
        adc     zX
        bcc     @tx
        lda     #$FF
        bne     @tx
@left:  clc
        adc     zX
        bcs     @tx
        lda     #$00
@tx:    sta     PartTX,x
        lda     zY
        sta     PartY,x
        lda     ExplodeDY,x             ; target y, held inside 0-127
        clc
        adc     zY
        bpl     @ty
        lda     ExplodeDY,x
        bmi     @top
        lda     #ARENA_H - 1
        bne     @ty
@top:   lda     #$00
@ty:    sta     PartTY,x
        dec     zObB
        bpl     @init

        lda     #1                      ; the hit: everything holds still, white
        sta     zBlast
        lda     #COL_WHITE
        sta     zFlash
        ldx     zBlastWho
        sta     $D022,x
        lda     #0
        jsr     ViewShake
        ldx     #HIT_FRAMES
        jsr     WaitTicks

@tick:  lda     zObA
        sta     zObB
@part:  ldx     zObB
        ldy     PartLife,x
        cpy     #$01
        beq     @move
        cpy     #$00
        beq     @next
        dec     PartLife,x
        lda     PartLife,x
        cmp     #$01
        bne     @next
        jsr     PartLoadEnds            ; delay over: start the line
        jsr     DrawLine
        jsr     PartSaveState
        lda     zLX0
        sta     PartX,x
        lda     zLY0
        sta     PartY,x
@next:  dec     zObB
        bpl     @part
        jsr     BlastTick
        ldx     #TICK_FRAMES
        jsr     WaitTicks
        dec     zObC
        beq     @done
        jmp     @tick
@done:  lda     #COL_DARKGREY
        sta     $D026
        rts

@move:  jsr     PartLoadEnds
        jsr     PartLoadState
        ldx     zLX0
        ldy     zLY0
        jsr     UnplotPixel
        jsr     LineStep
        jsr     PartSaveState
        ldx     zLX0
        ldy     zLY0
        jsr     PlotXY
        ldx     zObB
        lda     zLX0
        sta     PartX,x
        lda     zLY0
        sta     PartY,x
        ldx     zLX0
        cpx     #$02
        bcc     @kill
        cpx     #$FE
        bcs     @kill
        ldy     zLY0
        cpy     #$02
        bcc     @kill
        cpy     #ARENA_H - 2
        bcs     @kill
        lda     zLX0
        cmp     zLX1
        bne     @next
        lda     zLY0
        cmp     zLY1
        bne     @next
@kill:  ldx     zLX0
        ldy     zLY0
        jsr     UnplotPixel
        lda     #$00
        ldx     zObB
        sta     PartLife,x
        jmp     @next

; The blast, the flash and the shake for this tick. zObC counts the ticks
; down from EXPLOSION_TICKS.
BlastTick:
        lda     #EXPLOSION_TICKS
        sec
        sbc     zObC                    ; ticks so far, from 0
        cmp     #BLAST_TICKS + 1
        bcs     @over                   ; all done and the view is back in place
        tax
        lda     BlastFrame,x
        sta     zBlast
        cmp     #5
        bne     :+
        lda     #COL_DARKGREY           ; the blast is over: the other bike gets its wheels back
        sta     $D026
:       lda     BlastFlash,x
        sta     zFlash
        lda     ShardDist,x
        sta     zShard
        lda     ShardColour,x
        sta     $D02B
        sta     $D02C
        sta     $D02D
        sta     $D02E
        bit     SoundMode               ; voice 3 is the music's when it has all three
        bvs     :+
        lda     NoisePitch,x
        sta     SID_V3 + 1
:        lda     TrailColour,x           ; the crashed bike's trail: $D022 or $D023
        ldy     zBlastWho
        sta     $D022,y
        lda     BlastShake,x
        jmp     ViewShake
@over:  rts

; Particle zObB's position and target into the line variables. Leaves X.
PartLoadEnds:
        ldx     zObB
        lda     PartX,x
        sta     zLX0
        lda     PartY,x
        sta     zLY0
        lda     PartTX,x
        sta     zLX1
        lda     PartTY,x
        sta     zLY1
        rts

PartLoadState:
        ldx     zObB
        lda     PartDX,x
        sta     zLDX
        lda     PartDY,x
        sta     zLDY
        lda     PartSX,x
        sta     zLSX
        lda     PartSY,x
        sta     zLSY
        lda     PartErrX,x
        sta     zLErrX
        lda     PartErrY,x
        sta     zLErrY
        rts

; Save the line state for particle zObB. Leaves X = zObB.
PartSaveState:
        ldx     zObB
        lda     zLDX
        sta     PartDX,x
        lda     zLDY
        sta     PartDY,x
        lda     zLErrX
        sta     PartErrX,x
        lda     zLErrY
        sta     PartErrY,x
        lda     zLSX
        sta     PartSX,x
        lda     zLSY
        sta     PartSY,x
        rts

        .segment "RODATA"

; By tick, 40 ms each. The last entry puts everything back: the blast gone
; (frame 5 hides the bike's sprite until the next round), no shards, no
; flash, no shake. The trail stays red until the next round's ArenaOn.
HIT_FRAMES      = 4
BLAST_TICKS     = 26
BlastFrame:     .byte   1, 1, 1, 2, 2, 2, 2, 3, 3
                .byte   3, 3, 3, 4, 4, 4, 4, 4, 4
                .byte   5, 5, 5, 5, 5, 5, 5, 5, 5
BlastFlash:     .byte   COL_WHITE, COL_WHITE, COL_YELLOW, COL_YELLOW, COL_ORANGE, COL_ORANGE, COL_RED, COL_RED, COL_BROWN
                .byte   COL_BLACK, COL_BLACK, COL_BLACK, COL_BLACK, COL_BLACK, COL_BLACK, COL_BLACK, COL_BLACK, COL_BLACK
                .byte   COL_BLACK, COL_BLACK, COL_BLACK, COL_BLACK, COL_BLACK, COL_BLACK, COL_BLACK, COL_BLACK, COL_BLACK
BlastShake:     .byte   7, 7, 7, 7, 7, 7, 7, 7, 3
                .byte   3, 3, 3, 3, 3, 3, 3, 1, 1
                .byte   1, 1, 1, 1, 1, 1, 1, 1, 0
ShardDist:      .byte   8, 16, 24, 32, 40, 47, 54, 61, 68
                .byte   74, 80, 86, 92, 97, 102, 107, 112, 116
                .byte   120, 124, 128, 131, 134, 137, 140, 143, 0
ShardColour:    .byte   COL_WHITE, COL_WHITE, COL_WHITE, COL_WHITE, COL_WHITE, COL_WHITE, COL_YELLOW, COL_YELLOW, COL_YELLOW
                .byte   COL_YELLOW, COL_YELLOW, COL_YELLOW, COL_ORANGE, COL_ORANGE, COL_ORANGE, COL_ORANGE, COL_ORANGE, COL_ORANGE
                .byte   COL_RED, COL_RED, COL_RED, COL_RED, COL_RED, COL_DARKGREY, COL_DARKGREY, COL_DARKGREY, COL_DARKGREY
TrailColour:    .byte   COL_WHITE, COL_WHITE, COL_WHITE, COL_WHITE, COL_WHITE, COL_WHITE, COL_YELLOW, COL_YELLOW, COL_YELLOW
                .byte   COL_YELLOW, COL_ORANGE, COL_ORANGE, COL_ORANGE, COL_ORANGE, COL_ORANGE, COL_ORANGE, COL_RED, COL_RED
                .byte   COL_RED, COL_RED, COL_RED, COL_RED, COL_RED, COL_RED, COL_RED, COL_RED, COL_RED
NoisePitch:     .byte   48, 44, 40, 36, 32, 29, 26, 23, 20
                .byte   18, 16, 14, 12, 11, 10, 9, 8, 7
                .byte   6, 5, 4, 4, 3, 3, 2, 2, 2

        .segment "BSS"

PartLife:       .res PARTICLES
PartX:          .res PARTICLES
PartTX:         .res PARTICLES
PartY:          .res PARTICLES
PartTY:         .res PARTICLES
PartDX:         .res PARTICLES
PartDY:         .res PARTICLES
PartSX:         .res PARTICLES
PartSY:         .res PARTICLES
PartErrX:       .res PARTICLES
PartErrY:       .res PARTICLES
