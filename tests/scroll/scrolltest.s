; Light Cycle C64 Remix — Phase 1 scroll test
;
; A standalone program, not part of the game. It proves the two risky parts
; of the scrolling character arena (docs/REMIX_PLAN.md, Option C):
;
;   1. A block map scrolled in eight directions. The world is 128x64
;      characters at MAP. A character is four 4x4-pixel blocks, two bits
;      each (0 empty, 1 P1 trail, 2 P2 trail, 3 wall), so the character
;      code is the contents of its blocks and the map is the collision
;      record.
;   2. A fixed four-row pane under it, on PAL and NTSC.
;
; Two cycles wander the world leaving trails. The view follows cycle 0.
; Joystick 2 steers cycle 0 and fire boosts it; left alone, it steers itself.
;
; Screen layout, by raster line:
;
;    55-207  arena: 38 columns, 24-row timing, multicolour text, both fine
;            scrolls. Character rows start on line 48 + ys, so 20 rows have
;            always started by line 207 and all have finished by line 214.
;   208-215  black gap: ECM + MCM together is an invalid mode and shows
;            black. The vertical scroll is walked 6 -> 0 here so that no
;            line matches it until 216.
;   216-247  pane: 40 columns, hires text, vertical scroll 0. The VIC's row
;            counter has passed 20 rows, so the pane is rows 20-23 of the
;            pane screen and of colour RAM.
;
; The switch into the gap is the only timed write. It has to land in the
; horizontal border at the end of line 207, and line 207 is a bad line when
; ys = 7, which takes 40-odd cycles from the CPU, so the wait before the
; write has two lengths.

        .include "hw.inc"

; ---------------------------------------------------------------- layout

; The map, its size and the block characters' address come from hw.inc, as
; the game's do. The screens are the test's own.

VIEW_A        = $4400                 ; arena screens, double buffered
VIEW_B        = $4800
PANE_SCREEN     = $4C00                 ; rows 20-23 are shown
PANE_CHARS      = $5800                 ; ROM font copy
SPRITE_SHAPE    = $4000                 ; shape 0 of bank 1

VIEW_W          = 304                   ; visible arena pixels
VIEW_H          = 153
CAM_MAX_X       = MAP_W * 8 - VIEW_W    ; 720
CAM_MAX_Y       = MAP_H * 8 - VIEW_H    ; 359
CAM_STEP        = 3                     ; most the view moves in a frame
LEAD            = 48                    ; pixels the view leads the cycle by

D018_A          = ((VIEW_A - $4000) / $400) << 4 | ((ARENA_CHARS - $4000) / $400)
D018_B          = ((VIEW_B - $4000) / $400) << 4 | ((ARENA_CHARS - $4000) / $400)
D018_PANE       = ((PANE_SCREEN - $4000) / $400) << 4 | ((PANE_CHARS - $4000) / $400)

LINE_FRAME      = 252                   ; frame IRQ: below the bottom border's start
LINE_SPLIT      = 204                   ; split IRQ fires here and waits for 207
LINE_CUT        = 207                   ; last arena line
LINE_PANE       = 216                   ; the pane's first line

COL_BG          = COL_BLACK
COL_P1          = COL_YELLOW
COL_P2          = COL_CYAN
COL_WALL        = COL_BLUE              ; multicolour text: colours 0-7 only
COL_FRAME       = COL_DARKGREY

SHOW_RASTERTIME = 0                     ; 1: border turns red while the arena is redrawn
.ifndef SHOW_CUT
SHOW_CUT        = 0                     ; 1: the timed write goes to the border colour instead
.endif

; Sprite position of a world pixel at the view's top left corner. The
; marker is a 6x6 box drawn one pixel outside the 4x4 block.
SPR_X0          = 31 - 1
SPR_Y0          = 54 - 1

; Text in screen codes
.repeat 26, i
        .charmap $41 + i, $01 + i
.endrepeat

; ---------------------------------------------------------------- zero page

        .segment "ZEROPAGE"

zTick:          .res 1                  ; frames, counted by the frame IRQ
zReady:         .res 1                  ; main has a new set of pending values
zPendD011:      .res 1                  ; pending, written by main
zPendD016:      .res 1
zPendD018:      .res 1
zPendSprX:      .res 2
zPendSprY:      .res 2
zPendSprMsb:    .res 1
zPendSprOn:     .res 1
zLiveD011:      .res 1                  ; live, owned by the IRQ
zLiveD016:      .res 1
zLiveD018:      .res 1
zSplitBad:      .res 1                  ; non-zero when line 207 is a bad line (ys = 7)
zIsPAL:         .res 1

zCam:           .res 4                  ; view: x lo, x hi, y lo, y hi (pixels)
zTgt:           .res 4                  ; where it's heading
zDiff:          .res 2
zShownCX:       .res 1                  ; map column and row at the front screen's top left
zShownCY:       .res 1
zFrontHi:       .res 1                  ; 0 = screen A is in front, 4 = screen B
zNewCX:         .res 1
zNewCY:         .res 1

zBike:          .res 1                  ; cycle being moved
zBX:            .res 1                  ; block coordinates for PlotBlock / BlockAt
zBY:            .res 1
zState:         .res 1
zMC:            .res 1                  ; map column and row
zMR:            .res 1
zQuad:          .res 1
zCand:          .res 1
zMap:           .res 2
zScr:           .res 2
zPtr:           .res 2
zTmp:           .res 2
zWX:            .res 2                  ; a cycle's world pixel position
zWY:            .res 2
zRnd:           .res 1
zManual:        .res 1                  ; the joystick has been used
zJoy:           .res 1
zCrash:         .res 1
zLate:          .res 1                  ; frames the main loop missed
zRedraws:       .res 2
zLoopTick:      .res 1

; ---------------------------------------------------------------- start

        .segment "LOADADDR"
        .word   $0801

        .segment "EXEHDR"
        .word   @next
        .word   10
        .byte   $9E, "2061", 0          ; SYS 2061
@next:  .word   0

        .segment "CODE"

Start:
        sei
        ldx     #$FF
        txs
        lda     #MEM_CHARROM
        sta     CPU_PORT
        jsr     CopyFont                ; needs the character ROM
        lda     #MEM_IO_ONLY
        sta     CPU_PORT
        lda     #$7F
        sta     CIA1_ICR                ; no CIA interrupts
        sta     CIA2_ICR
        lda     CIA1_ICR
        lda     CIA2_ICR

        lda     #0
        tax
@zp:    sta     $02,x
        inx
        cpx     #$FE
        bne     @zp
        lda     #$A7
        sta     zRnd

        jsr     DetectPAL
        jsr     MakeBlockChars
        jsr     MakeSprite
        jsr     InitScreens
        jsr     InitVideo
        jsr     NewWorld
        jsr     InitIrq
        cli

MainLoop:
        lda     zTick
@wait:  cmp     zTick
        beq     @wait
        lda     zTick
        sta     zLoopTick

        jsr     ReadJoystick
        ldx     #0
        jsr     MoveBike
        ldx     #1
        jsr     MoveBike
        jsr     UpdateCamera
        jsr     ScrollUpdate
        jsr     PlaceSprites
        jsr     ShowNumbers
        lda     #1
        sta     zReady

        lda     zTick                   ; still the same frame?
        cmp     zLoopTick
        beq     :+
        inc     zLate
:       lda     zCrash
        beq     MainLoop
        jsr     NewWorld
        jmp     MainLoop

; ---------------------------------------------------------------- set-up

; Copy the ROM's upper case font to PANE_CHARS. Called with the character
; ROM banked in and interrupts off.
CopyFont:
        ldx     #0
@copy:  .repeat 8, page
        lda     $D000 + page * $100,x
        sta     PANE_CHARS + page * $100,x
        .endrepeat
        inx
        bne     @copy
        rts

; PAL has 312 raster lines, NTSC 262 or 263: the highest line's low byte is
; $37 on PAL and $05 or $06 on NTSC.
DetectPAL:
@w0:    lda     VIC_RASTER
@w1:    cmp     VIC_RASTER
        beq     @w1
        bmi     @w0
        ldx     #0
        cmp     #$20
        bcc     :+
        inx
:       stx     zIsPAL
        rts

; Build the block characters. Character c holds four blocks: bits 0-1 top
; left, 2-3 top right, 4-5 bottom left, 6-7 bottom right. A block is two
; multicolour pixels wide, so its state doubled up fills a nibble.
MakeBlockChars:
        lda     #<ARENA_CHARS
        sta     zPtr
        lda     #>ARENA_CHARS
        sta     zPtr + 1
        ldx     #0                      ; character code
@char:  txa
        and     #$03
        tay
        lda     NibbleHi,y
        sta     zTmp
        txa
        lsr     a
        lsr     a
        and     #$03
        tay
        lda     NibbleLo,y
        ora     zTmp
        ldy     #3
@top:   sta     (zPtr),y
        dey
        bpl     @top
        txa
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        and     #$03
        tay
        lda     NibbleHi,y
        sta     zTmp
        txa
        rol     a
        rol     a
        rol     a
        and     #$03
        tay
        lda     NibbleLo,y
        ora     zTmp
        ldy     #7
@bot:   sta     (zPtr),y
        dey
        cpy     #3
        bne     @bot
        lda     zPtr
        clc
        adc     #8
        sta     zPtr
        bcc     :+
        inc     zPtr + 1
:       inx
        bne     @char
        lda     #$C0                    ; the empty character: a grid dot in the wall colour
        sta     ARENA_CHARS
        rts

; A 6x6 hollow box in the sprite's top left corner.
MakeSprite:
        ldx     #63
        lda     #0
@clear: sta     SPRITE_SHAPE,x
        dex
        bpl     @clear
        lda     #$FC
        sta     SPRITE_SHAPE
        sta     SPRITE_SHAPE + 15
        lda     #$84
        sta     SPRITE_SHAPE + 3
        sta     SPRITE_SHAPE + 6
        sta     SPRITE_SHAPE + 9
        sta     SPRITE_SHAPE + 12
        rts

; Clear the three screens, set colour RAM (the arena rows never change
; again), write the pane's fixed text and the sprite pointers.
InitScreens:
        ldx     #0
@clear: lda     #0
        sta     VIEW_A,x
        sta     VIEW_A + $100,x
        sta     VIEW_A + $200,x
        sta     VIEW_A + $300,x
        sta     VIEW_B,x
        sta     VIEW_B + $100,x
        sta     VIEW_B + $200,x
        sta     VIEW_B + $300,x
        lda     #$20
        sta     PANE_SCREEN,x
        sta     PANE_SCREEN + $100,x
        sta     PANE_SCREEN + $200,x
        sta     PANE_SCREEN + $300,x
        lda     #COL_WALL | $08         ; bit 3: multicolour character
        sta     COLOUR_RAM,x
        sta     COLOUR_RAM + $100,x
        sta     COLOUR_RAM + $200,x
        sta     COLOUR_RAM + $300,x
        inx
        bne     @clear

        ldx     #39
@text:  lda     PaneText0,x
        sta     PANE_SCREEN + 20 * 40,x
        lda     PaneText1,x
        sta     PANE_SCREEN + 21 * 40,x
        lda     PaneText2,x
        sta     PANE_SCREEN + 22 * 40,x
        lda     PaneText3,x
        sta     PANE_SCREEN + 23 * 40,x
        lda     #COL_WHITE
        sta     COLOUR_RAM + 20 * 40,x
        lda     #COL_LIGHTGREEN
        sta     COLOUR_RAM + 21 * 40,x
        sta     COLOUR_RAM + 22 * 40,x
        lda     #COL_GREY
        sta     COLOUR_RAM + 23 * 40,x
        dex
        bpl     @text

        lda     #(SPRITE_SHAPE - $4000) / 64
        ldx     #7
@ptrs:  sta     VIEW_A + $3F8,x
        sta     VIEW_B + $3F8,x
        sta     PANE_SCREEN + $3F8,x
        dex
        bpl     @ptrs
        rts

InitVideo:
        lda     CIA2_DDRA
        ora     #$03
        sta     CIA2_DDRA
        lda     CIA2_PRA
        and     #$FC
        ora     #VIC_BANK_BITS
        sta     CIA2_PRA
        lda     #COL_FRAME
        sta     VIC_BORDER
        lda     #COL_BG
        sta     VIC_BG0
        lda     #COL_P1
        sta     $D022
        lda     #COL_P2
        sta     $D023
        lda     #0
        sta     $7FFF                   ; what the VIC shows between character rows
        sta     $D015                   ; sprites off
        sta     $D017                   ; no expansion
        sta     $D01D
        sta     $D01C                   ; hires sprites
        sta     $D01B                   ; in front of the arena
        lda     #COL_WHITE
        sta     $D027
        lda     #COL_LIGHTGREEN
        sta     $D028
        lda     #$17                    ; ys = 7, 24 rows
        sta     zLiveD011
        sta     zPendD011
        lda     #$17                    ; xs = 7, 38 columns, multicolour
        sta     zLiveD016
        sta     zPendD016
        lda     #D018_A
        sta     zLiveD018
        sta     zPendD018
        rts

InitIrq:
        lda     #<IrqFrame
        sta     VEC_IRQ
        lda     #>IrqFrame
        sta     VEC_IRQ + 1
        lda     #<Nmi
        sta     VEC_NMI
        lda     #>Nmi
        sta     VEC_NMI + 1
        lda     #LINE_FRAME
        sta     VIC_RASTER
        lda     #$1B
        sta     VIC_CTRL1
        lda     #$01
        sta     VIC_IRQ_MASK
        sta     VIC_IRQ_FLAG
        rts

; ---------------------------------------------------------------- interrupts

; Line 252: take the main loop's pending values if a full set is ready, set
; the arena's registers for the coming frame, count the frame.
IrqFrame:
        pha
        txa
        pha
        lda     #$01
        sta     VIC_IRQ_FLAG
        lda     zReady
        beq     @keep
        lda     zPendD011
        sta     zLiveD011
        lda     zPendD016
        sta     zLiveD016
        lda     zPendD018
        sta     zLiveD018
        lda     zPendSprX
        sta     $D000
        lda     zPendSprY
        sta     $D001
        lda     zPendSprX + 1
        sta     $D002
        lda     zPendSprY + 1
        sta     $D003
        lda     zPendSprMsb
        sta     $D010
        lda     zPendSprOn
        sta     $D015
        lda     #0
        sta     zReady
@keep:  lda     zLiveD011
        sta     VIC_CTRL1
        and     #$07
        eor     #$07                    ; Z when ys = 7
        beq     :+
        lda     #$FF
:       eor     #$FF                    ; $FF when ys = 7, else 0
        sta     zSplitBad
        lda     zLiveD016
        sta     VIC_CTRL2
        lda     zLiveD018
        sta     VIC_MEMSETUP
        inc     zTick
        lda     #LINE_SPLIT
        sta     VIC_RASTER
        lda     #<IrqSplit
        sta     VEC_IRQ
        lda     #>IrqSplit
        sta     VEC_IRQ + 1
        pla
        tax
        pla
Nmi:    rti

; Line 204: wait for line 207, cut to black in its right border, walk the
; vertical scroll through the gap, then switch the pane on at line 215.
IrqSplit:
        pha
        txa
        pha
        tya
        pha
        lda     #$01
        sta     VIC_IRQ_FLAG
        .if SHOW_CUT .or .defined(JITTER) ; vary the handler's phase against the raster, as the
        lda     zTick                   ; game's busier main loop does
        and     #$07
        tax
:       dex
        bpl     :-
        .endif
        ldx     #$5E                    ; ECM (black with MCM), 25 rows, ys = 6
        ldy     #$18                    ; still MCM, 40 columns, xs = 0
        lda     #LINE_CUT
@w207:  cmp     VIC_RASTER
        bne     @w207
        ; Line 207, cycle 3-9, with the carry set by the compare. Two writes
        ; make the cut. The first changes only the vertical scroll, to 6, so
        ; that line 208 can't be a bad line: it shows nothing, so it needs no
        ; timing. The second turns the picture black and is timed to land
        ; once the 38-column window has closed, but it's harmless if sprites
        ; push it into line 208. (One write did both jobs until 0.3.2. With
        ; ys = 0, if it slipped into line 208 the VIC counted a row too many
        ; and the pane came out a row high.) When ys = 7, line 207 is a bad
        ; line: the VIC does the waiting, and line 208 is safe anyway.
        lda     zSplitBad               ; 3
        bne     @cut                    ; 2
        lda     zLiveD011               ; 3
        and     #$F8                    ; 2
        ora     #$06                    ; 2
        sta     VIC_CTRL1               ; 4
        lda     #7                      ; 2
@delay: sbc     #1                      ; 7 x 5 - 1 = 34: the second write is at cycle 59-65
        bne     @delay
@cut:
        .if SHOW_CUT
        stx     VIC_BORDER              ; same cycle as the real write; the split itself is lost
        .else
        stx     VIC_CTRL1
        .endif
        sty     VIC_CTRL2               ; widen to 40 columns before line 208's left edge
        lda     #LINE_CUT + 4
@w211:  cmp     VIC_RASTER
        bne     @w211
        lda     #$58                    ; still black, ys = 0: next match is line 216
        sta     VIC_CTRL1
        .if SHOW_CUT
        lda     #COL_FRAME
        sta     VIC_BORDER
        .endif
        lda     #LINE_PANE - 1
@w215:  cmp     VIC_RASTER
        bne     @w215
        lda     #D018_PANE
        sta     VIC_MEMSETUP
        lda     #$18                    ; text, 25 rows, ys = 0
        sta     VIC_CTRL1
        lda     #$08                    ; hires, 40 columns, xs = 0
        sta     VIC_CTRL2
        lda     #LINE_FRAME
        sta     VIC_RASTER
        lda     #<IrqFrame
        sta     VEC_IRQ
        lda     #>IrqFrame
        sta     VEC_IRQ + 1
        pla
        tay
        pla
        tax
        pla
        rti

; ---------------------------------------------------------------- the world

; Clear the map, wall it in, scatter pillars, put the cycles at their starts.
NewWorld:
        lda     #<MAP
        sta     zPtr
        lda     #>MAP
        sta     zPtr + 1
        ldx     #>(MAP_W * MAP_H)       ; pages
        ldy     #0
        tya
@clear: sta     (zPtr),y
        iny
        bne     @clear
        inc     zPtr + 1
        dex
        bne     @clear

        lda     #$80                    ; keep PlotBlock off the screens while building
        sta     zShownCX
        sta     zShownCY
        lda     #3
        sta     zState
        ldx     #0                      ; top and bottom walls
@horiz: stx     zBX
        lda     #0
        sta     zBY
        jsr     PlotBlock
        lda     #MAP_H * 2 - 1
        sta     zBY
        jsr     PlotBlock
        ldx     zBX
        inx
        bne     @horiz
        ldx     #MAP_H * 2 - 1          ; side walls
@vert:  stx     zBY
        lda     #0
        sta     zBX
        jsr     PlotBlock
        lda     #MAP_W * 2 - 1
        sta     zBX
        jsr     PlotBlock
        ldx     zBY
        dex
        bpl     @vert

        ; 2x2-block pillars every 16 blocks, offset by one block so each
        ; straddles four characters.
        lda     #9
        sta     zWY                     ; by
@prow:  lda     #9
        sta     zWX                     ; bx
@pcol:  lda     zWX
        sta     zBX
        lda     zWY
        sta     zBY
        jsr     PlotBlock
        inc     zBX
        jsr     PlotBlock
        inc     zBY
        jsr     PlotBlock
        dec     zBX
        jsr     PlotBlock
        lda     zWX
        clc
        adc     #16
        sta     zWX
        bcc     @pcol
        lda     zWY
        clc
        adc     #16
        sta     zWY
        bpl     @prow

        ldx     #1
@bikes: lda     StartBX,x
        sta     BikeBX,x
        lda     StartBY,x
        sta     BikeBY,x
        lda     StartDir,x
        sta     BikeDir,x
        lda     #0
        sta     BikeProg,x
        lda     #1
        sta     BikeSpeed,x
        dex
        bpl     @bikes
        lda     #0
        sta     zCrash
        ; fall through: show the view's current position from the new map

; Redraw the back screen from the map at the view's position and bring it
; to the front at the next frame IRQ.
ForceRedraw:
        jsr     ViewRegisters
        jmp     Redraw

; Set the block at (zBX, zBY) to zState, in the map and, if it's on the
; front screen, there too. Keeps nothing.
PlotBlock:
        jsr     BlockAddr
        ldy     zMC
        lda     (zMap),y
        ldx     zQuad
        and     QuadClear,x
        sta     zTmp
        lda     zState
        asl     a
        asl     a
        ora     zQuad
        tax
        lda     StateBits,x
        ora     zTmp
        sta     (zMap),y
        pha
        lda     zMC
        sec                             ; 2
        sbc     zShownCX
        cmp     #40
        bcs     @off
        tax
        lda     zMR
        sec                             ; 2
        sbc     zShownCY
        cmp     #ARENA_ROWS
        bcs     @off
        tay
        lda     ScrRowLo,y
        sta     zScr
        lda     ScrRowHi,y
        clc
        adc     zFrontHi
        sta     zScr + 1
        txa
        tay
        pla
        sta     (zScr),y
        rts
@off:   pla
        rts

; Z = 1 if the block at (zBX, zBY) is empty.
BlockAt:
        jsr     BlockAddr
        ldy     zMC
        ldx     zQuad
        lda     QuadClear,x
        eor     #$FF
        and     (zMap),y
        rts

; zMap = the map row of block row zBY, zMC / zMR = map column and row,
; zQuad = which of the character's four blocks.
BlockAddr:
        lda     zBY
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
        lda     zBX
        lsr     a
        sta     zMC
        lda     zBX
        and     #$01
        ora     zQuad
        sta     zQuad
        rts

; ---------------------------------------------------------------- the cycles

ReadJoystick:
        lda     CIA1_PRA                ; joystick 2, active low
        eor     #$FF
        and     #$1F
        sta     zJoy
        and     #$0F
        beq     :+
        sta     zManual
:       ldx     #1
        lda     zJoy
        and     #$10
        beq     :+
        inx                             ; fire: two pixels a frame
:       stx     BikeSpeed
        rts

; Move cycle X along. Every four pixels it arrives on a new block, leaves
; its trail there and chooses where to go next.
MoveBike:
        stx     zBike
        lda     BikeProg,x
        clc
        adc     BikeSpeed,x
        sta     BikeProg,x
        cmp     #4
        bcs     :+
        rts
:       sbc     #4
        sta     BikeProg,x
        ldy     BikeDir,x
        lda     BikeBX,x
        clc
        adc     DirDX,y
        sta     BikeBX,x
        sta     zBX
        lda     BikeBY,x
        clc
        adc     DirDY,y
        sta     BikeBY,x
        sta     zBY
        inx
        stx     zState                  ; cycle 0 leaves state 1, cycle 1 state 2
        jsr     PlotBlock

        ; Cycle 0 takes a joystick direction if it isn't a reversal and the
        ; block that way is free.
        ldx     zBike
        bne     @wander
        lda     zJoy
        and     #$0F
        beq     @auto
        ldy     #3
@find:  lsr     a                       ; bits 0-3: up, down, left, right
        bcs     @found
        dey
        bpl     @find
@found: lda     JoyDir,y
        sta     zCand
        eor     BikeDir
        cmp     #2
        beq     @ahead                  ; straight back: ignored
        lda     zCand
        jsr     FreeAt
        bne     @ahead
        lda     zCand
        sta     BikeDir
        rts
@auto:  lda     zManual
        bne     @ahead                  ; once steered by hand it stops wandering

        ; Now and then, turn for no reason, so the view gets taken everywhere.
@wander:
        jsr     Random
        and     #$0F
        bne     @ahead
        jsr     SideDir
        jsr     FreeAt
        bne     @ahead
        ldx     zBike
        lda     zCand
        sta     BikeDir,x
        rts

        ; Carry on if the block ahead is free, else turn to whichever side is.
@ahead: ldx     zBike
        lda     BikeDir,x
        jsr     FreeAt
        bne     :+
        rts
:       jsr     SideDir
        jsr     FreeAt
        beq     @take
        lda     zCand
        eor     #$02                    ; the other side
        jsr     FreeAt
        beq     @take
        inc     zCrash                  ; boxed in
        rts
@take:  ldx     zBike
        lda     zCand
        sta     BikeDir,x
        rts

; A = a random side of cycle zBike's heading: left or right.
SideDir:
        jsr     Random
        and     #$02
        sec                             ; 2
        sbc     #1                      ; -1 or +1
        ldx     zBike
        clc
        adc     BikeDir,x
        and     #$03
        rts

; Z = 1 if the block next to cycle zBike in direction A is empty. Leaves
; the direction in zCand.
FreeAt:
        sta     zCand
        tay
        ldx     zBike
        lda     BikeBX,x
        clc
        adc     DirDX,y
        sta     zBX
        lda     BikeBY,x
        clc
        adc     DirDY,y
        sta     zBY
        jmp     BlockAt

Random:
        lda     zRnd
        asl     a
        bcc     :+
        eor     #$1D
:       sta     zRnd
        rts

; zWX, zWY = cycle X's world position in pixels: its block, plus how far it
; has moved toward the next one.
BikeWorld:
        lda     #0
        sta     zWX + 1
        sta     zWY + 1
        lda     BikeBX,x
        asl     a
        rol     zWX + 1
        asl     a
        rol     zWX + 1
        sta     zWX
        lda     BikeBY,x
        asl     a
        rol     zWY + 1
        asl     a
        rol     zWY + 1
        sta     zWY
        ldy     BikeDir,x
        lda     BikeProg,x
        cpy     #1
        beq     @right
        cpy     #3
        beq     @left
        cpy     #2
        beq     @down
        eor     #$FF                    ; up: wy -= prog
        sec                             ; 2
        adc     zWY
        sta     zWY
        bcs     :+
        dec     zWY + 1
:       rts
@down:  clc
        adc     zWY
        sta     zWY
        bcc     :+
        inc     zWY + 1
:       rts
@right: clc
        adc     zWX
        sta     zWX
        bcc     :+
        inc     zWX + 1
:       rts
@left:  eor     #$FF
        sec                             ; 2
        adc     zWX
        sta     zWX
        bcs     :+
        dec     zWX + 1
:       rts

; ---------------------------------------------------------------- the view

; Aim the view at cycle 0, a little ahead of it, and move toward that by at
; most CAM_STEP pixels on each axis.
UpdateCamera:
        ldx     #0
        jsr     BikeWorld
        ldy     BikeDir
        lda     zWX
        clc
        adc     AimXLo,y
        sta     zTgt
        lda     zWX + 1
        adc     AimXHi,y
        sta     zTgt + 1
        lda     zWY
        clc
        adc     AimYLo,y
        sta     zTgt + 2
        lda     zWY + 1
        adc     AimYHi,y
        sta     zTgt + 3
        ldx     #0
        jsr     ClampTarget
        jsr     Approach
        ldx     #2
        jsr     ClampTarget
        ; fall through

; zCam,x moves toward zTgt,x (X = 0 for x, 2 for y).
Approach:
        lda     zTgt,x
        sec                             ; 2
        sbc     zCam,x
        sta     zDiff
        lda     zTgt + 1,x
        sbc     zCam + 1,x
        sta     zDiff + 1
        bmi     @neg
        bne     @far
        lda     zDiff
        cmp     #CAM_STEP + 1
        bcc     @add
@far:   lda     #CAM_STEP
        sta     zDiff
        lda     #0
        sta     zDiff + 1
        beq     @add
@neg:   cmp     #$FF
        bne     @back
        lda     zDiff
        cmp     #$100 - CAM_STEP
        bcs     @add
@back:  lda     #$100 - CAM_STEP
        sta     zDiff
        lda     #$FF
        sta     zDiff + 1
@add:   lda     zCam,x
        clc
        adc     zDiff
        sta     zCam,x
        lda     zCam + 1,x
        adc     zDiff + 1
        sta     zCam + 1,x
        rts

; Keep zTgt,x inside 0..CamMax.
ClampTarget:
        lda     zTgt + 1,x
        bpl     :+
        lda     #0
        sta     zTgt,x
        sta     zTgt + 1,x
        rts
:       cmp     CamMax + 1,x
        bcc     @ok
        bne     @max
        lda     zTgt,x
        cmp     CamMax,x
        bcc     @ok
@max:   lda     CamMax,x
        sta     zTgt,x
        lda     CamMax + 1,x
        sta     zTgt + 1,x
@ok:    rts

; From zCam: the pending scroll registers and the map position (zNewCX,
; zNewCY) the screen's top left character has to show.
;
; The scroll value is 7 minus the view's low three bits, so that the first
; visible pixel is always the view's own position: 38-column mode hides
; the left 7 pixels and 24-row timing starts the rows on line 48 + ys while
; the border runs to line 55.
ViewRegisters:
        lda     zCam
        and     #$07
        eor     #$07
        ora     #$10                    ; multicolour, 38 columns
        sta     zPendD016
        lda     zCam + 2
        and     #$07
        eor     #$07
        ora     #$10                    ; screen on, 24 rows
        sta     zPendD011
        lda     zCam + 1
        sta     zTmp
        lda     zCam
        lsr     zTmp
        ror     a
        lsr     zTmp
        ror     a
        lsr     zTmp
        ror     a
        sta     zNewCX
        lda     zCam + 3
        sta     zTmp
        lda     zCam + 2
        lsr     zTmp
        ror     a
        lsr     zTmp
        ror     a
        lsr     zTmp
        ror     a
        sta     zNewCY
        rts

; Work out the registers; if the view has crossed a character boundary,
; redraw.
ScrollUpdate:
        jsr     ViewRegisters
        lda     zNewCX
        cmp     zShownCX
        bne     Redraw
        lda     zNewCY
        cmp     zShownCY
        bne     Redraw
        rts

; Copy 20 rows of 40 characters from the map at (zNewCX, zNewCY) into the
; back screen, then make it the front. The copy runs across the rows inside
; the loop over columns, with each row's map address patched into the code:
; 9 cycles a character, about 7,400 a screen.
Redraw:
        .if SHOW_RASTERTIME
        lda     #COL_RED
        sta     VIC_BORDER
        .endif
        ldy     zNewCY
        lda     MapRowLo,y
        clc
        adc     zNewCX
        sta     zPtr
        lda     MapRowHi,y
        adc     #0
        sta     zPtr + 1
        lda     zFrontHi
        beq     :+
        jmp     RedrawToA
:

        ldy     #0                      ; A is in front: draw B
@patchB:
        lda     zPtr
        sta     CopyB + 1,y
        lda     zPtr + 1
        sta     CopyB + 2,y
        jsr     NextMapRow
        cpy     #ARENA_ROWS * 6
        bne     @patchB
        ldx     #39
CopyB:  .repeat ARENA_ROWS, row
        lda     MAP,x
        sta     VIEW_B + row * 40,x
        .endrepeat
        dex
        bmi     :+
        jmp     CopyB
:       lda     #4
        ldx     #D018_B
        jmp     RedrawFlip

RedrawToA:
        ldy     #0
@patchA:
        lda     zPtr
        sta     CopyA + 1,y
        lda     zPtr + 1
        sta     CopyA + 2,y
        jsr     NextMapRow
        cpy     #ARENA_ROWS * 6
        bne     @patchA
        ldx     #39
CopyA:  .repeat ARENA_ROWS, row
        lda     MAP,x
        sta     VIEW_A + row * 40,x
        .endrepeat
        dex
        bmi     :+
        jmp     CopyA
:       lda     #0
        ldx     #D018_A

RedrawFlip:
        sta     zFrontHi
        stx     zPendD018
        lda     zNewCX
        sta     zShownCX
        lda     zNewCY
        sta     zShownCY
        inc     zRedraws
        bne     :+
        inc     zRedraws + 1
:       .if SHOW_RASTERTIME
        lda     #COL_FRAME
        sta     VIC_BORDER
        .endif
        rts

; zPtr += one map row; Y += 6, the size of one row's copy code.
NextMapRow:
        lda     zPtr
        clc
        adc     #MAP_W
        sta     zPtr
        bcc     :+
        inc     zPtr + 1
:       tya
        clc
        adc     #6
        tay
        rts

; Put each cycle's marker sprite over its block, or switch it off when the
; block is outside the view.
PlaceSprites:
        lda     #0
        sta     zPendSprMsb
        sta     zPendSprOn
        ldx     #1
@bike:  stx     zBike
        jsr     BikeWorld
        ldx     zBike
        lda     zWX
        sec                             ; 2
        sbc     zCam
        sta     zDiff
        lda     zWX + 1
        sbc     zCam + 1
        sta     zDiff + 1
        bmi     @next
        cmp     #>(VIEW_W - 4)          ; dx must be under VIEW_W - 4
        bcc     @xok
        bne     @next
        lda     zDiff
        cmp     #<(VIEW_W - 4)
        bcs     @next
@xok:   lda     zWY
        sec                             ; 2
        sbc     zCam + 2
        tay
        lda     zWY + 1
        sbc     zCam + 3
        bne     @next
        cpy     #VIEW_H - 5
        bcs     @next
        tya
        clc
        adc     #SPR_Y0
        sta     zPendSprY,x
        lda     zDiff
        clc
        adc     #SPR_X0
        sta     zPendSprX,x
        lda     zDiff + 1
        adc     #0
        beq     :+
        lda     BitOf,x
        ora     zPendSprMsb
        sta     zPendSprMsb
:       lda     BitOf,x
        ora     zPendSprOn
        sta     zPendSprOn
@next:  dex
        bpl     @bike
        .ifdef FORCE_YS0                ; hold the vertical scroll at 0, where a late cut makes
        lda     #$10                    ; line 208 a bad line
        sta     zPendD011
        .endif
        .ifdef SPRITES_ON_CUT           ; worst case for the split: both sprites across line 207
        lda     #200                    ; and the vertical scroll at 0
        sta     zPendSprY
        sta     zPendSprY + 1
        lda     #100
        sta     zPendSprX
        lda     #150
        sta     zPendSprX + 1
        lda     #$03
        sta     zPendSprOn
        lda     #0
        sta     zPendSprMsb
        lda     #$10
        sta     zPendD011
        .endif
        rts

; ---------------------------------------------------------------- the pane

ShowNumbers:
        lda     zCam + 1
        ldx     #6
        jsr     Hex
        lda     zCam
        ldx     #8
        jsr     Hex
        lda     zCam + 3
        ldx     #14
        jsr     Hex
        lda     zCam + 2
        ldx     #16
        jsr     Hex
        lda     zLate
        ldx     #25
        jsr     Hex
        lda     zRedraws + 1
        ldx     #35
        jsr     Hex
        lda     zRedraws
        ldx     #37
        jsr     Hex
        ldx     zIsPAL
        lda     StdChar0,x
        sta     PANE_SCREEN + 22 * 40
        lda     StdChar1,x
        sta     PANE_SCREEN + 22 * 40 + 1
        lda     StdChar2,x
        sta     PANE_SCREEN + 22 * 40 + 2
        lda     StdChar3,x
        sta     PANE_SCREEN + 22 * 40 + 3
        rts

; A as two hex digits at column X of the numbers row.
Hex:
        pha
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        tay
        lda     HexDigits,y
        sta     PANE_SCREEN + 21 * 40,x
        pla
        and     #$0F
        tay
        lda     HexDigits,y
        sta     PANE_SCREEN + 21 * 40 + 1,x
        rts

; ---------------------------------------------------------------- tables

        .segment "RODATA"

NibbleHi:       .byte   $00, $50, $A0, $F0      ; a block's state as two pixels, left half
NibbleLo:       .byte   $00, $05, $0A, $0F      ; right half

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
                .byte   <(VIEW_A + row * 40)
                .endrepeat
ScrRowHi:       .repeat ARENA_ROWS, row         ; screen A; add zFrontHi for B
                .byte   >(VIEW_A + row * 40)
                .endrepeat

; Directions: 0 up, 1 right, 2 down, 3 left
DirDX:          .byte   0, 1, 0, $FF
DirDY:          .byte   $FF, 0, 1, 0
JoyDir:         .byte   1, 3, 2, 0              ; from joystick bit 3-0: right, left, down, up

; Where the view aims, relative to the cycle: the view's centre, pushed
; LEAD pixels the way the cycle is heading.
AIM_X           = -(VIEW_W / 2)
AIM_Y           = -(VIEW_H / 2)
AimXLo:         .byte   <AIM_X, <(AIM_X + LEAD), <AIM_X, <(AIM_X - LEAD)
AimXHi:         .byte   >AIM_X, >(AIM_X + LEAD), >AIM_X, >(AIM_X - LEAD)
AimYLo:         .byte   <(AIM_Y - LEAD), <AIM_Y, <(AIM_Y + LEAD), <AIM_Y
AimYHi:         .byte   >(AIM_Y - LEAD), >AIM_Y, >(AIM_Y + LEAD), >AIM_Y
CamMax:         .word   CAM_MAX_X, CAM_MAX_Y

StartBX:        .byte   20, 236
StartBY:        .byte   20, 108
StartDir:       .byte   1, 3
BitOf:          .byte   $01, $02

HexDigits:      .byte   "0123456789", 1, 2, 3, 4, 5, 6
StdChar0:       .byte   "NP"
StdChar1:       .byte   "TA"
StdChar2:       .byte   "SL"
StdChar3:       .byte   "C "

;                        0123456789012345678901234567890123456789
PaneText0:      .byte   "LIGHT CYCLE C64 REMIX    SCROLL TEST    "
PaneText1:      .byte   "CAM X ....  Y ....  LATE ..  DRAWN .... "
PaneText2:      .byte   "      JOYSTICK 2 STEERS, FIRE BOOSTS    "
PaneText3:      .byte   "----------------------------------------"

        .segment "BSS"

BikeBX:         .res 2                  ; block position
BikeBY:         .res 2
BikeDir:        .res 2
BikeProg:       .res 2                  ; pixels moved toward the next block, 0-3
BikeSpeed:      .res 2                  ; pixels a frame
