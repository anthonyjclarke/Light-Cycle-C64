; Light Cycle C64 Remix — boost pick-ups
;
; One at a time, somewhere on the arena, for whichever cycle gets to it
; first: it puts PICKUP_BOOST back in that player's bar. If nobody takes it
; it blinks, goes, and another turns up somewhere else, so one that's been
; walled in isn't there for the rest of the round.
;
; It isn't in the block map, so nothing crashes into it and the computer
; doesn't steer round it. It's a sprite, 4 x 4 blocks, on two of the four
; sprites the crash's shards use: one for the pick-up and one for its dot
; on the pane's map. scroll.s places both (PlaceObjects).
;
; The timers count game-loop frames, so the time to reach one is the same
; distance at any pace. A cycle that isn't boosting goes a block in four
; frames, so PICKUP_LIFE is six times 64 blocks.

        .include "hw.inc"
        .include "zp.inc"

        .import Random, MapRowLo, MapRowHi
        .import BoostLeft, ShowBoost, PickupSfx
        .import ObjectAt, ObjShown
        .export PickupReset, PickupFrame, PickupTake, PickupGlow, PickupClash
        .export PickupUp, PickupX, PickupY, FindSpot, SpotCol, SpotRow

PICKUP_FIRST    = 1                     ; before a round's first one, in 256-frame units
PICKUP_WAIT     = 2                     ; after one goes, before the next
PICKUP_LIFE     = 6                     ; how long one stays; it blinks for the last unit
PICKUP_SIZE     = 4                     ; blocks each way
REACH           = PICKUP_SIZE + 2       ; a bike overhangs its block, so one block round it counts
CHIRP           = 8                     ; ticks the sound rises for

        .segment "CODE"

; For a new round: none, and the wait for the first.
PickupReset:
        lda     #PICKUP_FIRST
        bne     Away

; The one that's up is gone: wait for the next.
PickupGone:
        lda     #PICKUP_WAIT
Away:   sta     PickupLeft
        lda     #0
        sta     PickupUp
        sta     PickupTmr
        sta     ObjShown
        sta     PickupSnd
        rts

; Once a game-loop frame.
PickupFrame:
        inc     PickupTmr
        beq     :+
@out:   rts
:       dec     PickupLeft
        bne     @out
        lda     PickupUp
        bne     PickupGone              ; nobody took it
        lda     #1                      ; if this spot's no good, try another next frame
        sta     PickupLeft
        lda     #$FF
        sta     PickupTmr
        lda     zBonusState             ; a bonus block is growing: wait until it's finished
        bne     @out
        jsr     FindSpot
        bcc     @out
        lda     SpotRow
        asl     a
        sta     PickupY
        tay
        lda     SpotCol
        asl     a
        sta     PickupX
        ldx     #0
        jsr     ObjectAt
        lda     #PICKUP_LIFE
        sta     PickupLeft
        lda     #0
        sta     PickupTmr
        inc     PickupUp
Done:   rts

; Pick a random spot, in map characters: SpotCol, SpotRow is its top left.
; C = 1 if that 2 x 2 and the characters all round it are empty. If they
; aren't, the caller tries again another time.
FindSpot:
        jsr     Random
        lda     zAI
        beq     @duel
        lda     zRnd2
        and     #$7F
        cmp     #MAP_W - 3
        bcs     @bad
        cmp     #2
        bcc     @bad
        sta     SpotCol
        lda     zRnd3
        and     #$3F
        cmp     #MAP_H - 3
        bcs     @bad
        cmp     #2
        bcs     @row
@bad:   clc
        rts
@duel:  lda     zRnd2                   ; two players: inside the one-screen arena
        and     #$1F
        clc
        adc     #DUEL_LEFT / 2 + 2
        sta     SpotCol
        lda     zRnd3
        and     #$0F
        clc
        adc     #DUEL_TOP / 2 + 2
@row:   sta     SpotRow
        tax
        dex
        lda     #4
        sta     zTmp0
@line:  lda     MapRowLo,x
        sta     zPtr
        lda     MapRowHi,x
        sta     zPtr + 1
        ldy     SpotCol
        dey
        lda     (zPtr),y
        iny
        ora     (zPtr),y
        iny
        ora     (zPtr),y
        iny
        ora     (zPtr),y
        bne     @bad
        inx
        dec     zTmp0
        bne     @line
        sec
        rts

; The current cycle has just moved to (zX, zY): does it reach the pick-up?
PickupTake:
        lda     PickupUp
        beq     Done
        lda     zX
        sec
        sbc     PickupX
        clc
        adc     #1
        cmp     #REACH
        bcs     Done
        lda     zY
        sec
        sbc     PickupY
        clc
        adc     #1
        cmp     #REACH
        bcs     Done
        jsr     PickupGone
        lda     #CHIRP
        sta     PickupSnd
        jsr     PickupSfx
        ldx     zPlayer
        lda     BoostLeft,x
        clc
        adc     #PICKUP_BOOST
        cmp     #BOOST_MAX
        bcc     :+
        lda     #BOOST_MAX
:       sta     BoostLeft,x
        jmp     ShowBoost

; Once a tick, just after the frame interrupt: its colour, whether it's
; showing (it blinks before it goes), and the rest of the sound when one's
; been taken.
PickupGlow:
        lda     PickupSnd
        beq     :+
        dec     PickupSnd
        jsr     PickupSfx
:       lda     PickupUp
        beq     @done
        lda     zTick
        lsr     a
        lsr     a
        pha
        and     #$03
        tax
        lda     GlowColour,x
        sta     $D02B
        sta     $D02C
        pla
        ldx     PickupLeft
        cpx     #1
        beq     :+
        lda     #1                      ; not about to go: always on
:       and     #1
        sta     ObjShown
@done:  rts

; C = 1 if a bonus block with its top left at (zTmp1, zBonusRow) would touch
; the pick-up.
PickupClash:
        lda     PickupUp
        beq     @clear
        lda     PickupX
        sec
        sbc     zTmp1
        clc
        adc     #PICKUP_SIZE            ; from 0, just clear on its left, to 10, just clear on its right
        cmp     #11
        bcs     @clear
        lda     PickupY
        sec
        sbc     zBonusRow
        clc
        adc     #PICKUP_SIZE
        cmp     #11
        bcs     @clear
        sec
        rts
@clear: clc
        rts

        .segment "RODATA"

GlowColour:     .byte   COL_LIGHTGREEN, COL_WHITE, COL_LIGHTGREEN, COL_GREEN

        .segment "BSS"

PickupUp:       .res 1                  ; not 0 while one's on the arena
PickupX:        .res 1                  ; its top left block
PickupY:        .res 1
PickupTmr:      .res 1
PickupLeft:     .res 1                  ; 256-frame units until it comes or goes
PickupSnd:      .res 1                  ; ticks of sound left
SpotCol:        .res 1
SpotRow:        .res 1
