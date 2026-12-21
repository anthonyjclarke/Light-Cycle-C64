; Light Cycle C64 Remix — video: VIC bank, font, text mode
;
; The text screens (instructions, and menus to come). The arena and its
; pane are scroll.s; the intro picture sets its own mode in intro.s.

        .include "hw.inc"
        .include "zp.inc"

        .export InitVideo, TextOn, ClearText, PrintText

        .segment "CODE"

; Select VIC bank 1, copy the ROM font to CHARSET, black border.
; Expects IRQs masked (called from InitPlatform).
InitVideo:
        lda     CIA2_DDRA
        ora     #%00000011
        sta     CIA2_DDRA
        lda     CIA2_PRA
        and     #%11111100
        ora     #VIC_BANK_BITS
        sta     CIA2_PRA
        lda     #MEM_CHARROM            ; font ROM visible at $D000, I/O hidden
        sta     CPU_PORT
        ldx     #0
@copy:
        .repeat 8, page
        lda     $D000 + page * $100,x
        sta     CHARSET + page * $100,x
        .endrepeat
        inx
        bne     @copy
        lda     #MEM_IO_ONLY
        sta     CPU_PORT
        lda     #COL_BLACK
        sta     VIC_BORDER
        sta     VIC_BG0
        rts

; Standard text mode (the Oric's TEXT).
TextOn:
        lda     #COL_BLACK              ; the intro picture sets a blue background
        sta     VIC_BG0
        lda     #MEMSETUP_TEXT
        sta     VIC_MEMSETUP
        lda     #$C8
        sta     VIC_CTRL2
        lda     #$1B
        sta     VIC_CTRL1
        rts

; Fill the text screen with A (screen code) and colour RAM with X.
; Oric equivalent: ClearTextScreen.
ClearText:
        ldy     #0
@loop:  sta     TEXT_SCREEN,y
        sta     TEXT_SCREEN + $100,y
        sta     TEXT_SCREEN + $200,y
        sta     TEXT_SCREEN + $2E8,y
        pha
        txa
        sta     COLOUR_RAM,y
        sta     COLOUR_RAM + $100,y
        sta     COLOUR_RAM + $200,y
        sta     COLOUR_RAM + $2E8,y
        pla
        iny
        bne     @loop
        rts

; Print a STR_END-terminated screen-code string to the text screen
; (not 0: '@' is screen code 0).
; zPtr = string, X = column, Y = row, A = colour.
PrintText:
        sta     zTmp3
        lda     CellRowLo,y             ; reuse the 40-byte row table, rebased
        clc
        adc     #<(TEXT_SCREEN - BITMAP_COLOURS)
        sta     zPix
        lda     CellRowHi,y
        adc     #>(TEXT_SCREEN - BITMAP_COLOURS)
        sta     zPix + 1
        txa
        clc
        adc     zPix
        sta     zPix
        bcc     :+
        inc     zPix + 1
:       ldy     #0
@loop:  lda     (zPtr),y
        cmp     #STR_END
        beq     @done
        sta     (zPix),y
        lda     zPix + 1                ; colour RAM = screen + ($D800 - $4400)
        pha
        clc
        adc     #>(COLOUR_RAM - TEXT_SCREEN)
        sta     zPix + 1
        lda     zTmp3
        sta     (zPix),y
        pla
        sta     zPix + 1
        iny
        bne     @loop
@done:  rts

        .segment "RODATA"

CellRowLo:
        .repeat 25, row
        .byte   <(BITMAP_COLOURS + row * 40)
        .endrepeat
CellRowHi:
        .repeat 25, row
        .byte   >(BITMAP_COLOURS + row * 40)
        .endrepeat
