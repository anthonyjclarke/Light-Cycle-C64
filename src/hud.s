; Light Cycle C64 Remix — the status pane
;
; The Oric showed names, lives, TIME and scores in the three text rows
; under its HIRES screen (DrawStatusLine, $0BC4). The remix has a four-row
; text pane under the arena (scroll.s), which is rows 20-23 of TEXT_SCREEN,
; and the same things go in it:
;
;             1111111111222222222233333333334
;   01234567890123456789012345678901234567890
;    PLAYER 1  TIME  +------+       COMPUTER    row 20
;    00000000 00000  |      |       00000000    row 21
;    {|  5           |      |          5  {|    row 22
;                    +------+                   row 23
;
; The box is a map of the whole arena, 64 x 32 pixels at one pixel to four
; blocks, in the round's wall colour. Only its frame is characters; the two
; cycles' dots are sprites, placed by scroll.s.
;
; Player 1 is yellow and player 2 cyan, as their trails are. The cycle icon
; is the Oric's GlyphBike, defined into two spare font characters by
; DefineHudGlyphs. The pane's background has to stay black: see scroll.s.

        .include "hw.inc"
        .include "zp.inc"
        .include "screencodes.inc"

        .import WaitTicks
        .import ScoreP1, ScoreP2, TimeDigits, LivesP1, LivesP2
        .import GlyphBike, ArenaWall
        .export DefineHudGlyphs, DrawHud, HudRound, ShowTime, ShowScore, ShowLives, FlashWinner

GLYPH_BIKE      = $1E                   ; screen codes replaced by the cycle icon
GLYPH_FRAME     = $60                   ; eight codes replaced by the map's frame
FRAME_TL        = GLYPH_FRAME
FRAME_T         = GLYPH_FRAME + 1
FRAME_TR        = GLYPH_FRAME + 2
FRAME_L         = GLYPH_FRAME + 3
FRAME_R         = GLYPH_FRAME + 4
FRAME_BL        = GLYPH_FRAME + 5
FRAME_B         = GLYPH_FRAME + 6
FRAME_BR        = GLYPH_FRAME + 7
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
TIME_SHOWN      = 5                     ; last five of TIME's eight digits
FLASHES         = 25                    ; Oric DecideWinner: 25 toggles, ends reversed
FLASH_FRAMES    = 5                     ; Oric FlashDelay ~0.1 s

        .segment "CODE"

; Copy the Oric's two cycle-icon glyphs into the font: the left half
; right-aligned in its cell and the right half left-aligned, so the two
; 6-pixel halves meet as they did on the Oric.
DefineHudGlyphs:
        ldx     #7
@copy:  lda     GlyphBike,x
        sta     CHARSET + GLYPH_BIKE * 8,x
        lda     GlyphBike + 8,x
        asl     a                       ; bits 5-0 -> 7-2
        asl     a
        sta     CHARSET + (GLYPH_BIKE + 1) * 8,x
        dex
        bpl     @copy

        ; The frame glyphs: one byte for the top line, one for the six
        ; middle lines, one for the bottom line.
        ldx     #0
        ldy     #0
@frame: lda     FrameGlyphs,x
        sta     CHARSET + GLYPH_FRAME * 8,y
        lda     FrameGlyphs + 1,x
        .repeat 6, line
        sta     CHARSET + GLYPH_FRAME * 8 + 1 + line,y
        .endrepeat
        lda     FrameGlyphs + 2,x
        sta     CHARSET + GLYPH_FRAME * 8 + 7,y
        inx
        inx
        inx
        tya
        clc
        adc     #8
        tay
        cpy     #8 * 8
        bne     @frame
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

        ldx     #7
@map:   lda     FrameTop,x
        sta     ROW0 + RADAR_COL,x
        lda     FrameMid,x
        sta     ROW1 + RADAR_COL,x
        sta     ROW2 + RADAR_COL,x
        lda     FrameBot,x
        sta     ROW3 + RADAR_COL,x
        dex
        bpl     @map

        lda     #GLYPH_BIKE
        sta     ROW2 + P1_COL
        sta     ROW2 + P2_COL + 6
        lda     #GLYPH_BIKE + 1
        sta     ROW2 + P1_COL + 1
        sta     ROW2 + P2_COL + 7
        lda     #COL_YELLOW
        sta     INK2 + P1_COL
        sta     INK2 + P1_COL + 1
        lda     #COL_CYAN
        sta     INK2 + P2_COL + 6
        sta     INK2 + P2_COL + 7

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

; X = player: their lives digit, beside the cycle icon.
ShowLives:
        ldy     LivesCol,x
        lda     LivesP1,x
        sta     ROW2,y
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
LivesCol:       .byte   P1_COL + 4, P2_COL + 3
NameOfs:        .byte   0, NAME_LEN, NAME_LEN * 2
Names:          .byte   "PLAYER 1"
                .byte   "PLAYER 2"
                .byte   "COMPUTER"
TextTime:       .byte   "TIME"
FrameTop:       .byte   FRAME_TL, FRAME_T, FRAME_T, FRAME_T, FRAME_T, FRAME_T, FRAME_T, FRAME_TR
FrameMid:       .byte   FRAME_L, $20, $20, $20, $20, $20, $20, FRAME_R
FrameBot:       .byte   FRAME_BL, FRAME_B, FRAME_B, FRAME_B, FRAME_B, FRAME_B, FRAME_B, FRAME_BR
FrameGlyphs:    .byte   $FF, $80, $80           ; top left: top, middle and bottom lines
                .byte   $FF, $00, $00           ; top
                .byte   $FF, $01, $01           ; top right
                .byte   $80, $80, $80           ; left
                .byte   $01, $01, $01           ; right
                .byte   $80, $80, $FF           ; bottom left
                .byte   $00, $00, $FF           ; bottom
                .byte   $01, $01, $FF           ; bottom right

        .segment "BSS"

HudSide:        .res 1
HudRev:         .res 1
HudInk:         .res 1
HudCount:       .res 1
FlashLeft:      .res 1
