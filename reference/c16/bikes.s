; Light Cycle C16 - the bikes, as software sprites
; WRITTEN IN 2026. The game logic never sees these. Each tick:
;   RestoreBikes  put back the bitmap bytes and cell colours under both bikes
;   (game logic)  runs on exactly the pixels the Oric had: trails and heads
;   DrawBikes     save what's underneath, draw both bikes over the heads
; So the crash rules stay the Oric's. A bike is drawn opaque over its whole
; rectangle, and while it's in a cell the cell takes the bike's bright ink.
; Designs (21-12-2026, docs/images/cycle-designs.png): side view 9x5 for left
; and right, rear view 5x7 going up, front view 5x7 coming down.

        .include "ted.inc"
        .include "zp.inc"

        .import HiresAddr, CellOfs
        .export DrawBikes, RestoreBikes
        .export BikeX, BikeY, BikeDir, BikeOn, BikeHue, BikeLum

MAX_ROWS        = 8             ; per bike (the tallest image is 7)
MAX_CELLS       = 4             ; a 9x5 or 5x7 image spans at most 2x2 cells

        .code

; Draw bike 0, then bike 1 (bike 1 is on top where they overlap).
DrawBikes:
        ldx     #0
        jsr     DrawBike
        ldx     #1
        jmp     DrawBike

; Undo in reverse order, so overlapping bikes come off cleanly.
RestoreBikes:
        ldx     #1
        jsr     RestoreBike
        ldx     #0
        ; fall through

RestoreBike:
        stx     zTmpB
        ldy     BikeRows,x
        beq     @cells
        txa
        asl     a
        asl     a
        asl     a               ; X * MAX_ROWS
        tax
@row:   lda     SaveLo,x
        sta     zPtr
        lda     SaveHi,x
        sta     zPtrH
        sty     zTmpA
        ldy     #0
        lda     Save0,x
        sta     (zPtr),y
        ldy     #8
        lda     Save1,x
        sta     (zPtr),y
        ldy     zTmpA
        inx
        dey
        bne     @row
        ldx     zTmpB
@cells: lda     #0
        sta     BikeRows,x
        ldy     BikeCells,x
        beq     @done
        sta     BikeCells,x
        txa
        asl     a
        asl     a               ; X * MAX_CELLS
        tax
@cell:  lda     CellLo,x
        sta     zPtr
        lda     CellHi,x
        ora     #>LUMRAM
        sta     zPtrH
        sty     zTmpA
        ldy     #0
        lda     CellLum,x
        sta     (zPtr),y
        lda     CellHi,x
        ora     #>COLRAM
        sta     zPtrH
        lda     CellCol,x
        sta     (zPtr),y
        ldy     zTmpA
        inx
        dey
        bne     @cell
        ldx     zTmpB
@done:  rts

; Draw bike X if it's on: position from BikeX/BikeY (the Oric cycle
; position), image from BikeDir (the Oric's 8 up, 4 down, 2 left, 1 right).
DrawBike:
        stx     zBike
        lda     #0
        sta     BikeRows,x
        sta     BikeCells,x
        lda     BikeOn,x
        bne     :+
        rts
:       txa
        asl     a
        asl     a
        asl     a
        sta     zSave           ; first save slot: bike * MAX_ROWS
        ldy     BikeDir,x
        lda     DirToImage,y
        tay
        lda     BikeX,x
        clc
        adc     ImgDX,y
        sta     zBikeLeft
        lda     BikeY,x
        clc
        adc     ImgDY,y
        sta     zBikeTop
        lda     ImgLo,y
        sta     zImgPtr
        lda     ImgHi,y
        sta     zImgPtrH
        lda     ImgH,y
        sta     zRow
        lda     ImgM0,y
        sta     zMsk0
        lda     ImgM1,y
        sta     zMsk1
        lda     zBikeLeft
        and     #7
        sta     zShift
        tax
        beq     @rows
@mshift:lsr     zMsk0           ; the rectangle mask, shifted once for all rows
        ror     zMsk1
        dex
        bne     @mshift

@rows:  lda     zBikeTop
        cmp     #200            ; off the top (wrapped) or the bottom: skip the row
        bcs     @next
        tay
        ldx     zBikeLeft
        jsr     HiresAddr       ; zPix = the row's left byte
        ldy     #0
        lda     (zImgPtr),y
        sta     zImg0
        iny
        lda     (zImgPtr),y
        sta     zImg1
        ldx     zShift
        beq     @put
@ishift:lsr     zImg0
        ror     zImg1
        dex
        bne     @ishift
@put:   ldx     zSave
        lda     zPix
        sta     SaveLo,x
        lda     zPixH
        sta     SaveHi,x
        ldy     #0
        lda     (zPix),y
        sta     Save0,x
        lda     zMsk0
        eor     #$FF
        and     (zPix),y
        ora     zImg0
        sta     (zPix),y
        ldy     #8              ; the next byte to the right is 8 bytes on
        lda     (zPix),y
        sta     Save1,x
        lda     zMsk1
        eor     #$FF
        and     (zPix),y
        ora     zImg1
        sta     (zPix),y
        inc     zSave
        ldx     zBike
        inc     BikeRows,x
        ldx     zBikeLeft
        ldy     zBikeTop
        jsr     CellOfs         ; colour the cells this row touches
        jsr     AddCell
        lda     zMsk1
        beq     @next
        inc     zCell
        bne     :+
        inc     zCellH
:       jsr     AddCell
@next:  inc     zBikeTop
        lda     zImgPtr
        clc
        adc     #2
        sta     zImgPtr
        bcc     :+
        inc     zImgPtrH
:       dec     zRow
        bne     @rows
        rts

; Give the cell at zCell the bike's ink, saving its colours first, unless
; this bike has done so already.
AddCell:
        ldx     zBike
        lda     BikeCells,x
        sta     zTmpA           ; cells so far
        txa
        asl     a
        asl     a
        tay                     ; Y = this bike's first cell slot
        ldx     zTmpA
        beq     @add
@find:  lda     CellLo,y
        cmp     zCell
        bne     @skip
        lda     CellHi,y
        cmp     zCellH
        beq     @done           ; already ours
@skip:  iny
        dex
        bne     @find
@add:   lda     zCell
        sta     CellLo,y
        sta     zPtr
        lda     zCellH
        sta     CellHi,y
        ora     #>LUMRAM
        sta     zPtrH
        ldx     zBike
        inc     BikeCells,x
        sty     zTmpA
        ldy     #0
        lda     (zPtr),y
        ldy     zTmpA
        sta     CellLum,y
        and     #$F0            ; keep the paper luminance
        ora     BikeLum,x
        ldy     #0
        sta     (zPtr),y
        lda     zCellH
        ora     #>COLRAM
        sta     zPtrH
        lda     (zPtr),y
        ldy     zTmpA
        sta     CellCol,y
        and     #$0F            ; keep the paper hue
        ora     BikeHue,x
        ldy     #0
        sta     (zPtr),y
@done:  rts

        .rodata

DirToImage:                     ; Oric direction 1, 2, 4, 8 to an image
        .byte   0, 0, 1, 0, 2, 0, 0, 0, 3

; Per image: right, left, down, up.
ImgLo:  .byte   <BikeRight, <BikeLeft, <BikeDown, <BikeUp
ImgHi:  .byte   >BikeRight, >BikeLeft, >BikeDown, >BikeUp
ImgH:   .byte   5, 5, 7, 7
ImgDX:  .byte   <-6, <-2, <-2, <-2   ; left column from the cycle's x
ImgDY:  .byte   <-2, <-2, <-4, <-2   ; top row from the cycle's y
ImgM0:  .byte   $FF, $FF, $F8, $F8   ; the rectangle, 9 or 5 pixels wide
ImgM1:  .byte   $80, $80, $00, $00

; Two bytes per row, left-aligned. The nose sits over the Oric head's tip.
BikeRight:
        .byte   $1C, $00        ; ...XXX...
        .byte   $2E, $00        ; ..X.XXX..
        .byte   $7F, $00        ; .XXXXXXX.
        .byte   $BE, $80        ; X.XXXXX.X
        .byte   $41, $00        ; .X.....X.
BikeLeft:
        .byte   $1C, $00        ; ...XXX...
        .byte   $3A, $00        ; ..XXX.X..
        .byte   $7F, $00        ; .XXXXXXX.
        .byte   $BE, $80        ; X.XXXXX.X
        .byte   $41, $00        ; .X.....X.
BikeDown:                       ; front view: headlight
        .byte   $20, $00        ; ..X..
        .byte   $70, $00        ; .XXX.
        .byte   $D8, $00        ; XX.XX
        .byte   $F8, $00        ; XXXXX
        .byte   $70, $00        ; .XXX.
        .byte   $20, $00        ; ..X..
        .byte   $20, $00        ; ..X..
BikeUp:                         ; rear view: tail fin and tail light
        .byte   $20, $00        ; ..X..
        .byte   $20, $00        ; ..X..
        .byte   $70, $00        ; .XXX.
        .byte   $F8, $00        ; XXXXX
        .byte   $D8, $00        ; XX.XX
        .byte   $70, $00        ; .XXX.
        .byte   $20, $00        ; ..X..

        .bss

BikeX:          .res 2          ; Oric cycle position and direction
BikeY:          .res 2
BikeDir:        .res 2
BikeOn:         .res 2          ; 0 = not drawn
BikeHue:        .res 2          ; ink hue * 16
BikeLum:        .res 2          ; ink luminance 0-7
BikeRows:       .res 2          ; rows saved
BikeCells:      .res 2          ; cells saved
SaveLo:         .res 2 * MAX_ROWS
SaveHi:         .res 2 * MAX_ROWS
Save0:          .res 2 * MAX_ROWS
Save1:          .res 2 * MAX_ROWS
CellLo:         .res 2 * MAX_CELLS
CellHi:         .res 2 * MAX_CELLS
CellLum:        .res 2 * MAX_CELLS
CellCol:        .res 2 * MAX_CELLS
