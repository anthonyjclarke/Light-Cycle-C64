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
;
; Boost runs on energy. It drains a unit for every frame of boosting and
; comes back a unit every fourth frame without, so a full bar is the same
; distance at any pace: BOOST_MAX / 2 blocks. When it runs out boost stops
; until the button has been let go. Each round starts with a full bar, and
; a pick-up puts half of one back (pickup.s).

        .include "hw.inc"
        .include "zp.inc"

        .import PixelSet, PlotTrail
        .import ReadKeysP1, ReadKeysP2, SteerComputer, AIBoost
        .import ShowBoost, StepBoost, PickupTake
        .export MovePlayer, FillBoost, BoostLeft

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
@input: jsr     UseBoost
        ldx     zPlayer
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
        jsr     SteerComputer           ; looks ahead from (zX, zY) along zDir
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
        jsr     PlotTrail
        jmp     PickupTake

; Boost for the current cycle if it's asked for and there's some left.
; Sets zSlowP1,x: 0 while boosting, 1 otherwise.
UseBoost:
        ldx     zPlayer
        ldy     #1
        lda     zInput
        and     #IN_BOOST
        beq     @free
        lda     BoostSpent,x
        bne     @refill                 ; ran out, and the button's still held
        lda     BoostLeft,x
        beq     @out
        dec     BoostLeft,x
        dey
        beq     @bar
@out:   lda     #1
@free:  sta     BoostSpent,x
@refill:
        lda     zFrame
        and     #$03
        bne     @same
        lda     BoostLeft,x
        cmp     #BOOST_MAX
        bcs     @same
        inc     BoostLeft,x
@bar:   lda     BoostLeft,x             ; it's changed. The bar has a step for every four units
        and     #$03
        bne     @same
        tya
        sta     zSlowP1,x
        jmp     StepBoost
@same:  tya
        sta     zSlowP1,x
        rts

; Full bars for both, for a new round.
FillBoost:
        ldx     #1
@fill:  lda     #BOOST_MAX
        sta     BoostLeft,x
        lda     #0
        sta     BoostSpent,x
        txa
        pha
        jsr     ShowBoost
        pla
        tax
        dex
        bpl     @fill
        rts

        .segment "RODATA"

AiBit:          .byte   %01, %10
; The direction opposite each single direction; 0 for none or several.
Opposite:       .byte   0, IN_LEFT, IN_RIGHT, 0, IN_UP, 0, 0, 0
                .byte   IN_DOWN, 0, 0, 0, 0, 0, 0, 0

        .segment "BSS"

BoostLeft:      .res 2                  ; each player's energy, 0 to BOOST_MAX
BoostSpent:     .res 2                  ; not 0 if it ran out and boost is still held
