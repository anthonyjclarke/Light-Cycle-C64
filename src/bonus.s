; Light Cycle (C64) — bonus blocks
;
; Oric BonusBlocks ($10DB) and DrawBonusFrame ($1159). After a wait
; pick a random spot; if its 6x6 area is empty, animate a block there, one
; frame of BonusGfx per 25 frames in BonusFrameOfs order. The last frame
; stays as a new obstacle.
;
; The Oric works on whole HIRES bytes: a 6-pixel column (x = col * 6) and
; "empty" means the byte is $40. Here the same 6x6 area is tested and drawn
; block by block, in the wall colour, so a bonus block is 24 pixels square.
; The timers count game-loop frames. The Oric waited 255 of them for each
; block. Here the wait comes from the round's level: long at the slowest
; pace, and about the Oric's 255 at the fastest.

        .include "hw.inc"
        .include "zp.inc"

        .import Random, PixelSet, PlotXY, UnplotPixel, PickupClash, BouncerClash
        .import BonusGfx, BonusFrameOfs
        .export BonusBlocks, SetBonusWait

BONUS_UNIT      = 64                    ; frames in one step of BonusWaits
BONUS_FRAME     = $19                   ; frames per animation step

        .segment "CODE"

BonusBlocks:
        lda     zBonusState
        bne     @animate
        inc     zBonusTmr
        lda     zBonusTmr
        cmp     #BONUS_UNIT
        beq     @unit
        rts
@unit:  lda     #$00
        sta     zBonusTmr
        dec     BonusLeft
        beq     @try
        rts
@try:
        inc     zBonusState
        lda     zAI
        bne     @big
@dcol:  jsr     Random                  ; two players: inside the one-screen arena
        lda     zRnd2
        and     #$0F
        cmp     #11
        bcs     @dcol
        adc     #16
        sta     zBonusCol               ; column 16-26: x 96-156
@drow:  jsr     Random
        lda     zRnd3
        and     #$1F
        cmp     #27
        bcs     @drow
        adc     #DUEL_TOP + 4
        sta     zBonusRow               ; y 48-74
        bne     @test
@big:   jsr     Random
        lda     zRnd2
        and     #$1F
        clc
        adc     #$03
        sta     zBonusCol               ; column 3-34: x 18-204
@row:   jsr     Random
        lda     zRnd3
        cmp     #$60
        bcs     @row
        adc     #$12
        sta     zBonusRow               ; y 18-113
@test:                                  ; the 6x6 area must be empty, with no pick-up or bouncer on it
        jsr     BlockLeft
        jsr     PickupClash
        bcs     ResetBonus
        jsr     BouncerClash
        bcs     ResetBonus
        lda     #6
        sta     zTmp2
        ldy     zBonusRow
@ty:    ldx     zTmp1
        lda     #6
        sta     zTmp3
@tx:    jsr     PixelSet
        bcs     ResetBonus
        inx
        dec     zTmp3
        bne     @tx
        iny
        dec     zTmp2
        bne     @ty
        rts
@animate:
        inc     zBonusTmr
        lda     zBonusTmr
        cmp     #BONUS_FRAME
        bne     @wait
        lda     #$00
        sta     zBonusTmr
        ldy     zBonusState
        dey
        ldx     BonusFrameOfs,y
        jsr     DrawBonusFrame
        inc     zBonusState
        lda     zBonusState
        cmp     #$06
        beq     ResetBonus
@wait:  rts

; For a new round: X = its level. Sets the wait between blocks and starts
; one. Keeps X.
SetBonusWait:
        lda     BonusWaits,x
        sta     BonusWait
        ; fall through

; Back to waiting (Oric: zeroes $44-$49).
ResetBonus:
        lda     #$00
        sta     zBonusState
        sta     zBonusTmr
        lda     BonusWait
        sta     BonusLeft
        rts

; zTmp1 = the block's left x (col * 6).
BlockLeft:
        lda     zBonusCol
        asl     a
        adc     zBonusCol               ; col * 3 (C clear: col < 128)
        asl     a                       ; col * 6
        sta     zTmp1
        rts

; Draw the 6x6 frame at BonusGfx + X: bits 5-0 of each byte, left to right;
; a clear bit clears the pixel, as writing the Oric byte did.
DrawBonusFrame:
        stx     zTmp0
        lda     #BLOCK_WALL
        sta     zPlotState
        jsr     BlockLeft
        lda     #0
        sta     zTmp2                   ; row 0-5
@row:   lda     zTmp0
        clc
        adc     zTmp2
        tax
        lda     BonusGfx,x
        sta     zTmp3
        lda     zBonusRow
        clc
        adc     zTmp2
        tay
        ldx     zTmp1
@bit:   asl     zTmp3                   ; bit 7, 6 out first: skip them
        asl     zTmp3
        lda     #6
        sta     zObD                    ; free during play (DrawObstacles only)
@px:    asl     zTmp3
        bcc     @clear
        jsr     PlotXY
        jmp     :+
@clear: jsr     UnplotPixel
:       inx
        dec     zObD
        bne     @px
        inc     zTmp2
        lda     zTmp2
        cmp     #6
        bne     @row
        rts

        .segment "RODATA"

; The wait before each block by level, slowest pace first, in BONUS_UNITs.
; In seconds, with nobody boosting: 13.7, 10.5, 8.3, 6.1, 4.4, 2.6, 1.6.
BonusWaits:     .byte   15, 14, 13, 11, 9, 6, 4

        .segment "BSS"

BonusWait:      .res 1                  ; the round's wait
BonusLeft:      .res 1                  ; what's left of it
