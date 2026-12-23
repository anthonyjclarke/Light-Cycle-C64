; Light Cycle C64 Remix — the status pane
;
; The Oric showed names, lives, TIME and scores in the three text rows
; under its HIRES screen (DrawStatusLine, $0BC4). The remix has a four-row
; text pane under the arena (scroll.s), which is rows 20-23 of TEXT_SCREEN,
; and the same things go in it:
;
;             1111111111222222222233333333334
;   01234567890123456789012345678901234567890
;    PLAYER 1  TIME  mmmmmmmm       COMPUTER    row 20
;    00000000 00000  mmmmmmmm       00000000    row 21
;    *****           mmmmmmmm          *****    row 22
;    bbbbbbbb        mmmmmmmm       bbbbbbbb    row 23
;
; The m's are a map of the whole arena, 64 x 32 pixels at one pixel to four
; blocks, in the round's wall colour. Its 32 characters are a small bitmap
; (RADAR_CHARS) that plot.s lights a pixel of for every block set, so it
; shows the walls, the wedges, both trails and the bonus blocks. The two
; cycles' dots are sprites, placed by scroll.s.
;
; The b's are each player's boost. Player 1's runs down toward the left
; and player 2's toward the right.
;
; Player 1 is yellow and player 2 cyan, as their trails are. Each * is a
; life, a small cycle defined into a spare font character by
; DefineHudGlyphs. The pane's background has to stay black: see scroll.s.

        .include "hw.inc"
        .include "zp.inc"
        .include "screencodes.inc"

        .import WaitTicks
        .import ScoreP1, ScoreP2, TimeDigits, LivesP1, LivesP2
        .import ArenaWall, BoostLeft
        .export ShowBoost, StepBoost
        .export DefineHudGlyphs, DrawHud, HudRound, ShowTime, ShowScore, ShowLives, FlashWinner

BAR_CODE        = $E7                   ; the boost bar's eight characters, after the menu's trail pieces
GLYPH_BIKE      = $1E                   ; screen code replaced by the life icon
MAX_LIVES       = 5
ROW0            = TEXT_SCREEN + PANE_ROW * 40           ; names, TIME
ROW1            = ROW0 + 40                             ; scores, TIME digits
ROW2            = ROW1 + 40                             ; icons, lives
ROW3            = ROW2 + 40
INK0            = COLOUR_RAM + PANE_ROW * 40
INK1            = INK0 + 40
INK2            = INK1 + 40
INK3            = INK2 + 40
P1_COL          = 1                     ; left edge of player 1's eight columns
P2_COL          = 31
TIME_COL        = 11                    ; the label; the digits start a column to its left
NAME_LEN        = 8
SCORE_LEN       = 8
BAR_LEN         = 8                     ; characters, four steps to each
TIME_SHOWN      = 5                     ; last five of TIME's eight digits
FLASHES         = 25                    ; Oric DecideWinner: 25 toggles, ends reversed
FLASH_FRAMES    = 5                     ; Oric FlashDelay ~0.1 s

        .segment "CODE"

; The life icon and the boost bar into their font characters. A piece of
; bar is five lines of its fill over a line that's always there.
DefineHudGlyphs:
        ldx     #7
@copy:  lda     LifeGlyph,x
        sta     CHARSET + GLYPH_BIKE * 8,x
        dex
        bpl     @copy
        ldx     #0
        ldy     #0
@bar:   lda     #0
        jsr     @line
        lda     #5
        sta     HudCount
@fill:  lda     BarFill,y
        jsr     @line
        dec     HudCount
        bne     @fill
        lda     #$FF
        jsr     @line
        lda     #0
        jsr     @line
        iny
        cpy     #8
        bne     @bar
        rts
@line:  sta     CHARSET + BAR_CODE * 8,x
        inx
        rts

; The whole pane: cleared, coloured, labels, icons and every value.
DrawHud:
        ldx     #4 * 40
@clear: lda     #$20
        sta     ROW0 - 1,x
        lda     #COL_WHITE
        sta     INK0 - 1,x
        dex
        bne     @clear

        ldx     #SCORE_LEN - 1
@ink:   lda     #COL_YELLOW
        sta     INK1 + P1_COL,x
        lda     #COL_CYAN
        sta     INK1 + P2_COL,x
        dex
        bpl     @ink
        ldx     #TIME_SHOWN - 1
        lda     #COL_LIGHTGREEN
@tink:  sta     INK1 + TIME_COL - 1,x
        dex
        bpl     @tink
        ldx     #3
@label: lda     TextTime,x
        sta     ROW0 + TIME_COL,x
        dex
        bpl     @label

        ldx     #7                      ; the map: character RADAR_CODE + row * 8 + column
@map:   txa
        ora     #RADAR_CODE
        sta     ROW0 + RADAR_COL,x
        ora     #8
        sta     ROW1 + RADAR_COL,x
        eor     #24                     ; + 8 -> + 16
        sta     ROW2 + RADAR_COL,x
        ora     #8
        sta     ROW3 + RADAR_COL,x
        dex
        bpl     @map

        ldx     #BAR_LEN - 1
@boost: lda     #COL_YELLOW
        sta     INK3 + P1_COL,x
        lda     #COL_CYAN
        sta     INK3 + P2_COL,x
        dex
        bpl     @boost

        ldx     #MAX_LIVES - 1
@lives: lda     #COL_YELLOW
        sta     INK2 + P1_COL,x
        lda     #COL_CYAN
        sta     INK2 + P2_COL + 8 - MAX_LIVES,x
        dex
        bpl     @lives

        lda     #0
        sta     HudRev
        ldx     #0
        jsr     DrawName
        ldx     #1
        jsr     DrawName
        ldx     #0
        jsr     ShowScore
        ldx     #1
        jsr     ShowScore
        ldx     #0
        jsr     ShowLives
        ldx     #1
        jsr     ShowLives
        ; fall through

; TIME's last five digits.
ShowTime:
        ldx     #TIME_SHOWN - 1
@digit: lda     TimeDigits + 8 - TIME_SHOWN,x
        sta     ROW1 + TIME_COL - 1,x
        dex
        bpl     @digit
        rts

; Each round: the map's frame takes the round's wall colour.
HudRound:
        lda     ArenaWall
        ldx     #7
@ink:   sta     INK0 + RADAR_COL,x
        sta     INK1 + RADAR_COL,x
        sta     INK2 + RADAR_COL,x
        sta     INK3 + RADAR_COL,x
        dex
        bpl     @ink
        rts

; X = player: their score.
ShowScore:
        cpx     #0
        bne     @p2
        ldx     #SCORE_LEN - 1
@d1:    lda     ScoreP1,x
        sta     ROW1 + P1_COL,x
        dex
        bpl     @d1
        rts
@p2:    ldx     #SCORE_LEN - 1
@d2:    lda     ScoreP2,x
        sta     ROW1 + P2_COL,x
        dex
        bpl     @d2
        rts

; X = player: an icon for each life they have left. Player 1's run from
; the left and player 2's from the right, so both lose them from the middle.
ShowLives:
        lda     LivesP1,x               ; a digit's screen code
        and     #$0F
        sta     HudCount
        cpx     #0
        bne     @p2
        ldx     #0
@l1:    lda     #$20
        cpx     HudCount
        bcs     :+
        lda     #GLYPH_BIKE
:       sta     ROW2 + P1_COL,x
        inx
        cpx     #MAX_LIVES
        bne     @l1
        rts
@p2:    ldx     #0
        ldy     #MAX_LIVES - 1
@l2:    lda     #$20
        cpx     HudCount
        bcs     :+
        lda     #GLYPH_BIKE
:       sta     ROW2 + P2_COL + 8 - MAX_LIVES,y
        dey
        inx
        cpx     #MAX_LIVES
        bne     @l2
        rts

; X = player: move their boost bar the one step it has just changed by,
; down if they're boosting and up if they aren't. A step only ever changes
; one character, and this runs often enough for that to matter.
StepBoost:
        lda     BoostLeft,x
        lsr     a
        lsr     a                       ; steps left, 0-32
        ldy     zSlowP1,x
        beq     :+
        sec                             ; going up: the character the last step is in
        sbc     #1
:       pha
        lsr     a
        lsr     a
        sta     HudCount                ; which character, counted from the outside
        pla
        and     #$03
        cpy     #1
        adc     #0                      ; and its steps: one more if it's going up
        tay
        txa
        bne     @p2
        ldx     HudCount
        lda     BarLeft,y
        sta     ROW3 + P1_COL,x
        rts
@p2:    lda     #BAR_LEN - 1
        sec
        sbc     HudCount
        tax
        lda     BarRight,y
        sta     ROW3 + P2_COL,x
        rts

; X = player: their whole boost bar, a step for every four units left.
ShowBoost:
        lda     BoostLeft,x
        lsr     a
        lsr     a
        sta     HudCount
        txa
        bne     @p2
        tax
@cell1: jsr     @take
        lda     BarLeft,y
        sta     ROW3 + P1_COL,x
        inx
        cpx     #BAR_LEN
        bne     @cell1
        rts
@p2:    ldx     #BAR_LEN - 1
@cell2: jsr     @take
        lda     BarRight,y
        sta     ROW3 + P2_COL,x
        dex
        bpl     @cell2
        rts
@take:  ldy     #4                      ; Y = this cell's steps, 0 to 4, off HudCount
        lda     HudCount
        sec
        sbc     #4
        bcs     :+
        ldy     HudCount
        lda     #0
:       sta     HudCount
        rts

; A = winner (0/1): toggle their name between normal and reverse 25
; times, as the Oric did; it stays reversed.
FlashWinner:
        sta     HudSide
        lda     #0
        sta     HudRev
        lda     #FLASHES
        sta     FlashLeft
@flash: lda     HudRev
        eor     #$80
        sta     HudRev
        ldx     HudSide
        jsr     DrawName
        ldx     #FLASH_FRAMES
        jsr     WaitTicks
        dec     FlashLeft
        bne     @flash
        rts

; Player X's name (PLAYER 1, PLAYER 2 or COMPUTER) in their colour, each
; character ORed with HudRev.
DrawName:
        ldy     NameCol,x
        lda     NameInk,x
        sta     HudInk
        lda     zAI
        and     AiBit,x
        beq     :+
        ldx     #2                      ; the computer's name
:       lda     NameOfs,x
        tax
        lda     #NAME_LEN
        sta     HudCount
@char:  lda     Names,x
        ora     HudRev
        sta     ROW0,y
        lda     HudInk
        sta     INK0,y
        inx
        iny
        dec     HudCount
        bne     @char
        rts

        .segment "RODATA"

AiBit:          .byte   %01, %10
NameCol:        .byte   P1_COL, P2_COL
NameInk:        .byte   COL_YELLOW, COL_CYAN
NameOfs:        .byte   0, NAME_LEN, NAME_LEN * 2
Names:          .byte   "PLAYER 1"
                .byte   "PLAYER 2"
                .byte   "COMPUTER"
TextTime:       .byte   "TIME"
BarFill:        .byte   $00, $C0, $F0, $FC, $FF, $03, $0F, $3F  ; empty, from the left, full, from the right
BarLeft:        .byte   BAR_CODE, BAR_CODE + 1, BAR_CODE + 2, BAR_CODE + 3, BAR_CODE + 4
BarRight:       .byte   BAR_CODE, BAR_CODE + 5, BAR_CODE + 6, BAR_CODE + 7, BAR_CODE + 4
LifeGlyph:      .byte   %00000000       ; a cycle from the side, seven pixels wide so that
                .byte   %00111000       ; a row of them has gaps
                .byte   %01111100
                .byte   %11111110
                .byte   %11111110
                .byte   %01000100
                .byte   %01000100
                .byte   %00000000

        .segment "BSS"

HudSide:        .res 1
HudRev:         .res 1
HudInk:         .res 1
HudCount:       .res 1
FlashLeft:      .res 1
