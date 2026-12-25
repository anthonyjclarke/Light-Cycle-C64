; Light Cycle C64 Remix — the bouncer
;
; A spinning blade that roams the arena at half a cycle's pace. It goes in a
; straight line until something solid is in its way, a wall, a trail or a
; bonus block, and then turns to the side one of the cycles is on. It takes
; the two of them in turn, so it favours neither. A cycle that rides into
; it, or that it runs into head on, crashes.
;
; There's one at a time, in every arena but the classic one, so a game's
; first round is free of it. It turns up not far from one of the cycles and
; heading its way, because on an arena this size it could go a whole round
; without being seen. After a while it blinks and goes, and so does one that
; can't move at all, and then another comes. It can be walled in.
;
; It isn't in the block map: it's a sprite that moves a pixel at a time, and
; another for its dot on the pane's map (scroll.s, PlaceObjects). So that
; the computer player steers round it, SteerComputer puts it in the map just
; for the time it takes the computer to make up its mind.
;
; BouncerX and BouncerY are the block it's on its way to, and BouncerProg is
; how many pixels it still has to go to get there.

        .include "hw.inc"
        .include "zp.inc"

        .import PixelSet, MapRowLo, MapRowHi, ArenaNo
        .import StepX, StepY, Opposite, ComputerAI
        .import FindSpot, SpotCol, SpotRow
        .import ObjectAt, ObjWXLo, ObjWXHi, ObjWYLo, ObjWYHi, ObjDotX, ObjDotY, ObjShown
        .export BouncerReset, BouncerFrame, BouncerGlow, BouncerClash, SteerComputer

BOUNCER_WAIT    = 2                     ; before it comes, in units of 256 game-loop frames
BOUNCER_SIZE    = 4                     ; blocks each way
BOUNCER_LIFE    = 5                     ; how long it stays, in the same units; it blinks for the last
CLEAR_OF        = 16                    ; blocks from either cycle that it has to start
WITHIN          = 56                    ; and from the one it's after, at most, each way
OBJ             = 1                     ; its number in PlaceObjects
AI_NEAR         = 12                    ; how close, in blocks, before the computer needs to know

        .segment "CODE"

; For a new round, and for a crash, which wants its sprites.
BouncerReset:
        lda     #0
        sta     BouncerUp
        sta     BouncerTmr
        sta     ObjShown + OBJ
        lda     #BOUNCER_WAIT
        sta     BouncerLeft
Out:    rts

; Once a game-loop frame, after both cycles have moved. Sets zCrashed, with
; zPlayer, zX and zY as MovePlayer leaves them, if it has hit one.
BouncerFrame:
        lda     BouncerUp
        beq     :+
        jmp     Move
:       lda     ArenaNo                 ; none in the classic arena
        beq     Out
        inc     BouncerTmr
        bne     Out
        dec     BouncerLeft
        bne     Out
        lda     #1                      ; if this spot's no good, try another next frame
        sta     BouncerLeft
        lda     #$FF
        sta     BouncerTmr
        jsr     FindSpot
        bcc     Out
        lda     SpotCol
        asl     a
        sta     BouncerX
        lda     SpotRow
        asl     a
        sta     BouncerY
        ldx     #2                      ; not on top of anybody
@near:  lda     BouncerX
        sec
        sbc     zP1X,x
        clc
        adc     #CLEAR_OF
        cmp     #CLEAR_OF * 2
        bcs     @ok
        lda     BouncerY
        sec
        sbc     zP1Y,x
        clc
        adc     #CLEAR_OF
        cmp     #CLEAR_OF * 2
        bcc     Out
@ok:    dex
        dex
        bpl     @near
        jsr     NextWho                 ; and not far from the one it's after
        lda     BouncerX
        sec
        sbc     zP1X,x
        clc
        adc     #WITHIN
        cmp     #WITHIN * 2
        bcs     Out
        lda     BouncerY
        sec
        sbc     zP1Y,x
        clc
        adc     #WITHIN
        cmp     #WITHIN * 2
        bcs     Out
        lda     zFrame                  ; heading its way, across or up and down
        and     #IN_DOWN
        jsr     Toward
        sty     BouncerDir
        lda     #0
        sta     BouncerProg
        sta     BouncerTmr
        lda     #BOUNCER_LIFE
        sta     BouncerLeft
        inc     BouncerUp
        inc     ObjShown + OBJ
        ldx     #OBJ
        lda     BouncerX
        ldy     BouncerY
        jmp     ObjectAt

Move:   inc     BouncerTmr
        bne     :+
        dec     BouncerLeft
        bne     :+
        jmp     BouncerReset            ; its time's up
:       lda     zFrame                  ; it moves a pixel on every other frame, and looks for a
        lsr     a                       ; bike in between
        bcc     @look
        lda     BouncerProg
        bne     @on
        jsr     Step
        lda     BouncerUp
        beq     @done                   ; it had nowhere to go
@on:    dec     BouncerProg
        lda     BouncerDir              ; move its sprite the same pixel. This runs often enough
        cmp     #IN_DOWN                ; for ObjectAt to be too slow
        beq     @down
        bcs     @up
        cmp     #IN_RIGHT
        beq     @right
        lda     ObjWXLo + OBJ
        bne     :+
        dec     ObjWXHi + OBJ
:       dec     ObjWXLo + OBJ
        rts
@right: inc     ObjWXLo + OBJ
        bne     @done
        inc     ObjWXHi + OBJ
        rts
@down:  inc     ObjWYLo + OBJ
        bne     @done
        inc     ObjWYHi + OBJ
        rts
@up:    lda     ObjWYLo + OBJ
        bne     :+
        dec     ObjWYHi + OBJ
:       dec     ObjWYLo + OBJ
        rts
@look:  ldx     #2                      ; is either cycle's nose in it?
@nose:  lda     zP1X,x
        sec
        sbc     BouncerX
        cmp     #BOUNCER_SIZE
        bcs     @next
        lda     zP1Y,x
        sec
        sbc     BouncerY
        cmp     #BOUNCER_SIZE
        bcc     @hit
@next:  dex
        dex
        bpl     @nose
@done:  rts
@hit:   lda     zP1X,x
        sta     zX
        lda     zP1Y,x
        sta     zY
        txa
        lsr     a
        sta     zPlayer
        inc     zCrashed
        rts

; Set off for the next block, turning first if the way's blocked.
Step:   ldy     BouncerDir
        lda     BouncerX
        clc
        adc     StepX,y
        sta     AtX
        lda     BouncerY
        clc
        adc     StepY,y
        sta     AtY
        ldx     #2                      ; a cycle's nose dead ahead isn't something to turn away
@nose:  lda     zP1X,x                  ; from, although it's in the map like the rest of its trail
        sec
        sbc     AtX
        cmp     #BOUNCER_SIZE
        bcs     @next
        lda     zP1Y,x
        sec
        sbc     AtY
        cmp     #BOUNCER_SIZE
        bcc     @go
@next:  dex
        dex
        bpl     @nose
        ldx     BouncerDir
        jsr     Look
        bcc     @go

        jsr     NextWho                 ; blocked: which side is the cycle it's after?
        lda     BouncerDir
        eor     #$FF                    ; across if it was going up or down, and the other way about
        and     #IN_DOWN | IN_UP
        cmp     #IN_DOWN | IN_UP
        beq     :+
        lda     #0
:       jsr     Toward
        sty     BouncerSide
        tya
        tax
        jsr     Look
        bcc     @turn
        ldy     BouncerSide
        ldx     Opposite,y
        jsr     Look
        bcc     @turn
        ldy     BouncerDir
        ldx     Opposite,y
        jsr     Look
        bcc     @turn
        jmp     BouncerReset
@turn:  lda     Trying
        sta     BouncerDir
@go:    ldx     BouncerDir
        lda     BouncerX
        clc
        adc     StepX,x
        sta     BouncerX
        lda     BouncerY
        clc
        adc     StepY,x
        sta     BouncerY
        clc                             ; its dot on the pane's map
        adc     #2
        lsr     a
        lsr     a
        sta     ObjDotY + OBJ
        lda     BouncerX
        clc
        adc     #2
        ror     a
        lsr     a
        sta     ObjDotX + OBJ
        lda     #4
        sta     BouncerProg
        rts

; X = the cycle it's after now, 0 or 2: the other one from last time.
NextWho:
        lda     BouncerWho
        eor     #2
        sta     BouncerWho
        tax
        rts

; Y = the direction toward cycle X: up or down if A isn't 0, else across.
Toward: cmp     #0
        beq     @across
        ldy     #IN_UP
        lda     zP1Y,x
        cmp     BouncerY
        bcc     @done
        ldy     #IN_DOWN
        rts
@across:
        ldy     #IN_LEFT
        lda     zP1X,x
        cmp     BouncerX
        bcc     @done
        ldy     #IN_RIGHT
@done:  rts

; C = 1 if any of the four blocks against it in direction X isn't empty.
Look:   stx     Trying
        lda     BouncerX
        clc
        adc     EdgeX,x
        sta     AtX
        lda     BouncerY
        clc
        adc     EdgeY,x
        sta     AtY
        cpx     #IN_DOWN                ; the quick look: if the two or three characters they're in
        bcs     @row                    ; are empty, so are they, and that's nearly always so
        lda     AtY
        jsr     CharAt
        bne     @slow
        lda     AtY
        clc
        adc     #2
        jsr     CharAt
        bne     @slow
        lda     AtY
        clc
        adc     #3
        jsr     CharAt
        bne     @slow
        clc
        rts
@row:   lda     AtY
        lsr     a
        tay
        lda     MapRowLo,y
        sta     zPtr
        lda     MapRowHi,y
        sta     zPtr + 1
        lda     AtX
        lsr     a
        tay
        lda     (zPtr),y
        iny
        ora     (zPtr),y
        bne     @slow
        lda     AtX
        clc
        adc     #3
        ror     a
        tay
        lda     (zPtr),y
        bne     @slow
        clc
        rts
@slow:  lda     #BOUNCER_SIZE
        sta     Count
@block: ldx     AtX
        ldy     AtY
        jsr     PixelSet
        bcs     @done
        lda     Trying
        cmp     #IN_DOWN
        bcs     @along
        inc     AtY
        bne     @next
@along: inc     AtX
@next:  dec     Count
        bne     @block
        clc
@done:  rts

; A = the map's character at block (AtX, A).
CharAt: lsr     a
        tay
        lda     MapRowLo,y
        sta     zPtr
        lda     MapRowHi,y
        sta     zPtr + 1
        lda     AtX
        lsr     a
        tay
        lda     (zPtr),y
        rts

; Once a tick, just after the frame interrupt: it spins and flashes.
BouncerGlow:
        lda     BouncerUp
        beq     @done
        lda     zTick
        lsr     a
        lsr     a
        and     #$01
        tax
        lda     BladeColour,x
        sta     $D02D
        sta     $D02E
        txa
        clc
        adc     #(SPRITE_SHAPES - $4000) / 64 + BLADE_SHAPE
        sta     SCREEN_A + $3FE
        sta     SCREEN_B + $3FE
        lda     #1
        ldx     BouncerLeft
        cpx     #1                      ; about to go: it blinks, but it's still there
        bne     :+
        lda     zTick
        lsr     a
        lsr     a
        lsr     a
        and     #$01
:       sta     ObjShown + OBJ
@done:  rts

; C = 1 if a bonus block with its top left at (zTmp1, zBonusRow) would touch
; it.
BouncerClash:
        lda     BouncerUp
        beq     @clear
        lda     BouncerX
        sec
        sbc     zTmp1
        clc
        adc     #BOUNCER_SIZE + 1       ; a block further than for a pick-up: it may be on its way in
        cmp     #13
        bcs     @clear
        lda     BouncerY
        sec
        sbc     zBonusRow
        clc
        adc     #BOUNCER_SIZE + 1
        cmp     #13
        bcs     @clear
        sec
        rts
@clear: clc
        rts

; ComputerAI, with the bouncer in the map if it's close enough to matter.
; It's three characters square there, a block or two over its size.
SteerComputer:
        lda     BouncerUp
        beq     @plain
        lda     zX
        sec
        sbc     BouncerX
        clc
        adc     #AI_NEAR
        cmp     #AI_NEAR * 2 + BOUNCER_SIZE
        bcs     @plain
        lda     zY
        sec
        sbc     BouncerY
        clc
        adc     #AI_NEAR
        cmp     #AI_NEAR * 2 + BOUNCER_SIZE
        bcc     @stamp
@plain: jmp     ComputerAI
@stamp: lda     BouncerX
        sec
        sbc     #1
        lsr     a
        sta     StampCol
        lda     BouncerY
        sec
        sbc     #1
        lsr     a
        sta     StampRow
        ldx     #0
@put:   jsr     StampLine
        .repeat 3, n
        lda     (zPtr),y
        sta     Under + n,x
        lda     #$FF
        sta     (zPtr),y
        .if n < 2
        iny
        .endif
        .endrepeat
        jsr     NextLine
        bne     @put
        jsr     ComputerAI
        ldx     #0
@back:  jsr     StampLine
        .repeat 3, n
        lda     Under + n,x
        sta     (zPtr),y
        .if n < 2
        iny
        .endif
        .endrepeat
        jsr     NextLine
        bne     @back
        rts

; zPtr and Y = the stamp's first character on the line X is up to: 0, 3, 6.
StampLine:
        lda     ThirdOf,x
        clc
        adc     StampRow
        tay
        lda     MapRowLo,y
        sta     zPtr
        lda     MapRowHi,y
        sta     zPtr + 1
        ldy     StampCol
        rts

; X += 3; Z = 1 after the last line.
NextLine:
        inx
        inx
        inx
        cpx     #9
        rts

        .segment "RODATA"

EdgeX:          .byte   0, BOUNCER_SIZE, $FF, 0, 0, 0, 0, 0, 0          ; by direction: the blocks against
EdgeY:          .byte   0, 0, 0, 0, BOUNCER_SIZE, 0, 0, 0, $FF          ; that side of it
ThirdOf:        .byte   0, 0, 0, 1, 1, 1, 2
BladeColour:    .byte   COL_LIGHTRED, COL_WHITE

        .segment "BSS"

BouncerUp:      .res 1                  ; not 0 while there's one on the arena
BouncerX:       .res 1                  ; the top left block it's going to
BouncerY:       .res 1
BouncerProg:    .res 1                  ; pixels to go, 0 to 4
BouncerDir:     .res 1                  ; IN_*
BouncerWho:     .res 1                  ; the cycle it turned toward last, 0 or 2
BouncerSide:    .res 1
BouncerTmr:     .res 1
BouncerLeft:    .res 1
Trying:         .res 1
AtX:            .res 1
AtY:            .res 1
Count:          .res 1
StampCol:       .res 1
StampRow:       .res 1
Under:          .res 9                  ; the map under the stamp
