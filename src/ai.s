; Light Cycle C64 Remix — the computer player
;
; The Oric's computer (ComputerAI, $1178) looked three pixels ahead and,
; when that was blocked, turned toward the other cycle however tight it was
; that way. This one keeps the look ahead and the boost, and changes how it
; picks a turn:
;
; - blocked ahead, it takes the way with the most room;
; - with a clear run it goes after the other cycle, turning across to it
;   when it's further away to the side than ahead, if there's room there;
; - when its boost is under half and there's a pick-up on the arena, it goes
;   for that instead: straight on until it's level with it, then across.
;
; Room is measured on the map a character (two blocks) at a time: how far
; it's clear that way, plus how far it's clear to each side from halfway
; along. It's a guess at the space, not a count of it, but it's quick.
;
; zOppX / zOppY is the other cycle's position, set by GameLoop, so either
; player can be the computer (the demo runs both).

        .include "hw.inc"
        .include "zp.inc"

        .import PixelSet, MapRowLo, MapRowHi
        .import BoostLeft, PickupUp, PickupX, PickupY
        .export ComputerAI, AIBoost, StepX, StepY, Opposite

AI_BOOST_RANGE  = $1E                   ; boost while 30+ blocks away on either axis
AI_BOOST_READY  = BOOST_MAX * 3 / 4     ; the energy it waits for before it boosts again
LOOK            = 3                     ; blocks it looks ahead
RAY_MAX         = 16                    ; characters it measures each way
HUNT_WAIT       = 12                    ; blocks between turns toward the other cycle
HUNT_MIN        = 8                     ; blocks to the side before one is worth it
HUNT_ROOM       = 32                    ; the least room to turn into for one
FETCH_BELOW     = BOOST_MAX - PICKUP_BOOST      ; the energy it goes for a pick-up under: it has room for all of it
FETCH_RANGE     = 24                    ; and how near it has to be, in blocks each way

; The line drawing's variables are free during play.
RayCol          = zLX0                  ; a map column, and the row after it
RayRow          = zLX1
AtX             = zLY0                  ; the block being looked at
AtY             = zLY1
Way             = zLDX                  ; the direction being tried
Sum             = zLDY                  ; the room found so far
Best            = zLErrX                ; the most room so far, plus 1
Side            = zLErrY                ; the direction across toward the other cycle
Across          = zLSX                  ; how far it is that way
Along           = zLSY                  ; how far it is ahead or behind

        .assert RayRow = RayCol + 1, error, "RayRow must follow RayCol"

        .segment "CODE"

; Steer the current cycle from (zX, zY) along zDir. Result in zInput: a
; direction, or 0 to carry on.
ComputerAI:
        lda     #0
        sta     zInput
        sta     Best
        ldx     zPlayer
        lda     HuntWait,x
        beq     :+
        dec     HuntWait,x
:       ldx     zDir                    ; the quick look: the block in front, where the other cycle may
        lda     zY                      ; just have cut across, and then the two whole characters
        clc                             ; around the last block and its corners. The one between was
        adc     StepY,x                 ; clear a block ago. Empty is the usual answer.
        tay
        lda     zX
        clc
        adc     StepX,x
        tax
        jsr     PixelSet
        bcs     @look
        ldx     zDir
        lda     zY
        clc
        adc     FarY,x
        lsr     a
        tay
        lda     MapRowLo,y
        sta     zPtr
        lda     MapRowHi,y
        sta     zPtr + 1
        lda     zX
        clc
        adc     FarX,x
        lsr     a
        tay
        lda     (zPtr),y
        bne     @look
        cpx     #IN_DOWN
        bcs     @beside
        lda     zPtr                    ; going across, the other character is the one below
        eor     #$80
        sta     zPtr
        bmi     :+
        inc     zPtr + 1
:       lda     (zPtr),y
        beq     Hunt
        bne     @look
@beside:
        iny                             ; going up or down, it's the next one along
        lda     (zPtr),y
        beq     Hunt
@look:  ldx     zDir                    ; something's near: look at each block
        jsr     Blocked
        bcs     @blocked
        jsr     Corners
        bcc     Hunt
        bcs     @corner
@blocked:
        jsr     FindOther               ; straight ahead is out
        jmp     @turn
@corner:
        jsr     FindOther
        ldx     zDir                    ; only a corner is in the way: ahead is still a choice
        jsr     Try
@turn:  ldx     Side                    ; toward the other cycle first: it wins a tie
        jsr     TryTurn
        ldy     Side
        ldx     Opposite,y
        jsr     TryTurn
        lda     zInput
        beq     @done                   ; nowhere to turn: carry on and hope
        cmp     zDir
        beq     :+
        jmp     Turned
:       lda     #0                      ; ahead was best
        sta     zInput
@done:  rts

; A clear run: turn across to the other cycle if that's where it is.
Hunt:   ldx     zPlayer
        lda     HuntWait,x
        bne     @stay
        lda     PickupUp
        beq     @hunt
        lda     BoostLeft,x
        cmp     #FETCH_BELOW
        bcs     @hunt
        lda     PickupX                 ; go for the pick-up: aim at the middle of it
        adc     #2                      ; (C is clear)
        sta     zOppX
        lda     PickupY
        adc     #2
        sta     zOppY
        jsr     DistX
        cmp     #FETCH_RANGE
        bcs     @far
        jsr     DistY
        cmp     #FETCH_RANGE
        bcs     @far
        lda     zDir                    ; until it's level with it there's nothing to do. That's
        cmp     #IN_DOWN                ; nearly always the answer, so it comes first
        bcs     :+
        jsr     DistX
        jmp     :++
:       jsr     DistY
:       cpx     zDir
        bne     :+
        cmp     #2
        bcs     @stay
:       jsr     FindOther
        lda     Across
        cmp     #3
        bcc     @stay                  ; in line with it already
        ldx     zPlayer
        lda     #HUNT_WAIT              ; if there isn't room, don't measure it again at every block
        sta     HuntWait,x
        bne     @go
@stay:  rts
@far:   lda     zPlayer                 ; too far to be worth it: back to the other cycle
        eor     #1
        asl     a
        tax
        lda     zP1X,x
        sta     zOppX
        lda     zP1Y,x
        sta     zOppY
        ldx     zPlayer
@hunt:  lda     #HUNT_WAIT
        sta     HuntWait,x
        jsr     FindOther
        lda     Across
        cmp     #HUNT_MIN
        bcc     NoTurn
        ldx     AlongDir
        cpx     zDir
        bne     @go                     ; it's behind
        cmp     Along
        bcc     NoTurn                     ; further ahead than across: keep going
        beq     NoTurn
@go:    ldx     Side
        jsr     Blocked
        bcs     NoTurn
        ldx     Side
        jsr     Room
        cmp     #HUNT_ROOM
        bcc     NoTurn
        lda     Side
        sta     zInput
Turned: ldx     zPlayer
        lda     #HUNT_WAIT
        sta     HuntWait,x
NoTurn: rts

; Try direction X if the next three blocks that way are clear.
TryTurn:
        stx     Way
        jsr     Blocked
        bcs     TryDone
        ldx     Way
        ; fall through

; Take direction X if it has more room than the best so far.
Try:    stx     Way
        jsr     Room
        clc
        adc     #1
        cmp     Best
        bcc     TryDone
        beq     TryDone
        sta     Best
        lda     Way
        sta     zInput
TryDone:
        rts

; C = 1 if one of the next LOOK blocks in direction X isn't empty. If they
; are all clear, (AtX, AtY) is the last of them.
Blocked:
        lda     zX
        sta     AtX
        lda     zY
        sta     AtY
        lda     #LOOK
        sta     Sum
        stx     Heading
@block: ldx     Heading
        lda     AtX
        clc
        adc     StepX,x
        sta     AtX
        lda     AtY
        clc
        adc     StepY,x
        sta     AtY
        tay
        ldx     AtX
        jsr     PixelSet
        bcs     @done
        dec     Sum
        bne     @block
@done:  rts

; C = 1 if either block beside (AtX, AtY), across zDir, isn't empty.
Corners:
        ldx     AtX
        ldy     AtY
        lda     zDir
        cmp     #IN_DOWN
        bcs     @updown
        dey
        jsr     PixelSet                ; keeps X and Y
        bcs     @done
        iny
        iny
        jmp     PixelSet
@updown:
        dex
        jsr     PixelSet
        bcs     @done
        inx
        inx
        jmp     PixelSet
@done:  rts

; A = the room in direction X, 0 to 3 * RAY_MAX characters. Keeps Way.
Room:
        stx     Heading
        lda     zX
        lsr     a
        sta     RayCol
        lda     zY
        lsr     a
        sta     RayRow
        jsr     Ray
        sta     Sum
        cmp     #0
        beq     @done
        lsr     a                       ; go halfway along it, rounded up
        adc     #0
        sta     AtX
        lda     Heading
        ldx     #0
        cmp     #IN_DOWN
        bcc     :+
        inx                             ; up or down: it's the row that moves
:       and     #IN_RIGHT | IN_DOWN
        bne     @plus
        lda     RayCol,x
        sec
        sbc     AtX
        jmp     @half
@plus:  lda     RayCol,x
        clc
        adc     AtX
@half:  sta     RayCol,x
        txa                             ; then look out to each side
        beq     @sides
        ldx     #IN_LEFT
        jsr     Ray
        ldx     #IN_RIGHT
        bne     @last
@sides: ldx     #IN_UP
        jsr     Ray
        ldx     #IN_DOWN
@last:  clc
        adc     Sum
        sta     Sum
        jsr     Ray
        clc
        adc     Sum
@done:  rts

; A = how many characters are empty in direction X from (RayCol, RayRow),
; not counting that one, up to RAY_MAX. The arena's wall always stops it.
Ray:
        ldy     RayRow
        lda     MapRowLo,y
        sta     zPtr
        lda     MapRowHi,y
        sta     zPtr + 1
        ldy     RayCol
        txa
        ldx     #RAY_MAX
        cmp     #IN_LEFT
        beq     @left
        bcc     @right
        cmp     #IN_DOWN
        beq     @down
@up:    lda     zPtr                    ; a map row is 128 bytes
        eor     #$80
        sta     zPtr
        bpl     :+
        dec     zPtr + 1
:       lda     (zPtr),y
        bne     @hit
        dex
        bne     @up
        beq     @hit
@down:  lda     zPtr
        eor     #$80
        sta     zPtr
        bmi     :+
        inc     zPtr + 1
:       lda     (zPtr),y
        bne     @hit
        dex
        bne     @down
        beq     @hit
@left:  dey
        lda     (zPtr),y
        bne     @hit
        dex
        bne     @left
        beq     @hit
@right: iny
        lda     (zPtr),y
        bne     @hit
        dex
        bne     @right
@hit:   stx     zPtr                    ; RAY_MAX less what's left
        lda     #RAY_MAX
        sec
        sbc     zPtr
        rts

; Where the other cycle is from this one: Side and Across to the side of
; the way it's going, AlongDir and Along on the line it's on.
FindOther:
        jsr     DistX
        pha
        lda     zDir
        cmp     #IN_DOWN
        pla
        bcs     @updown
        sta     Along
        stx     AlongDir
        jsr     DistY
        sta     Across
        stx     Side
        rts
@updown:
        sta     Across
        stx     Side
        jsr     DistY
        sta     Along
        stx     AlongDir
        rts

; A = blocks to the other cycle across the arena, X = which way it is
; (left if it's level).
DistX:
        ldx     #IN_LEFT
        lda     zX
        sec
        sbc     zOppX
        bcs     :+
        eor     #$FF
        adc     #1
        ldx     #IN_RIGHT
:       rts

; The same up and down (up if it's level).
DistY:
        ldx     #IN_UP
        lda     zY
        sec
        sbc     zOppY
        bcs     :+
        eor     #$FF
        adc     #1
        ldx     #IN_DOWN
:       rts

; Boost while 30+ blocks from the other cycle on either axis: sets
; IN_BOOST in zInput. It starts with a good part of a bar and then keeps
; going until it's close or the bar's empty.
AIBoost:
        ldx     zPlayer
        lda     zSlowP1,x
        beq     @far                    ; boosting already
        lda     BoostLeft,x
        cmp     #AI_BOOST_READY
        bcc     @off
@far:
        jsr     DistX
        cmp     #AI_BOOST_RANGE
        bcs     @on
        jsr     DistY
        cmp     #AI_BOOST_RANGE
        bcc     @off
@on:    lda     zInput
        ora     #IN_BOOST
        sta     zInput
@off:   rts

        .segment "RODATA"

; By direction: right 1, left 2, down 4, up 8.
StepX:          .byte   0, 1, $FF, 0, 0, 0, 0, 0, 0
StepY:          .byte   0, 0, 0, 0, 1, 0, 0, 0, $FF
; From a block to the first of the two characters round the end of the look.
FarX:           .byte   0, LOOK, <-LOOK, 0, $FF, 0, 0, 0, $FF
FarY:           .byte   0, $FF, $FF, 0, LOOK, 0, 0, 0, <-LOOK
Opposite:       .byte   0, IN_LEFT, IN_RIGHT, 0, IN_UP, 0, 0, 0, IN_DOWN

        .segment "BSS"

HuntWait:       .res 2                  ; blocks before each player can turn to chase again
AlongDir:       .res 1                  ; which way Along is
Heading:        .res 1                  ; the direction Blocked or Room is working in
