; Light Cycle C64 Remix — the scrolling arena
;
; Shows a window onto the block map (plot.s), scrolled in any direction,
; with the four-row status pane fixed underneath. Proved first as a
; standalone test, tests/scroll/scrolltest.s.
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
;            counter has passed 20 rows, so the pane is rows 20-23 of
;            TEXT_SCREEN and of colour RAM.
;
; The switch into the gap is the only timed write. It has to land in the
; horizontal border at the end of line 207, and line 207 is a bad line when
; ys = 7, which takes 40-odd cycles from the CPU, so the wait before the
; write has two lengths. A sprite on that line takes cycles too, which is
; why the vertical scroll is set by an earlier write of its own (IrqSplit).
;
; The main program writes a set of pending values and sets zReady; the
; frame interrupt takes them all at once, so a frame never shows a scroll
; position from one tick and a screen or sprites from another.

        .include "hw.inc"
        .include "zp.inc"

        .import SetPlainIrq, ArenaWall, MapRowLo, MapRowHi, Random
        .import MusicPlay, MusicOn
        .export InitScroll, ClearMap, ArenaOn, ArenaOff, ArenaHide, ViewUpdate, ViewSnap, ViewShake, BikeShapes
        .export BikeSrcLo, BikeSrcHi
        .export ObjectAt, ObjShown, ObjWXLo, ObjWXHi, ObjWYLo, ObjWYHi, ObjDotX, ObjDotY
        .exportzp zBlast, zBlastWho, zFlash, zShard
        .exportzp zShownCX, zShownCY, zFrontHi, zArenaOn

VIEW_W          = 304                   ; visible arena pixels
VIEW_H          = 153
CAM_MAX_X       = MAP_W * 8 - VIEW_W    ; 720
CAM_MAX_Y       = MAP_H * 8 - VIEW_H    ; 359
CAM_STEP        = 6                     ; most the view moves in a frame
LEAD            = 48                    ; pixels the view leads the cycle by

D018_A          = ((SCREEN_A - $4000) / $400) << 4 | ((ARENA_CHARS - $4000) / $400)
D018_B          = ((SCREEN_B - $4000) / $400) << 4 | ((ARENA_CHARS - $4000) / $400)
D018_PANE       = ((TEXT_SCREEN - $4000) / $400) << 4 | ((CHARSET - $4000) / $400)

LINE_FRAME      = 252                   ; frame IRQ: below the bottom border's start
LINE_SPLIT      = 204                   ; split IRQ fires here and waits for 207
LINE_CUT        = 207                   ; last arena line
LINE_PANE       = 216                   ; the pane's first line

; Sprite position of a world pixel at the view's top left corner.
SPR_X0          = 31
SPR_Y0          = 54
BIKE_SHAPE      = 0                     ; shape numbers within SPRITE_SHAPES: player 1's bike,
DOT_SHAPE       = 1                     ; the map dot,
BIKE_SHAPE2     = 2                     ; player 2's bike
SHARD_SHAPE     = 3                     ; a piece of a crashed bike, 8 by 7, shown at double size
SHARD_H         = 7
PICKUP_SHAPE    = 4                     ; a boost pick-up, 16 by 16; the bouncer's two are BLADE_SHAPE
OBJECT_H        = 16
OBJECTS         = 2                     ; the pick-up and the bouncer
        .assert BLADE_SHAPE = PICKUP_SHAPE + 1, error, "InitScroll makes them in one go"

; The bikes (bikes.inc, drawn in scripts/make_bikes.py) are multicolour
; sprites. Seen from the side a bike is 24x8 screen pixels, from above
; 8x20. The cycle's block is the bike's nose, and the rest of it lies back
; along its own trail, centred on it. A bike is only shown while its nose
; is in view.
;
; The arena has no border under it, so a sprite low in the view would hang
; over the gap and the pane. Each bike has its own shape in RAM, copied
; from the image for its heading with the lines past line 207 left out.
; It's copied again only when the heading or the number of lines changes.
BIKE_SIDE_H     = 8
BIKE_TOP_H      = 20
SPRITE_LINES    = 21

; The crash blast (explosion.s) takes over the crashed bike's sprite: four
; images after the bike's four, shown at double size, 48x42, centred on the
; cycle's block. While zBlast is 1-4 bike zBlastWho shows that frame; 5 and
; over hides it; 0 is a bike as usual.
BLAST_IMAGE     = 4                     ; first blast image
BLAST_X         = SPR_X0 + 2 - 24
BLAST_Y         = SPR_Y0 + 2 - 21

; The map in the pane is the whole arena at one pixel to four blocks, so a
; cycle's dot is at its block position over four. Sprites 2 and 3 are the
; dots: a character cell can't hold two colours, and sprites can.
RADAR_X0        = 24 + RADAR_COL * 8    ; sprite x of the map's left edge
RADAR_Y0        = LINE_PANE - 1         ; sprite y of its top line

        .segment "ZEROPAGE"

zReady:         .res 1                  ; main has a new set of pending values
zPendD011:      .res 1                  ; pending, written by main
zPendD016:      .res 1
zPendD018:      .res 1
zPendSprX:      .res 4                  ; sprites 0-1 the cycles, 2-3 their dots on the map
zPendSprY:      .res 4
zPendSprMsb:    .res 1
zPendSprOn:     .res 1
zLiveD011:      .res 1                  ; live, owned by the interrupt
zLiveD016:      .res 1
zLiveD018:      .res 1
zSplitBad:      .res 1                  ; non-zero when line 207 is a bad line (ys = 7)
zDark:          .res 1                  ; $40 blacks the arena out and leaves the pane showing
zArenaOn:       .res 1                  ; the arena's interrupts are running

zCam:           .res 4                  ; view: x lo, x hi, y lo, y hi (pixels)
zTgt:           .res 4                  ; where it's heading
zDiff:          .res 2
zShownCX:       .res 1                  ; map column and row at the front screen's top left
zShownCY:       .res 1
zFrontHi:       .res 1                  ; 0 = screen A is in front, 4 = screen B
zNewCX:         .res 1
zNewCY:         .res 1
zWX:            .res 2                  ; a cycle's world pixel position
zWY:            .res 2
zWho:           .res 1
zShift:         .res 1
zBikeImg:       .res 2                  ; image each bike should have, or $FF: it isn't on
zBikeKey:       .res 2                  ; heading and lines of the shape each bike has now
zBikeSrc:       .res 2
zBikeDst:       .res 2
zBikeLines:     .res 1
zBlast:         .res 1                  ; 0, or the blast frame bike zBlastWho is showing
zBlastWho:      .res 1
zFlash:         .res 1                  ; the arena's background and border colour: black, but for a flash
zFlashLive:     .res 1                  ; the colour the interrupt last set
zPendSprExp:    .res 1                  ; sprites at double size
zPendShX:       .res 4                  ; sprites 4-7, the shards of a crash
zPendShY:       .res 4
zShard:         .res 1                  ; 0, or how far the shards have flown from the crash, in pixels

        .segment "CODE"

; Once, at start-up: the block characters and the marker sprite.
InitScroll:
        lda     #0
        sta     zReady
        sta     zFrontHi
        sta     zDark
        sta     zArenaOn
        sta     zBlast
        sta     zFlash
        sta     zFlashLive
        sta     zPendSprExp
        ldx     #3
@cam:   sta     zCam,x
        dex
        bpl     @cam

        ; Character c holds four blocks. A block is two multicolour pixels
        ; wide, so its state doubled up fills a nibble.
        lda     #<ARENA_CHARS
        sta     zPtr
        lda     #>ARENA_CHARS
        sta     zPtr + 1
        ldx     #0                      ; character code
@char:  txa
        and     #$03
        tay
        lda     NibbleHi,y
        sta     zShift
        txa
        lsr     a
        lsr     a
        and     #$03
        tay
        lda     NibbleLo,y
        ora     zShift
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
        sta     zShift
        txa
        rol     a
        rol     a
        rol     a
        and     #$03
        tay
        lda     NibbleLo,y
        ora     zShift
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

        ; Second pass: wall blocks become studs. Each one takes its quarter of
        ; StudTile, with a cyan edge where it meets an empty block in the same
        ; character: beside it, the inner pixel; above or below it, the line
        ; that touches. zTmp0/1 are the left and right blocks of the half
        ; being done, zTmp2/3 the blocks of the other half.
        lda     #>ARENA_CHARS
        sta     zPtr + 1                ; zPtr's low byte is back at the start
        lda     #0
        sta     zDiff + 1               ; character code
@stud:  lda     zDiff + 1
        and     #$03
        sta     zTmp0
        lda     zDiff + 1
        lsr     a
        lsr     a
        and     #$03
        sta     zTmp1
        lda     zDiff + 1
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        and     #$03
        sta     zTmp2
        lda     zDiff + 1
        rol     a
        rol     a
        rol     a
        and     #$03
        sta     zTmp3
        ldy     #0
@row:   cpy     #4
        bne     @left
        ldx     zTmp0                   ; the bottom half: swap the pairs
        lda     zTmp2
        sta     zTmp0
        stx     zTmp2
        ldx     zTmp1
        lda     zTmp3
        sta     zTmp1
        stx     zTmp3
@left:  lda     (zPtr),y
        sta     zShift
        lda     zTmp0
        cmp     #BLOCK_WALL
        bne     @right
        lda     StudTile,y
        and     #$F0
        sta     zDiff
        lda     zTmp1
        bne     @lv
        lda     zDiff
        and     #$C0
        ora     #$20
        sta     zDiff
@lv:    lda     zTmp2
        bne     @lset
        cpy     #3
        beq     @ledge
        cpy     #4
        bne     @lset
@ledge: lda     #$A0
        sta     zDiff
@lset:  lda     zShift
        and     #$0F
        ora     zDiff
        sta     zShift
@right: lda     zTmp1
        cmp     #BLOCK_WALL
        bne     @store
        lda     StudTile,y
        and     #$0F
        sta     zDiff
        lda     zTmp0
        bne     @rv
        lda     zDiff
        and     #$03
        ora     #$08
        sta     zDiff
@rv:    lda     zTmp3
        bne     @rset
        cpy     #3
        beq     @redge
        cpy     #4
        bne     @rset
@redge: lda     #$0A
        sta     zDiff
@rset:  lda     zShift
        and     #$F0
        ora     zDiff
        sta     zShift
@store: lda     zShift
        sta     (zPtr),y
        iny
        cpy     #8
        beq     :+
        jmp     @row
:       lda     zPtr
        clc
        adc     #8
        sta     zPtr
        bcc     :+
        inc     zPtr + 1
:       inc     zDiff + 1
        beq     :+
        jmp     @stud
:
        lda     #$C0                    ; the empty character: a grid dot in the wall colour
        sta     ARENA_CHARS

        ; The map dot: 2x2 pixels in the sprite's top left corner. The bikes'
        ; shapes are filled in as they're needed (BikeShape).
        ldx     #63
        lda     #0
@clear: sta     SPRITE_SHAPES + BIKE_SHAPE * 64,x
        sta     SPRITE_SHAPES + BIKE_SHAPE2 * 64,x
        sta     SPRITE_SHAPES + DOT_SHAPE * 64,x
        sta     SPRITE_SHAPES + SHARD_SHAPE * 64,x
        dex
        bpl     @clear
        lda     #$C0
        sta     SPRITE_SHAPES + DOT_SHAPE * 64
        sta     SPRITE_SHAPES + DOT_SHAPE * 64 + 3
        ldx     #SHARD_H - 1
        ldy     #(SHARD_H - 1) * 3
:       lda     ShardImage,x
        sta     SPRITE_SHAPES + SHARD_SHAPE * 64,y
        dey
        dey
        dey
        dex
        bpl     :-
        ldx     #0                      ; the pick-up and the bouncer's two: two bytes a line, and
        txa                             ; the third empty
:       sta     SPRITE_SHAPES + PICKUP_SHAPE * 64,x
        inx
        bne     :-
        ldy     #0
@object:
        lda     PickupImage,x
        sta     SPRITE_SHAPES + PICKUP_SHAPE * 64,y
        lda     PickupImage + 1,x
        sta     SPRITE_SHAPES + PICKUP_SHAPE * 64 + 1,y
        iny
        iny
        iny
        inx
        inx
        txa
        and     #OBJECT_H * 2 - 1
        bne     @object
        tya                             ; on to the next shape
        clc
        adc     #64 - OBJECT_H * 3
        tay
        cpx     #OBJECT_H * 2 * 3
        bne     @object
        rts

; Empty the whole map. Until the next ArenaOn, plots go to the map only.
ClearMap:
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
        lda     #$80                    ; no map column is within 40 of this
        sta     zShownCX
        rts

; Black the arena out for rebuilding between rounds. The pane stays up.
; Does nothing visible if the arena isn't showing.
ArenaHide:
        lda     #$40                    ; ECM, which with multicolour shows black
        sta     zDark
        lda     #0
        sta     zReady
        sta     $D015
        rts

; Show the arena, with the view on player 1. The pane's text and colours
; are the HUD's business (rows 20-23 of TEXT_SCREEN and colour RAM). If
; the arena is already up (ArenaHide) the pane is never disturbed.
ArenaOn:
        lda     zArenaOn
        bne     :+
        lda     #$0B                    ; coming from another screen: blank while everything changes
        sta     VIC_CTRL1
:       lda     ArenaWall
        ora     #$08                    ; bit 3: multicolour character
        ldx     #0
@colour:
        sta     COLOUR_RAM,x
        sta     COLOUR_RAM + $100,x
        sta     COLOUR_RAM + $200,x
        inx
        bne     @colour
        ldx     #ARENA_ROWS * 40 - $300 - 1
@rest:  sta     COLOUR_RAM + $300,x
        dex
        bpl     @rest

        lda     #COL_BLACK
        sta     VIC_BORDER
        sta     VIC_BG0
        lda     #COL_YELLOW
        sta     $D022
        lda     #COL_CYAN
        sta     $D023
        lda     #0
        sta     BITMAP + $1FFF          ; what the VIC shows between character rows
        sta     $D015
        sta     $D017                   ; no expansion
        sta     $D01D
        sta     $D01B                   ; in front of the arena
        lda     #$03                    ; the bikes are multicolour, the map dots hires
        sta     $D01C
        lda     #COL_WHITE              ; shared by both bikes
        sta     $D025
        lda     #COL_DARKGREY
        sta     $D026
        lda     #$FF                    ; no shape built yet
        sta     zBikeKey
        sta     zBikeKey + 1
        lda     #0
        sta     zBlast
        sta     zShard
        sta     zFlash
        sta     zFlashLive
        lda     #COL_YELLOW             ; each bike's own colour, and its dot's
        sta     $D027
        sta     $D029
        lda     #COL_CYAN
        sta     $D028
        sta     $D02A
        ldx     #7
@ptrs:  lda     SpriteShape,x
        sta     SCREEN_A + $3F8,x
        sta     SCREEN_B + $3F8,x
        sta     TEXT_SCREEN + $3F8,x
        dex
        bpl     @ptrs
        lda     #(SPRITE_SHAPES - $4000) / 64 + PICKUP_SHAPE
        sta     SCREEN_A + $3FC         ; until there's a crash sprite 4 is the pick-up and, down in
        sta     SCREEN_B + $3FC         ; the pane, sprite 5 is its dot. 6 and 7 are the bouncer
        lda     #(SPRITE_SHAPES - $4000) / 64 + DOT_SHAPE       ; (its picture is set as it spins)
        sta     TEXT_SCREEN + $3FD
        sta     TEXT_SCREEN + $3FF

        ldy     #0
        jsr     ViewSnap
        lda     #0                      ; after the new view is pending, never before
        sta     zDark
        lda     zArenaOn
        bne     @done
        inc     zArenaOn
        sei
        lda     #<IrqFrame
        sta     VEC_IRQ
        lda     #>IrqFrame
        sta     VEC_IRQ + 1
        lda     #LINE_FRAME
        sta     VIC_RASTER
        lda     #$01
        sta     VIC_IRQ_FLAG
        cli
@done:  rts

; Back to the plain frame interrupt, with the screen blank and the sprites
; off, ready for a text or bitmap screen.
ArenaOff:
        sei
        jsr     SetPlainIrq
        lda     #0
        sta     zReady
        sta     zDark
        sta     zArenaOn
        sta     $D015
        lda     #$0B
        sta     VIC_CTRL1
        cli
        rts

; ---------------------------------------------------------------- interrupts

; Line 252: take the main program's pending values if a full set is ready,
; set the arena's registers for the coming frame, count the frame.
IrqFrame:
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
        lda     zPendSprX + 2
        sta     $D004
        lda     zPendSprY + 2
        sta     $D005
        lda     zPendSprX + 3
        sta     $D006
        lda     zPendSprY + 3
        sta     $D007
        .repeat 4, n                    ; the shards. Unrolled: the interrupt only saves A
        lda     zPendShX + n
        sta     $D008 + n * 2
        lda     zPendShY + n
        sta     $D009 + n * 2
        .endrepeat
        lda     zPendSprMsb
        sta     $D010
        lda     zPendSprOn
        sta     $D015
        lda     zPendSprExp
        sta     $D017
        sta     $D01D
        lda     #0
        sta     zReady
@keep:  lda     zFlash                  ; the colours are only written during a flash and once
        ora     zFlashLive              ; after it: every write to a colour register leaves a
        beq     :+                      ; grey dot on the later VIC chips, and this line shows
        lda     zFlash
        sta     zFlashLive
        sta     VIC_BG0
        sta     VIC_BORDER
:       lda     zLiveD011
        ora     zDark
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
        lda     MusicOn                 ; the music, last: nothing after it is timed, and the next
        beq     :+                      ; interrupt is most of a frame away. X and Y are only
        txa                             ; saved here, where the player needs them
        pha
        tya
        pha
        jsr     MusicPlay
        pla
        tay
        pla
        tax
:       pla
        rti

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
        ora     zDark                   ; 3
        sta     VIC_CTRL1               ; 4
        lda     #6                      ; 2
@delay: sbc     #1                      ; 6 x 5 - 1 = 29: the second write is at cycle 57-63
        bne     @delay
@cut:   stx     VIC_CTRL1
        sty     VIC_CTRL2               ; widen to 40 columns before line 208's left edge
        lda     #LINE_CUT + 4
@w211:  cmp     VIC_RASTER
        bne     @w211
        lda     #$58                    ; still black, ys = 0: next match is line 216
        sta     VIC_CTRL1
        lda     zFlashLive              ; a flash stops here: the pane keeps its black
        beq     :+
        lda     #COL_BLACK
        sta     VIC_BG0
        sta     VIC_BORDER
:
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

; ---------------------------------------------------------------- the view

; Once a tick: move the view toward player 1, redraw if it has crossed a
; character boundary, place the sprites, and hand the lot to the interrupt.
; The bikes' shapes aren't part of the lot: they're copied straight into
; the sprites, so BikeShapes has to be called once the interrupt has been.
ViewUpdate:
        ldy     #0
        jsr     AimAt
        ldx     #0
        jsr     Approach
        ldx     #2
        jsr     Approach
        jsr     ViewRegisters
        lda     zNewCX
        cmp     zShownCX
        bne     @draw
        lda     zNewCY
        cmp     zShownCY
        beq     Commit
@draw:  jsr     Redraw
Commit: jsr     PlaceSprites
        lda     #1
        sta     zReady
        rts

; Show the view knocked off its place by up to A pixels each way (A = 0,
; 1, 3 or 7), for the crash. The view itself doesn't move: the next
; ViewShake or ViewUpdate starts from where it really is.
ViewShake:
        sta     zShift
        ldx     #3
@keep:  lda     zCam,x
        pha
        dex
        bpl     @keep
        jsr     Random
        lda     zRnd2
        and     zShift
        clc
        adc     zCam
        sta     zTgt
        lda     zCam + 1
        adc     #0
        sta     zTgt + 1
        lda     zRnd3
        and     zShift
        clc
        adc     zCam + 2
        sta     zTgt + 2
        lda     zCam + 3
        adc     #0
        sta     zTgt + 3
        ldx     #0
        jsr     ClampTarget
        ldx     #2
        jsr     ClampTarget
        ldx     #3
@take:  lda     zTgt,x
        sta     zCam,x
        dex
        bpl     @take
        jsr     ViewRegisters
        lda     zNewCX
        cmp     zShownCX
        bne     @draw
        lda     zNewCY
        cmp     zShownCY
        beq     @place
@draw:  jsr     Redraw
@place: jsr     PlaceSprites
        jsr     BikeShapes
        lda     #1
        sta     zReady
        ldx     #0
@back:  pla
        sta     zCam,x
        inx
        cpx     #4
        bne     @back
        rts

; Put the view on player Y at once, with no pan.
ViewSnap:
        jsr     AimAt
        ldx     #3
@take:  lda     zTgt,x
        sta     zCam,x
        dex
        bpl     @take
        jsr     ViewRegisters
        jsr     Redraw
        jsr     Commit
        jmp     BikeShapes

; zTgt = where the view should be for player Y: centred on the cycle and
; pushed LEAD pixels the way it's heading, kept inside the map. With two
; players it's always the one-screen arena.
AimAt:
        lda     zAI
        bne     @follow
        ldx     #3
@duel:  lda     DuelView,x
        sta     zTgt,x
        dex
        bpl     @duel
        rts
@follow:
        jsr     CycleWorld
        ldx     zP1Dir,y
        ldy     DirIndex,x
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
        ldx     #2
        ; fall through

; Keep zTgt,x inside 0..CamMax (X = 0 for x, 2 for y).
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

; zCam,x moves toward zTgt,x by at most CAM_STEP (X = 0 for x, 2 for y).
Approach:
        lda     zTgt,x
        sec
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

; zWX, zWY = player Y's position in world pixels: its block, plus how far
; it has moved toward the next one. Keeps Y.
CycleWorld:
        tya
        asl     a
        tax
        lda     #0
        sta     zWX + 1
        sta     zWY + 1
        lda     zP1X,x
        asl     a
        rol     zWX + 1
        asl     a
        rol     zWX + 1
        sta     zWX
        lda     zP1Y,x
        asl     a
        rol     zWY + 1
        asl     a
        rol     zWY + 1
        sta     zWY
        ldx     zP1Dir,y
        lda     zProgP1,y
        cpx     #IN_RIGHT
        beq     @right
        cpx     #IN_LEFT
        beq     @left
        cpx     #IN_DOWN
        beq     @down
        eor     #$FF                    ; up: wy -= prog
        sec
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
        sec
        adc     zWX
        sta     zWX
        bcs     :+
        dec     zWX + 1
:       rts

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
        sta     zShift
        lda     zCam
        lsr     zShift
        ror     a
        lsr     zShift
        ror     a
        lsr     zShift
        ror     a
        sta     zNewCX
        lda     zCam + 3
        sta     zShift
        lda     zCam + 2
        lsr     zShift
        ror     a
        lsr     zShift
        ror     a
        lsr     zShift
        ror     a
        sta     zNewCY
        rts

; Copy 20 rows of 40 characters from the map at (zNewCX, zNewCY) into the
; back screen, then make it the front. The copy runs across the rows inside
; the loop over columns, with each row's map address patched into the code:
; 9 cycles a character, about 7,400 a screen.
Redraw:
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
        sta     SCREEN_B + row * 40,x
        .endrepeat
        dex
        bmi     :+
        jmp     CopyB
:       lda     #>(SCREEN_B - SCREEN_A)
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
        sta     SCREEN_A + row * 40,x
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
        sta     zPendSprExp
        lda     #$FF
        sta     zBikeImg
        sta     zBikeImg + 1
        ldy     #1
@cycle: sty     zWho
        jsr     CycleWorld
        ldx     zWho
        lda     zWX
        sec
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
        sec
        sbc     zCam + 2
        sta     zShift
        lda     zWY + 1
        sbc     zCam + 3
        bne     @next
        lda     zShift
        cmp     #VIEW_H - 1
        bcs     @next
        ldy     zP1Dir,x
        lda     DirIndex,y
        tay                             ; heading: 0 up, 1 right, 2 down, 3 left
        lda     zBlast
        beq     @bike
        cpx     zBlastWho
        bne     @bike
        cmp     #5
        bcs     @next                   ; the blast is over: no sprite
        adc     #BLAST_IMAGE - 1
        tay                             ; image 4-7
        lda     BitOf,x
        ora     zPendSprExp
        sta     zPendSprExp
@bike:  lda     zShift
        clc
        adc     BikeY,y
        sta     zPendSprY,x
        sty     zBikeImg,x
        lda     zDiff
        clc
        adc     BikeX,y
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
@next:  ldy     zWho
        dey
        bpl     @cycle

        lda     zAI                     ; no map with two players
        beq     @nodots
        ldx     #1                      ; the dots on the pane's map
@dot:   txa
        asl     a
        tay
        lda     zP1X,y
        lsr     a
        lsr     a
        clc
        adc     #RADAR_X0
        sta     zPendSprX + 2,x
        lda     zP1Y,y
        lsr     a
        lsr     a
        clc
        adc     #RADAR_Y0
        sta     zPendSprY + 2,x
        dex
        bpl     @dot
        lda     zTick                   ; they flash, off for four frames in sixteen, so they
        and     #$0C                    ; stand out from the trails drawn on the map
        beq     :+
        lda     zPendSprOn
        ora     #$0C
        sta     zPendSprOn
:
@nodots:

        lda     zShard                  ; the shards of a crash: four pieces flying out from the
        bne     :+                      ; crashed bike, zShard pixels from it so far
        jmp     PlaceObjects
:       lda     #(SPRITE_SHAPES - $4000) / 64 + SHARD_SHAPE
        sta     SCREEN_A + $3FC         ; sprite 4 may have been the pick-up, and 6 the bouncer
        sta     SCREEN_B + $3FC
        sta     SCREEN_A + $3FE
        sta     SCREEN_B + $3FE
        ldy     zBlastWho
        jsr     CycleWorld
        lda     zWX                     ; the crash, relative to the view's corner
        sec
        sbc     zCam
        sta     zWX
        lda     zWX + 1
        sbc     zCam + 1
        sta     zWX + 1
        lda     zWY
        sec
        sbc     zCam + 2
        sta     zWY
        lda     zWY + 1
        sbc     zCam + 3
        sta     zWY + 1
        ldx     #3
@shard: lda     ShardLeft,x
        bne     @xsub
        lda     zWX
        clc
        adc     zShard
        sta     zDiff
        lda     zWX + 1
        adc     #0
        jmp     @xset
@xsub:  lda     zWX
        sec
        sbc     zShard
        sta     zDiff
        lda     zWX + 1
        sbc     #0
@xset:  sta     zDiff + 1
        beq     @xin                    ; shown only while the whole piece is inside the view
        cmp     #1
        bne     @skip
        lda     zDiff
        cmp     #<(VIEW_W - 16)
        bcs     @skip
@xin:   lda     zShard
        ldy     ShardFlat,x             ; two of them fly at a shallower angle
        beq     :+
        lsr     a
:       sta     zShift
        lda     ShardUp,x
        bne     @ysub
        lda     zWY
        clc
        adc     zShift
        tay
        lda     zWY + 1
        adc     #0
        jmp     @yset
@ysub:  lda     zWY
        sec
        sbc     zShift
        tay
        lda     zWY + 1
        sbc     #0
@yset:  bne     @skip
        cpy     #VIEW_H - SHARD_H * 2 + 1       ; its last line must be above the gap
        bcs     @skip
        tya
        clc
        adc     #SPR_Y0
        sta     zPendShY,x
        lda     zDiff
        clc
        adc     #SPR_X0
        sta     zPendShX,x
        lda     zDiff + 1
        adc     #0
        beq     :+
        lda     ShardBit,x
        ora     zPendSprMsb
        sta     zPendSprMsb
:       lda     ShardBit,x
        ora     zPendSprOn
        sta     zPendSprOn
        lda     ShardBit,x
        ora     zPendSprExp
        sta     zPendSprExp
@skip:  dex
        bmi     :+
        jmp     @shard
:       rts

; The boost pick-up on sprite 4 and the bouncer on 6, with their dots on the
; pane's map on 5 and 7. Each is shown while its last line is above the gap;
; the border covers it at the other three sides. ObjWX and ObjWY have its
; size added already.
PlaceObjects:
        ldx     #OBJECTS - 1
@object:
        lda     ObjShown,x
        beq     @next
        txa
        asl     a
        sta     zWho                    ; its place in the shards' registers
        tay
        lda     zAI                     ; no map with two players
        beq     @arena
        lda     ObjDotX,x
        clc
        adc     #RADAR_X0
        sta     zPendShX + 1,y
        lda     ObjDotY,x
        clc
        adc     #RADAR_Y0
        sta     zPendShY + 1,y
        lda     ShardBit + 1,y
        ora     zPendSprOn
        sta     zPendSprOn
@arena: lda     ObjWYLo,x
        sec
        sbc     zCam + 2
        tay
        lda     ObjWYHi,x
        sbc     zCam + 3
        bne     @next
        cpy     #VIEW_H + 1
        bcs     @next
        tya
        adc     #SPR_Y0 - OBJECT_H      ; C is clear
        ldy     zWho
        sta     zPendShY,y
        lda     ObjWXLo,x
        sec
        sbc     zCam
        sta     zDiff
        lda     ObjWXHi,x
        sbc     zCam + 1
        sta     zDiff + 1
        beq     @on
        cmp     #>(VIEW_W + 16)
        bne     @next
        lda     zDiff
        cmp     #<(VIEW_W + 16)
        bcs     @next
@on:    lda     zDiff
        clc
        adc     #SPR_X0 - 16
        sta     zPendShX,y
        lda     zDiff + 1
        adc     #0
        beq     :+
        lda     ShardBit,y
        ora     zPendSprMsb
        sta     zPendSprMsb
:       lda     ShardBit,y
        ora     zPendSprOn
        sta     zPendSprOn
@next:  dex
        bpl     @object
        rts

; Object X (0 the pick-up, 1 the bouncer) has its top left at block (A, Y):
; work out where its sprites go. They're wanted every tick, and for the
; pick-up this is done once.
ObjectAt:
        pha
        clc
        adc     #2                      ; the map's dot is on its middle
        ror     a                       ; (a block near 255 carries)
        lsr     a
        sta     ObjDotX,x
        lda     #0
        sta     ObjWXHi,x
        sta     ObjWYHi,x
        pla
        asl     a
        rol     ObjWXHi,x
        asl     a
        rol     ObjWXHi,x
        clc
        adc     #OBJECT_H               ; plus its size, so PlaceObjects' sums don't go below 0
        sta     ObjWXLo,x
        bcc     :+
        inc     ObjWXHi,x
:       tya
        clc
        adc     #2
        lsr     a
        lsr     a
        sta     ObjDotY,x
        tya
        asl     a
        rol     ObjWYHi,x
        asl     a
        rol     ObjWYHi,x
        clc
        adc     #OBJECT_H
        sta     ObjWYLo,x
        bcc     :+
        inc     ObjWYHi,x
:       rts

; Give each bike that's on the shape PlaceSprites chose for it.
BikeShapes:
        ldx     #1
@bike:  ldy     zBikeImg,x
        bmi     :+
        jsr     BikeShape
:       dex
        bpl     @bike
        rts

; Give bike X the shape for heading Y at sprite line zPendSprY,x, with
; only the lines that are above the gap. Keeps X and Y.
BikeShape:
        lda     #LINE_CUT               ; a sprite's first line is drawn on raster line y + 1
        sec
        sbc     zPendSprY,x             ; lines of the sprite that are in the arena, 1 or more
        cpy     #BLAST_IMAGE
        bcc     :+
        lsr     a                       ; a blast's lines are two raster lines each
:       cmp     BikeLines,y
        bcc     :+
        lda     BikeLines,y
:       sta     zBikeLines
        asl     a
        asl     a
        asl     a
        sty     zShift
        ora     zShift                  ; lines x 8 + image
        cmp     zBikeKey,x
        bne     :+
        rts
:       sta     zBikeKey,x
        lda     BikeSrcLo,y
        sta     zBikeSrc
        lda     BikeSrcHi,y
        sta     zBikeSrc + 1
        lda     BikeDstLo,x
        sta     zBikeDst
        lda     #>SPRITE_SHAPES
        sta     zBikeDst + 1
        lda     zBikeLines
        asl     a
        adc     zBikeLines              ; three bytes a line
        sta     zBikeLines
        ldy     #0
@copy:  lda     (zBikeSrc),y
        sta     (zBikeDst),y
        iny
        cpy     zBikeLines
        bne     @copy
        lda     #0
        beq     @test
@blank: sta     (zBikeDst),y
        iny
@test:  cpy     #SPRITE_LINES * 3
        bcc     @blank
        ldy     zShift
        rts

        .segment "HIGH"                 ; at $A000: only ever read by the CPU, once the game is running

BikeImages:
        .include "bikes.inc"

PickupImage:    .byte   %00000011, %11000000    ; a bolt in a ring
                .byte   %00001100, %00110000
                .byte   %00110000, %11001100
                .byte   %01000001, %10000010
                .byte   %01000011, %10000010
                .byte   %10000111, %00000001
                .byte   %10001110, %00000001
                .byte   %10011111, %11110001
                .byte   %10001111, %11111001
                .byte   %10000000, %01110001
                .byte   %10000000, %11100001
                .byte   %01000001, %11000010
                .byte   %01000001, %10000010
                .byte   %00110011, %00001100
                .byte   %00001100, %00110000
                .byte   %00000011, %11000000
BladeImages:    .byte   %00000001, %10000000    ; the bouncer: a blade, and the same an eighth of a turn on
                .byte   %00000011, %11000000
                .byte   %00000011, %11000000
                .byte   %00000111, %11100000
                .byte   %00001111, %11110000
                .byte   %00011111, %11111000
                .byte   %01111110, %01111110
                .byte   %11111100, %00111111
                .byte   %11111100, %00111111
                .byte   %01111110, %01111110
                .byte   %00011111, %11111000
                .byte   %00001111, %11110000
                .byte   %00000111, %11100000
                .byte   %00000011, %11000000
                .byte   %00000011, %11000000
                .byte   %00000001, %10000000
                .byte   %00000000, %00000000
                .byte   %01000000, %00000010
                .byte   %00111000, %00011100
                .byte   %00111111, %11111100
                .byte   %00111111, %11111100
                .byte   %00011111, %11111000
                .byte   %00011110, %01111000
                .byte   %00011100, %00111000
                .byte   %00011100, %00111000
                .byte   %00011110, %01111000
                .byte   %00011111, %11111000
                .byte   %00111111, %11111100
                .byte   %00111111, %11111100
                .byte   %00111000, %00011100
                .byte   %01000000, %00000010
                .byte   %00000000, %00000000

        .segment "RODATA"

; By image: the bike heading 0 up, 1 right, 2 down, 3 left, then the four
; blast frames. The sprite's corner relative to the cycle's block, and the
; lines in each image.
BikeX:          .byte   SPR_X0 - 2, SPR_X0 + 4 - 24, SPR_X0 - 2, SPR_X0, BLAST_X, BLAST_X, BLAST_X, BLAST_X
BikeY:          .byte   SPR_Y0, SPR_Y0 - 2, SPR_Y0 + 4 - BIKE_TOP_H, SPR_Y0 - 2, BLAST_Y, BLAST_Y, BLAST_Y, BLAST_Y
BikeLines:      .byte   BIKE_TOP_H, BIKE_SIDE_H, BIKE_TOP_H, BIKE_SIDE_H
                .byte   SPRITE_LINES, SPRITE_LINES, SPRITE_LINES, SPRITE_LINES
BikeSrcLo:      .repeat 8, n
                .byte   <(BikeImages + n * 63)
                .endrepeat
BikeSrcHi:      .repeat 8, n
                .byte   >(BikeImages + n * 63)
                .endrepeat
BikeDstLo:      .byte   <(SPRITE_SHAPES + BIKE_SHAPE * 64), <(SPRITE_SHAPES + BIKE_SHAPE2 * 64)

NibbleHi:       .byte   $00, $50, $A0, $F0      ; a block's state as two pixels, left half
NibbleLo:       .byte   $00, $05, $0A, $0F      ; right half

; Where the view aims, relative to the cycle, by heading: 0 up, 1 right,
; 2 down, 3 left.
AIM_X           = -(VIEW_W / 2)
.ifdef BIKE_LOW                         ; debug: keep player 1 at the foot of the view, to see
AIM_Y           = -(VIEW_H - 3)         ; the bikes clipped at line 207
.else
AIM_Y           = -(VIEW_H / 2)
.endif
AimXLo:         .byte   <AIM_X, <(AIM_X + LEAD), <AIM_X, <(AIM_X - LEAD)
AimXHi:         .byte   >AIM_X, >(AIM_X + LEAD), >AIM_X, >(AIM_X - LEAD)
AimYLo:         .byte   <(AIM_Y - LEAD), <AIM_Y, <(AIM_Y + LEAD), <AIM_Y
AimYHi:         .byte   >(AIM_Y - LEAD), >AIM_Y, >(AIM_Y + LEAD), >AIM_Y
DirIndex:       .byte   0, 1, 3, 0, 2, 0, 0, 0, 0       ; from IN_RIGHT 1, IN_LEFT 2, IN_DOWN 4, IN_UP 8
CamMax:         .word   CAM_MAX_X, CAM_MAX_Y
; The view of the one-screen arena. The view is a line taller than 19 rows of
; characters. The spare line goes at the top, where it shows the last line of
; the wall outside, which is black, and it makes the vertical scroll 0.
DuelView:       .word   DUEL_LEFT * 4, DUEL_TOP * 4 - 1
BitOf:          .byte   $01, $02
SpriteShape:    .byte   (SPRITE_SHAPES - $4000) / 64 + BIKE_SHAPE, (SPRITE_SHAPES - $4000) / 64 + BIKE_SHAPE2
                .byte   (SPRITE_SHAPES - $4000) / 64 + DOT_SHAPE, (SPRITE_SHAPES - $4000) / 64 + DOT_SHAPE
                .repeat 4
                .byte   (SPRITE_SHAPES - $4000) / 64 + SHARD_SHAPE
                .endrepeat

; The shards: up and right, up and left, down and right, down and left.
; A wall character: a stud lit from the top left. Bit pairs: 10 the cyan
; highlight, 11 the wall colour, 00 shadow.
StudTile:       .byte   $AA, $BC, $BC, $BC, $BC, $BC, $BC, $00

ShardBit:       .byte   $10, $20, $40, $80
ShardLeft:      .byte   0, 1, 0, 1
ShardUp:        .byte   1, 1, 0, 0
ShardFlat:      .byte   0, 1, 1, 0
ShardImage:     .byte   %00011000, %00111100, %01111110, %11111111, %01111110, %00111100, %00011000

        

        .segment "BSS"

ObjShown:       .res OBJECTS            ; not 0 while its sprites are on
ObjWXLo:        .res OBJECTS            ; its place in pixels, plus OBJECT_H each way
ObjWXHi:        .res OBJECTS
ObjWYLo:        .res OBJECTS
ObjWYHi:        .res OBJECTS
ObjDotX:        .res OBJECTS            ; and on the pane's map
ObjDotY:        .res OBJECTS
