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
;
; PlotTrail is PlotXY for a cycle's newest block. The cycle's sprite only
; moves when the frame interrupt next runs, so a block put straight on the
; screen shows in front of the bike until then. It goes in the map at once,
; for the crash test, and TrailShow puts it on the screen once the sprites
; have moved.

        .include "hw.inc"
        .include "zp.inc"

        .importzp zShownCX, zShownCY, zFrontHi
        .export PlotXY, UnplotPixel, PixelSet, RadarClear, RadarOff
        .export PlotTrail, TrailShow

TRAIL_MAX       = 8                     ; blocks waiting: a tick runs up to 6 frames, so 3 for each cycle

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

; Set block (X, Y) to zPlotState in the map, and on the screen at the next
; TrailShow.
PlotTrail:
        txa
        ldx     TrailCount
        sta     TrailX,x
        tya
        sta     TrailY,x
        lda     TrailX,x
        inc     TrailCount
        tax
        lda     #$80
        sta     MapOnly
        jsr     PlotXY
        lda     #0
        sta     MapOnly
        rts

; Put the waiting trail blocks on the front screen. Call it just after the
; frame interrupt has taken the sprites' new positions. X and Y are lost.
TrailShow:
        ldx     TrailCount
        beq     @none
        dex
        stx     TrailCount
        ldy     TrailY,x
        lda     TrailX,x
        tax
        jsr     BlockAddr
        ldy     zMC
        lda     (zMap),y
        sta     zBlk
        jsr     ShowChar
        jmp     TrailShow
@none:  rts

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
        bcc     :+
        rts
:       sta     zBlk
        jsr     BlockAddr
        lda     zBlk                    ; the pane's map: a block that's set lights its pixel, one
        beq     @map                    ; pixel to four blocks each way. Nothing puts one out
        bit     RadarOff                ; until the next round.
        bmi     @map
        lda     zBY
        lsr     a
        lsr     a
        tax                             ; the pixel's row, 0-31
        and     #$18
        asl     a
        asl     a
        asl     a                       ; its character row * 64
        sta     zScr
        txa
        and     #$07
        ora     zScr
        sta     zScr
        lda     zBX
        lsr     a
        lsr     a
        tax                             ; the pixel's column, 0-63
        and     #$38                    ; its character column * 8
        ora     zScr
        tay
        txa
        and     #$07
        tax
        lda     RADAR_CHARS,y
        ora     RadarBit,x
        sta     RADAR_CHARS,y
@map:   ldy     zMC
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
        ; fall through

; Put character code zBlk on the front screen if (zMC, zMR) is on it.
ShowChar:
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
        bit     MapOnly
        bmi     @done
        sta     (zScr),y
@done:  ldx     zBX
        ldy     zBY
        rts

; Wipe the pane's map for a new round and let plots light it again. With
; two players the whole arena is on the screen, so the map stays blank.
RadarClear:
        ldx     #0
        lda     zAI
        bne     :+
        ldx     #$80
:       stx     RadarOff
        lda     #0
        tax
@wipe:  sta     RADAR_CHARS,x
        inx
        bne     @wipe
        rts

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

RadarBit:       .byte   $80, $40, $20, $10, $08, $04, $02, $01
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

        .segment "BSS"

RadarOff:       .res 1                  ; bit 7 set: plots leave the pane's map alone (the crash's debris, two players)
MapOnly:        .res 1                  ; bit 7 set: SetBlock leaves the screen alone
TrailCount:     .res 1                  ; trail blocks waiting for TrailShow
TrailX:         .res TRAIL_MAX
TrailY:         .res TRAIL_MAX
