; Light Cycle C64 Remix — the block map
;
; The arena is a map of 128 x 64 characters at MAP. A character is four
; 4x4-pixel blocks of two bits each (BLOCK_EMPTY, BLOCK_P1, BLOCK_P2,
; BLOCK_WALL), so the character code is the contents of its blocks: bits
; 0-1 top left, 2-3 top right, 4-5 bottom left, 6-7 bottom right. The map
; is what the crash test and the computer player read, and scroll.s copies
; it to the screen.
;
; Game coordinates are blocks: x 0-255, y 0-127. These routines keep the
; names and register contracts of the faithful version's pixel routines,
; which in turn kept the Oric's, so the ported game logic calls them
; unchanged:
;
;   PlotXY      X, Y: set the block to zPlotState
;   UnplotPixel X, Y: empty the block
;   PixelSet    X, Y -> C = 1 if the block isn't empty
;
; All three keep X and Y. A y of 128 or more is outside the arena: plots
; are ignored and PixelSet reports it as solid.

        .include "hw.inc"
        .include "zp.inc"

        .importzp zShownCX, zShownCY, zFrontHi
        .export PlotXY, UnplotPixel, PixelSet

        .segment "ZEROPAGE"

zBX:            .res 1                  ; the block being worked on
zBY:            .res 1
zMC:            .res 1                  ; its map column and row
zMR:            .res 1
zQuad:          .res 1                  ; which of the character's four blocks
zBlk:           .res 1
zMap:           .res 2
zScr:           .res 2

        .segment "CODE"

; Empty block (X, Y).
UnplotPixel:
        lda     #BLOCK_EMPTY
        beq     SetBlock

; Set block (X, Y) to zPlotState.
PlotXY:
        lda     zPlotState
        ; fall through

; Set block (X, Y) to state A, in the map and, if that character is on the
; front screen, there too.
SetBlock:
        cpy     #ARENA_H
        bcs     @out
        sta     zBlk
        jsr     BlockAddr
        ldy     zMC
        lda     (zMap),y
        ldx     zQuad
        and     QuadClear,x
        sta     zScr                    ; scratch until the screen address is needed
        lda     zBlk
        asl     a
        asl     a
        ora     zQuad
        tax
        lda     StateBits,x
        ora     zScr
        sta     (zMap),y
        sta     zBlk                    ; the character's new code
        lda     zMC
        sec
        sbc     zShownCX
        cmp     #40
        bcs     @done
        tax
        lda     zMR
        sec
        sbc     zShownCY
        cmp     #ARENA_ROWS
        bcs     @done
        tay
        lda     ScrRowLo,y
        sta     zScr
        lda     ScrRowHi,y
        clc
        adc     zFrontHi
        sta     zScr + 1
        txa
        tay
        lda     zBlk
        sta     (zScr),y
@done:  ldx     zBX
        ldy     zBY
@out:   rts

; C = 1 if block (X, Y) isn't empty.
PixelSet:
        cpy     #ARENA_H
        bcs     @out                    ; outside: solid
        jsr     BlockAddr
        ldy     zMC
        ldx     zQuad
        lda     QuadClear,x
        eor     #$FF
        and     (zMap),y
        cmp     #1                      ; C = (A >= 1)
        ldx     zBX
        ldy     zBY
@out:   rts

; From block (X, Y): zBX, zBY, the map row in zMap, the map column and row
; in zMC and zMR, and the block's place in its character in zQuad.
BlockAddr:
        stx     zBX
        sty     zBY
        tya
        lsr     a
        sta     zMR
        tay
        lda     MapRowLo,y
        sta     zMap
        lda     MapRowHi,y
        sta     zMap + 1
        lda     zBY
        and     #$01
        asl     a
        sta     zQuad
        txa
        lsr     a
        sta     zMC
        txa
        and     #$01
        ora     zQuad
        sta     zQuad
        rts

        .segment "RODATA"

QuadClear:      .byte   $FC, $F3, $CF, $3F      ; clears block q
StateBits:      .repeat 4, state                ; state in block q's place
                .repeat 4, quad
                .byte   state << (quad * 2)
                .endrepeat
                .endrepeat
MapRowLo:       .repeat MAP_H, row
                .byte   <(MAP + row * MAP_W)
                .endrepeat
MapRowHi:       .repeat MAP_H, row
                .byte   >(MAP + row * MAP_W)
                .endrepeat
ScrRowLo:       .repeat ARENA_ROWS, row
                .byte   <(SCREEN_A + row * 40)
                .endrepeat
ScrRowHi:       .repeat ARENA_ROWS, row         ; screen A; add zFrontHi for B
                .byte   >(SCREEN_A + row * 40)
                .endrepeat

        .export MapRowLo, MapRowHi
