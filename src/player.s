; Light Cycle C64 Remix — moving a cycle
;
; The Oric moved a cycle a pixel at a time and drew a three-pixel arrowhead
; in front of it. Here a cycle is on a block and moves toward the next one
; MOVE_PIXELS at a time (zProgP1 / zProgP2; scroll.s places its sprite from
; that). Every four pixels it arrives:
;
; - the direction asked for since the last block is taken, unless it's
;   straight back the way it came;
; - it steps one block that way;
; - if that block isn't empty it has crashed;
; - otherwise the block becomes its trail.
;
; The pace is still the Oric's: this runs once per Oric frame (game.s), a
; cycle moves a pixel on every frame while boosting and on every other
; frame otherwise. Both trails are solid; the Oric's dotted trail for
; player 2 told the two apart, which colour does now.

        .include "hw.inc"
        .include "zp.inc"

        .import PixelSet, PlotTrail
        .import ReadKeysP1, ReadKeysP2, ComputerAI, AIBoost
        .export MovePlayer

BLOCK_PIXELS    = 4
MOVE_PIXELS     = 2                     ; a move: the Oric's was 1 pixel, too slow on a scrolling arena

        .segment "CODE"

; Move the current cycle (zX, zY, zDir, zPlayer) one Oric frame's worth.
; Sets zCrashed if it runs into something.
MovePlayer:
        ldx     zPlayer
        lda     zAI
        and     AiBit,x
        bne     @computer
        cpx     #0
        bne     :+
        jsr     ReadKeysP1
        jmp     @latch
:       jsr     ReadKeysP2
@latch: ldx     zPlayer                 ; remember a direction if exactly one is held
        lda     zInput
        and     #$0F
        tay
        lda     Opposite,y
        beq     @input
        sty     zWantP1,x
        bne     @input
@computer:
        lda     #$00                    ; boost every frame; steering waits for the block
        sta     zInput
        jsr     AIBoost
@input: ldx     zPlayer
        lda     zInput
        and     #IN_BOOST
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        eor     #$01
        sta     zSlowP1,x               ; 0 while boosting
        lda     zFrame
        and     zSlowP1,x               ; normal speed: move on even frames only
        beq     @move
        rts
@move:  lda     zProgP1,x
        clc
        adc     #MOVE_PIXELS
        sta     zProgP1,x
        cmp     #BLOCK_PIXELS
        bcs     @arrive
        rts

@arrive:
        lda     #$00
        sta     zProgP1,x
        lda     zAI
        and     AiBit,x
        beq     @turn
        jsr     ComputerAI              ; looks ahead from (zX, zY) along zDir
        ldx     zPlayer
        lda     zInput
        and     #$0F
        sta     zWantP1,x
@turn:  ldy     zWantP1,x
        beq     @step
        lda     #$00
        sta     zWantP1,x
        lda     Opposite,y
        beq     @step                   ; the computer never asks for two at once
        cmp     zDir
        beq     @step                   ; straight back: ignored
        sty     zDir
@step:  lda     zDir
        cmp     #IN_UP
        bne     :+
        dec     zY
:       cmp     #IN_DOWN
        bne     :+
        inc     zY
:       cmp     #IN_LEFT
        bne     :+
        dec     zX
:       cmp     #IN_RIGHT
        bne     :+
        inc     zX
:       ldx     zX
        ldy     zY
        jsr     PixelSet
        bcc     @free
        inc     zCrashed
        rts
@free:  lda     zPlayer
        clc
        adc     #BLOCK_P1
        sta     zPlotState
        jmp     PlotTrail

        .segment "RODATA"

AiBit:          .byte   %01, %10
; The direction opposite each single direction; 0 for none or several.
Opposite:       .byte   0, IN_LEFT, IN_RIGHT, 0, IN_UP, 0, 0, 0
                .byte   IN_DOWN, 0, 0, 0, 0, 0, 0, 0
