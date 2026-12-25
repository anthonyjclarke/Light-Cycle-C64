; Light Cycle C64 Remix — the menu and the hi-score table
;
; The menu is one text screen with a cursor. Up and down move it, left and
; right change a setting, and fire or RETURN picks: a game on the first two
; rows, the next value on the settings. The cursor keys and the joystick in
; port 2 both work it. 1, SPACE and 2 still start a game straight away, and
; M still steps the sound setting. Any other key goes back to the picture.
;
; The hi-score table is eight entries of an 8-character score and an
; 8-character name. A human winner whose score beats an entry types a name,
; and then the table is saved to disk. It's loaded again at the start
; (disk.s). It has the menu's logo, dots and frame round it.

        .include "hw.inc"
        .include "zp.inc"

        .import ClearText, TextOn, PrintText, WaitTick, GetKey
        .import SoundMode, ScoreP1, BikeSrcLo, BikeSrcHi
        .import LoadScores, SaveScores
        .export HiTable, LoadHiscores, HiscoreStep, HiscoreGone
        .export Menu, MenuInit, PaceSet, InitHiscores, ShowHiscores, HiscoreEntry

AI_NONE         = %00                   ; as main.s: two players
AI_P2           = %10                   ; one player against the computer
AI_BOTH         = %11                   ; nothing chosen: on to the demo
MENU_BACK       = %01                   ; any other key: back to the picture

MENU_SECONDS    = 15                    ; idle time before the menu gives way
ITEMS           = 4
ITEM_ROW        = 8                     ; the first item's row; one every second row
ITEM_COL        = 5                     ; the cursor's column; the text starts two to its right
VALUE_COL       = 14                    ; where a setting's value is printed
LOGO_ROW        = 1
LOGO_COL        = 3
FRAME_TOP       = 6                     ; the rows and columns the bikes' trails run along
FRAME_BOTTOM    = 21
FRAME_LEFT      = 1
FRAME_RIGHT     = 38
SHINE_PERIOD    = 100                   ; a glint crosses the logo every this many steps of 2 frames
HOLD_TICKS      = 250                   ; the finished frame stays this long, then the bikes ride again
SPRITE_PTRS     = TEXT_SCREEN + $3F8
PACES           = 3

ENTRIES         = 8
ENTRY           = 16                    ; 8 of score, 8 of name
HI_ROW          = 11                    ; the first entry's row
HI_PROMPT       = 23                    ; the prompt's row, and the disk messages'
HI_COL          = 9
NAME_LEN        = 8
LINE_LEN        = 21                    ; a table row: rank, 2 spaces, score, 2 spaces, name

; What a key or the joystick asks for, as bits. The low five are the
; joystick's own, active high.
ACT_UP          = $01
ACT_DOWN        = $02
ACT_LEFT        = $04
ACT_RIGHT       = $08
ACT_FIRE        = $10
ACT_ONE         = $20
ACT_TWO         = $40
ACT_SOUND       = $80

        .segment "CODE"

; Once, at the start: the logo's and the trail's characters into the font.
MenuInit:
        ldx     #LOGO_CHARS * 8 - 1
@logo:  lda     LogoChars,x
        sta     CHARSET + LOGO_CODE * 8,x
        dex
        cpx     #$FF
        bne     @logo
        ldx     #TRAIL_CHARS * 8 - 1
@trail: lda     TrailChars,x
        sta     CHARSET + TRAIL_CODE * 8,x
        dex
        bpl     @trail
        rts

; The menu. Returns A = zAI for the game chosen, AI_BOTH if nothing was
; touched for MENU_SECONDS, or MENU_BACK for a key the menu has no use for.
Menu:
        ldx     #MenuLines - Lines
        jsr     LogoScreen
        jsr     MenuLoop
        pha
        lda     #0                      ; the bikes go when the menu does
        sta     $D015
        pla
        rts

; A clear screen with the logo, the lines at Lines + X, and the bikes
; setting off to draw the frame.
LogoScreen:
        txa
        pha
        lda     #$20
        ldx     #COL_GREY
        jsr     ClearText
        jsr     TextOn
        ldx     #LOGO_WIDTH - 1         ; the logo, a colour to each row
@logo:
        .repeat 4, row                  ; LOGO_ROWS, which logo.inc sets further down
        lda     LogoCodes + row * LOGO_WIDTH,x
        sta     TEXT_SCREEN + (LOGO_ROW + row) * 40 + LOGO_COL,x
        lda     LogoInk + row
        sta     COLOUR_RAM + (LOGO_ROW + row) * 40 + LOGO_COL,x
        .endrepeat
        dex
        bpl     @logo
        pla
        tax
        jsr     PrintLines
        jmp     AnimStart

MenuLoop:
        jsr     JoyNow                  ; a fire button still held from before doesn't pick
        sta     JoyLast
@shown: jsr     ShowValues
        jsr     DotFill
        lda     #MENU_SECONDS
        sta     MenuSecs
        lda     #50
        sta     MenuTicks
@tick:  jsr     WaitTick
        jsr     AnimStep
        jsr     LogoStep
        jsr     ReadKey
        beq     @joy0                   ; no key (A isn't 0 then)
        ldx     #KEYS - 1
@key:   cmp     MenuKeys,x
        beq     @found
        dex
        bpl     @key
        lda     #MENU_BACK
        rts
@joy0:  lda     #0
        beq     @joy
@found: lda     KeyAct,x
@joy:   sta     zTmp3
        lda     JoyLast                 ; the joystick's newly pressed directions
        eor     #$FF
        sta     zTmp2
        jsr     JoyNow
        sta     JoyLast
        and     zTmp2
        ora     zTmp3
        bne     @act
        dec     MenuTicks
        bne     @tick
        lda     #50
        sta     MenuTicks
        dec     MenuSecs
        bne     @tick
        lda     #AI_BOTH
        rts

@act:   sta     zTmp3
        asl     a
        bcs     @sound
        asl     a
        bcs     @two
        asl     a
        bcs     @one
        lda     zTmp3
        lsr     a
        bcc     :+
        lda     MenuItem                ; up
        beq     @back
        dec     MenuItem
        bpl     @back
:       lsr     a
        bcc     :+
        ldx     MenuItem                ; down
        cpx     #ITEMS - 1
        bcs     @back
        inc     MenuItem
        bne     @back
:       ldx     #$FF
        lsr     a
        bcs     @change                 ; left
        ldx     #1
        lsr     a
        bcs     @change                 ; right
        ldx     MenuItem                ; fire
        beq     @one
        dex
        beq     @two
        ldx     #1
@change:
        lda     MenuItem                ; X = which way: only the settings change
        cmp     #2
        bcc     @back
        bne     @sound
        txa
        clc
        adc     PaceSet
        bpl     :+
        lda     #PACES - 1
:       cmp     #PACES
        bcc     :+
        lda     #0
:       sta     PaceSet
        jmp     @shown
@sound: jsr     NextSound
@back:  jmp     @shown
@one:   lda     #AI_P2
        rts
@two:   lda     #AI_NONE
        rts

; The keyboard. With TEST_KEYS it's a script, a key every half second:
; headless VICE can't press keys, so this is how the menu gets tested.
.ifdef TEST_KEYS
ReadKey:
        dec     TestWait
        bne     @none
        lda     #25
        sta     TestWait
        ldx     TestPos
        lda     TestKeys,x
        beq     @none
        inc     TestPos
        rts
@none:  lda     #0
        rts
.else
ReadKey         = GetKey
.endif

; Joystick 2, active high: bits 0-4 are up, down, left, right, fire.
JoyNow:
        lda     #$FF
        sta     CIA1_PRA
        lda     CIA1_PRA
        eor     #$FF
        and     #$1F
        rts

; The cursor, and the two settings' values.
ShowValues:
        ldx     #ITEMS - 1
@cur:   lda     CursorLo,x
        sta     zPix
        lda     CursorHi,x
        sta     zPix + 1
        ldy     #0
        lda     #' '
        cpx     MenuItem
        bne     :+
        lda     #'>'
:       sta     (zPix),y
        lda     zPix + 1                ; the cursor's cell is white, whatever was there
        clc
        adc     #>(COLOUR_RAM - TEXT_SCREEN)
        sta     zPix + 1
        lda     #COL_WHITE
        sta     (zPix),y
        dex
        bpl     @cur
        ldx     PaceSet
        lda     PaceNameLo,x
        sta     zPtr
        lda     PaceNameHi,x
        sta     zPtr + 1
        ldx     #VALUE_COL
        ldy     #ITEM_ROW + 4
        lda     #COL_WHITE
        jsr     PrintText
        lda     SoundMode
        asl
        rol
        rol
        and     #3                      ; 0 effects, 2 both, 3 music
        tax
        lda     SoundNameLo,x
        sta     zPtr
        lda     SoundNameHi,x
        sta     zPtr + 1
        ldx     #VALUE_COL
        ldy     #ITEM_ROW + 6
        lda     #COL_WHITE
        jmp     PrintText

; A glint crosses the logo: two columns of it are white, moving a column
; every second frame, and the columns behind go back to their rows'
; colours. Then nothing until SHINE_PERIOD comes round.
LogoStep:
        lda     zTick
        lsr     a
        bcs     @done
        ldx     ShinePos
        inx
        cpx     #SHINE_PERIOD
        bcc     :+
        ldx     #0
:       stx     ShinePos
        cpx     #LOGO_WIDTH
        bcs     @behind
        lda     #COL_WHITE
        .repeat 4, row
        sta     COLOUR_RAM + (LOGO_ROW + row) * 40 + LOGO_COL,x
        .endrepeat
@behind:
        txa
        sec
        sbc     #2
        bcc     @done
        cmp     #LOGO_WIDTH
        bcs     @done
        tax
        .repeat 4, row
        lda     LogoInk + row
        sta     COLOUR_RAM + (LOGO_ROW + row) * 40 + LOGO_COL,x
        .endrepeat
@done:  rts

; The arena's grid dots in every empty cell inside the frame.
DotFill:
        lda     #<(TEXT_SCREEN + (FRAME_TOP + 1) * 40)
        sta     zPix
        sta     zPtr
        lda     #>(TEXT_SCREEN + (FRAME_TOP + 1) * 40)
        sta     zPix + 1
        lda     #>(COLOUR_RAM + (FRAME_TOP + 1) * 40)
        sta     zPtr + 1
        ldx     #FRAME_BOTTOM - FRAME_TOP - 1
@row:   ldy     #FRAME_RIGHT - 1
@cell:  lda     (zPix),y
        cmp     #' '
        bne     @next
        lda     #DOT_CODE
        sta     (zPix),y
        lda     #COL_DARKGREY
        sta     (zPtr),y
@next:  dey
        cpy     #FRAME_LEFT
        bne     @cell
        lda     zPix
        clc
        adc     #40
        sta     zPix
        sta     zPtr
        bcc     :+
        inc     zPix + 1
        inc     zPtr + 1
:       dex
        bne     @row
        rts

; ---------------------------------------------------------------------------
; The two bikes ride round the menu and their trails make its frame: the
; yellow one along the top and down the right, the cyan one along the
; bottom and up the left. A bike is a sprite; its trail is characters,
; one for every cell it has left. Leg 0 is the long side, leg 1 the short
; one, and 2 is finished. Tables are by bike * 2 + leg.

; Start the ride, or start it again: the old trails go first.
AnimStart:
        lda     #<TEXT_SCREEN
        sta     zPix
        lda     #>TEXT_SCREEN
        sta     zPix + 1
        ldx     #4
        ldy     #0
@wipe:  lda     (zPix),y
        cmp     #DOT_CODE + 1           ; a trail character
        bcc     :+
        lda     #' '
        sta     (zPix),y
:       iny
        bne     @wipe
        inc     zPix + 1
        dex
        bne     @wipe
        lda     #BIKE_SHAPE_1           ; ClearText went over the sprite pointers
        sta     SPRITE_PTRS
        lda     #BIKE_SHAPE_2
        sta     SPRITE_PTRS + 1
        lda     #0
        sta     $D017                   ; no expansion, in front of the text
        sta     $D01D
        sta     $D01B
        lda     #$03
        sta     $D01C                   ; both multicolour: white and dark grey shared
        lda     #COL_WHITE
        sta     $D025
        lda     #COL_DARKGREY
        sta     $D026
        ldx     #1
@bike:  lda     BikeInk,x
        sta     $D027,x
        lda     StartLo,x
        sta     AnPtrLo,x
        lda     StartHi,x
        sta     AnPtrHi,x
        lda     #0
        sta     AnLeg,x
        jsr     LegStart
        dex
        bpl     @bike
        jsr     AnimPlace
        lda     #$03
        sta     $D015
        rts

; Bike X starts leg AnLeg: where its sprite is, its shape, how far it goes.
LegStart:
        txa
        asl     a
        ora     AnLeg,x
        tay
        lda     LegXLo,y
        sta     AnXLo,x
        lda     LegXHi,y
        sta     AnXHi,x
        lda     LegY,y
        sta     AnY,x
        lda     LegCells,y
        sta     AnCount,x
        lda     LegFirst,y
        sta     AnChar,x
        lda     #0
        sta     AnSub,x
        lda     ShapeLo,x
        sta     zPix
        lda     #>SPRITE_SHAPES
        sta     zPix + 1
        lda     LegImage,y
        tay
        lda     BikeSrcLo,y
        sta     zPtr
        lda     BikeSrcHi,y
        sta     zPtr + 1
        ldy     #62
@copy:  lda     (zPtr),y
        sta     (zPix),y
        dey
        bpl     @copy
        rts

; A frame of the ride. Once both bikes have finished, the frame stays for
; HOLD_TICKS and then they ride again.
AnimStep:
        lda     AnLeg
        and     AnLeg + 1
        cmp     #2
        bne     @ride
        dec     AnWait
        bne     @done
        jmp     AnimStart
@done:  rts
@ride:  ldx     #1
@bike:  jsr     BikeStep
        dex
        bpl     @bike
        jmp     AnimPlace

; Bike X's frame of the ride. Keeps X.
BikeStep:
        lda     AnLeg,x
        cmp     #2
        bcc     :+
        rts
:       txa
        asl     a
        ora     AnLeg,x
        tay
        lda     AnXLo,x
        clc
        adc     LegDX,y
        sta     AnXLo,x
        lda     AnXHi,x
        adc     LegDXHi,y
        sta     AnXHi,x
        lda     AnY,x
        clc
        adc     LegDY,y
        sta     AnY,x
        inc     AnSub,x
        lda     AnSub,x
        cmp     #4                      ; 2 pixels a frame: a cell every four
        bcs     :+
        rts
:
        lda     #0
        sta     AnSub,x
        lda     AnPtrLo,x               ; the cell it has left becomes trail
        sta     zPix
        lda     AnPtrHi,x
        sta     zPix + 1
        sty     zTmp2
        ldy     #0
        lda     AnChar,x
        sta     (zPix),y
        lda     zPix + 1
        clc
        adc     #>(COLOUR_RAM - TEXT_SCREEN)
        sta     zPix + 1
        lda     BikeInk,x
        sta     (zPix),y
        ldy     zTmp2
        lda     LegChar,y
        sta     AnChar,x
        lda     AnPtrLo,x
        clc
        adc     LegStepLo,y
        sta     AnPtrLo,x
        lda     AnPtrHi,x
        adc     LegStepHi,y
        sta     AnPtrHi,x
        dec     AnCount,x
        bne     @next
        inc     AnLeg,x
        lda     AnLeg,x
        cmp     #2
        bcc     @turn
        lda     $D015                   ; finished: this bike goes
        and     BikeOff,x
        sta     $D015
        lda     #HOLD_TICKS
        sta     AnWait
        bne     @next
@turn:  jmp     LegStart
@next:  rts

; The sprites where the bikes are.
AnimPlace:
        lda     AnXLo
        sta     $D000
        lda     AnY
        sta     $D001
        lda     AnXLo + 1
        sta     $D002
        lda     AnY + 1
        sta     $D003
        lda     AnXHi + 1
        asl     a
        ora     AnXHi
        and     #$03
        sta     $D010
        rts

; The next sound setting: both, music only, effects only.
NextSound:
        lda     SoundMode
        beq     @both
        cmp     #SOUND_MUSIC
        beq     @fx
        lda     #SOUND_MUSIC
        bne     @set
@both:  lda     #SOUND_BOTH
        bne     @set
@fx:    lda     #SOUND_EFFECTS
@set:   sta     SoundMode
        rts

; Print the lines at Lines + X: row, column, colour and string for each,
; up to a row of $FF.
PrintLines:
@line:  lda     Lines,x
        bmi     @done
        sta     zTmp2
        lda     Lines + 3,x
        sta     zPtr
        lda     Lines + 4,x
        sta     zPtr + 1
        txa
        pha
        lda     Lines + 2,x
        pha
        lda     Lines + 1,x
        tax
        ldy     zTmp2
        pla
        jsr     PrintText
        pla
        clc
        adc     #5
        tax
        bne     @line
@done:  rts

; ---------------------------------------------------------------------------
; A fresh table: the default riders, with nothing scored.
InitHiscores:
        ldx     #ENTRIES * ENTRY - 1
@char:  lda     HiDefault,x
        sta     HiTable,x
        dex
        bpl     @char
        rts

; The table from disk, if there's one there. It can take a few seconds.
LoadHiscores:
        lda     #$20
        ldx     #COL_GREY
        jsr     ClearText
        jsr     TextOn
        ldx     #HiLoading - Lines
        jsr     PrintLines
        jmp     LoadScores

; The table on the text screen, with no entry picked out.
ShowHiscores:
        lda     #$FF
        sta     HiNew
        jsr     HiscoreScreen
        ; fall through

; The table's rows, and the dots round them.
DrawRows:
        ldx     #LINE_LEN - 1
        lda     #' '
@clear: sta     LineBuf,x
        dex
        bpl     @clear
        lda     #STR_END
        sta     LineBuf + LINE_LEN
        ldx     #0
@row:   stx     zTmp2                   ; the entry
        txa
        clc
        adc     #'1'
        sta     LineBuf
        txa
        asl     a
        asl     a
        asl     a
        asl     a
        tay
        ldx     #0
@copy:  lda     HiTable,y
        sta     LineBuf + 3,x
        lda     HiTable + 8,y
        sta     LineBuf + 13,x
        iny
        inx
        cpx     #8
        bne     @copy
        lda     #<LineBuf
        sta     zPtr
        lda     #>LineBuf
        sta     zPtr + 1
        lda     zTmp2
        tax
        clc
        adc     #HI_ROW
        tay
        lda     RankInk,x
        ldx     #HI_COL
        jsr     PrintText
        ldx     zTmp2
        inx
        cpx     #ENTRIES
        bne     @row
        jmp     DotFill

; The table's screen, without its rows.
HiscoreScreen:
        lda     #1
        sta     HiShown
        ldx     #HiLines - Lines
        jmp     LogoScreen

; Call it once a frame whilst the table might be up: the bikes ride, the
; glint crosses the logo and a new entry flashes. If it isn't up, nothing.
HiscoreStep:
        lda     HiShown
        beq     @done
        jsr     AnimStep
        jsr     LogoStep
        ldx     HiNew
        bmi     @done
        lda     HiCellLo,x
        sta     zPix
        sta     zPtr
        lda     HiCellHi,x
        sta     zPix + 1
        clc
        adc     #>(COLOUR_RAM - TEXT_SCREEN)
        sta     zPtr + 1
        lda     zTick
        lsr     a
        lsr     a
        and     #$07
        tax
        ldy     #LINE_LEN - 1
@cell:  lda     (zPix),y
        cmp     #DOT_CODE
        beq     :+                      ; the dots stay as they are
        lda     FlashInk,x
        sta     (zPtr),y
:       dey
        bpl     @cell
@done:  rts

; The table is finished with: the bikes go. Keeps the carry.
HiscoreGone:
        lda     #0
        sta     HiShown
        sta     $D015
        rts

; After a game. A = the winner (0 or 1), or $FF if the game was abandoned.
; Against the computer the score is player 1's, win or lose; with two
; players it's the winner's. If it beats an entry it goes into the table and
; the player types a name: up to eight characters, DEL to go back, RETURN to
; finish. Then it's saved to disk. Returns carry set if the table is on the
; screen.
HiscoreEntry:
        tax
        bmi     @no
        lda     zAI
        beq     :+                      ; two people
        ldx     #0
:       txa
        asl     a
        asl     a
        asl     a
        clc
        adc     #<ScoreP1               ; ScoreP2 follows ScoreP1
        sta     zPtr
        lda     #>ScoreP1
        adc     #0
        sta     zPtr + 1
        lda     #<HiTable
        sta     zPix
        lda     #>HiTable
        sta     zPix + 1
        ldx     #0
@rank:  ldy     #0
@cmp:   lda     (zPtr),y                ; right-aligned digits and spaces compare as numbers
        cmp     (zPix),y
        bne     @diff
        iny
        cpy     #8
        bne     @cmp
@next:  lda     zPix
        clc
        adc     #ENTRY
        sta     zPix
        inx
        cpx     #ENTRIES
        bne     @rank
@no:    clc
        rts
@diff:  bcc     @next

        stx     HiNew
        lda     zPix
        sta     HiOfs
        ldy     #(ENTRIES - 1) * ENTRY - 1      ; move the entries from here on down one
@shift: cpy     HiOfs
        bcc     @put
        lda     HiTable,y
        sta     HiTable + ENTRY,y
        dey
        cpy     #$FF
        bne     @shift
@put:   ldx     HiOfs
        ldy     #0
@score: lda     (zPtr),y
        sta     HiTable,x
        lda     #' '
        sta     HiTable + 8,x
        inx
        iny
        cpy     #8
        bne     @score
        lda     #0
        sta     NameLen

        jsr     HiscoreScreen
        ldx     #HiPrompt - Lines
        jsr     PrintLines
@show:  jsr     DrawRows
@key:   jsr     WaitTick
        jsr     HiscoreStep
        jsr     ReadKey
        beq     @key
        cmp     #KEY_RETURN
        beq     @done
        cmp     #KEY_DEL
        bne     @char
        lda     NameLen
        beq     @key
        dec     NameLen
        lda     #' '
        jsr     PutName
        jmp     @show
@char:  cmp     #' '
        bcc     @key
        cmp     #'Z' + 1
        bcs     @key
        ldy     NameLen
        cpy     #NAME_LEN
        bcs     @key
        and     #$3F                    ; a letter's screen code; the rest are the same as ASCII
        jsr     PutName
        inc     NameLen
        bne     @show
@done:  ldx     #HiSaving - Lines
        jsr     PrintLines
        lda     $D015                   ; no sprites whilst the disk's busy: they take time from the
        pha                             ; processor, and the KERNAL's timing with the drive is tight
        lda     #0
        sta     $D015
        jsr     SaveScores
        pla
        sta     $D015
        ldx     #HiSaved - Lines
        bcc     :+
        ldx     #HiNotSaved - Lines
:       jsr     PrintLines
        sec
        rts

; A to the new entry's name, at NameLen.
PutName:
        pha
        lda     HiOfs
        clc
        adc     #8
        adc     NameLen
        tax
        pla
        sta     HiTable,x
        rts

        .assert <HiTable = 0, error, "the hi-score table must start on a page"

        .segment "HIGH"                 ; at $A000: nothing here is read until the game is running

; Before the character map: GetKey's codes are ASCII.
MenuKeys:       .byte   KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_RETURN, '1', ' ', '2', 'M'
KEYS            = * - MenuKeys
KeyAct:         .byte   ACT_UP, ACT_DOWN, ACT_LEFT, ACT_RIGHT, ACT_FIRE, ACT_ONE, ACT_ONE, ACT_TWO, ACT_SOUND

.ifdef TEST_KEYS
TestKeys:       .byte   "ANTX", KEY_DEL, KEY_RETURN, "BOB", KEY_RETURN
                .byte   KEY_DOWN, KEY_DOWN, KEY_RIGHT, KEY_DOWN, KEY_RETURN, "M"
                .byte   KEY_UP, KEY_LEFT, KEY_LEFT, KEY_LEFT, "Q", 0
.endif

; The ride, by bike * 2 + leg: yellow along the top then down the right,
; cyan along the bottom then up the left. Sprite positions are the VIC's:
; x = 24 + the pixel, y = 50 + the line.
LegImage:       .byte   1, 2, 3, 0                      ; heading right, down, left, up
LegXLo:         .byte   <24, <(24 + FRAME_RIGHT * 8), <(24 + (FRAME_RIGHT - 1) * 8), 24 + FRAME_LEFT * 8
LegXHi:         .byte   >24, >(24 + FRAME_RIGHT * 8), >(24 + (FRAME_RIGHT - 1) * 8), 0
LegY:           .byte   50 + FRAME_TOP * 8, 50 + FRAME_TOP * 8 - 12, 50 + FRAME_BOTTOM * 8, 50 + FRAME_BOTTOM * 8 - 4
LegDX:          .byte   2, 0, <-2, 0
LegDXHi:        .byte   0, 0, >-2, 0
LegDY:          .byte   0, 2, 0, <-2
LegStepLo:      .byte   <1, <40, <-1, <-40
LegStepHi:      .byte   >1, >40, >-1, >-40
LegCells:       .byte   FRAME_RIGHT - FRAME_LEFT, FRAME_BOTTOM - FRAME_TOP, FRAME_RIGHT - FRAME_LEFT, FRAME_BOTTOM - FRAME_TOP
LegFirst:       .byte   TRAIL_CODE + 3, TRAIL_CODE + 4, TRAIL_CODE + 5, TRAIL_CODE + 6     ; the corners
LegChar:        .byte   TRAIL_CODE + 1, TRAIL_CODE + 2, TRAIL_CODE + 1, TRAIL_CODE + 2     ; across, down
BikeInk:        .byte   COL_YELLOW, COL_CYAN
BikeOff:        .byte   %11111110, %11111101
StartLo:        .byte   <(TEXT_SCREEN + FRAME_TOP * 40 + FRAME_LEFT), <(TEXT_SCREEN + FRAME_BOTTOM * 40 + FRAME_RIGHT)
StartHi:        .byte   >(TEXT_SCREEN + FRAME_TOP * 40 + FRAME_LEFT), >(TEXT_SCREEN + FRAME_BOTTOM * 40 + FRAME_RIGHT)
BIKE_SHAPE_1    = 0                     ; the arena's two bike shapes, which it rebuilds itself
BIKE_SHAPE_2    = 2
ShapeLo:        .byte   <(SPRITE_SHAPES + BIKE_SHAPE_1 * 64), <(SPRITE_SHAPES + BIKE_SHAPE_2 * 64)
LogoInk:        .byte   COL_WHITE, COL_YELLOW, COL_ORANGE, COL_RED
DOT_CODE        = TRAIL_CODE

; The table's rows: gold, silver and bronze, then the rest. A new one runs
; through FlashInk, a colour every four frames.
RankInk:        .byte   COL_YELLOW, COL_LIGHTGREY, COL_ORANGE
                .res    ENTRIES - 3, COL_GREY
FlashInk:       .byte   COL_WHITE, COL_WHITE, COL_YELLOW, COL_YELLOW, COL_ORANGE, COL_RED, COL_ORANGE, COL_YELLOW
HiCellLo:
        .repeat ENTRIES, entry
        .byte   <(TEXT_SCREEN + (HI_ROW + entry) * 40 + HI_COL)
        .endrepeat
HiCellHi:
        .repeat ENTRIES, entry
        .byte   >(TEXT_SCREEN + (HI_ROW + entry) * 40 + HI_COL)
        .endrepeat

CursorLo:
        .repeat ITEMS, item
        .byte   <(TEXT_SCREEN + (ITEM_ROW + item * 2) * 40 + ITEM_COL)
        .endrepeat
CursorHi:
        .repeat ITEMS, item
        .byte   >(TEXT_SCREEN + (ITEM_ROW + item * 2) * 40 + ITEM_COL)
        .endrepeat

        .include "screencodes.inc"

.macro  textline row, col, colour, string
        .byte   row, col, colour
        .word   string
.endmacro

Lines:
MenuLines:
        textline ITEM_ROW, ITEM_COL, COL_WHITE, TextOne
        textline ITEM_ROW + 2, ITEM_COL, COL_WHITE, TextTwo
        textline ITEM_ROW + 4, ITEM_COL, COL_WHITE, TextPace
        textline ITEM_ROW + 6, ITEM_COL, COL_WHITE, TextSound
        textline 16, 4, COL_GREY, TextKeys
        textline 17, 4, COL_GREY, TextKeys1
        textline 18, 4, COL_GREY, TextKeys2
        textline 20, 3, COL_GREY, TextJoy
        textline 23, 3, COL_DARKGREY, TextHow
        textline 24, 3, COL_DARKGREY, TextStop
        .byte   $FF
HiLines:
        textline HI_ROW - 2, 11, COL_CYAN, TextHi
        .byte   $FF
HiPrompt:
        textline HI_PROMPT, HI_COL - 3, COL_GREY, TextName
        .byte   $FF
HiLoading:
        textline 12, 11, COL_GREY, TextLoading
        .byte   $FF
HiSaving:                               ; these three print over the prompt
        textline HI_PROMPT, HI_COL - 3, COL_GREY, TextSaving
        .byte   $FF
HiSaved:
        textline HI_PROMPT, HI_COL - 3, COL_GREY, TextSaved
        .byte   $FF
HiNotSaved:
        textline HI_PROMPT, HI_COL - 3, COL_ORANGE, TextNotSaved
        .byte   $FF

TextOne:        .byte   "  ONE PLAYER V COMPUTER", STR_END
TextTwo:        .byte   "  TWO PLAYERS", STR_END
TextPace:       .byte   "  PACE", STR_END
TextSound:      .byte   "  SOUND", STR_END
TextKeys:       .byte   "         UP DOWN LEFT RIGHT BOOST", STR_END
TextKeys1:      .byte   "PLAYER 1  2   A    W    E     R", STR_END
TextKeys2:      .byte   "PLAYER 2  @  RSH   :    ;     L", STR_END
TextJoy:        .byte   "JOYSTICKS: PORT 2 = P1, PORT 1 = P2", STR_END
TextHow:        .byte   "JOYSTICK OR CURSORS, FIRE OR RETURN", STR_END
TextStop:       .byte   "RUN/STOP ENDS A GAME", STR_END
TextHi:         .byte   "LIGHT CYCLE HEROES", STR_END
TextName:       .byte   "TYPE YOUR NAME, THEN RETURN", STR_END
TextLoading:    .byte   "LOADING HI-SCORES", STR_END
TextSaving:     .byte   "SAVING TO DISK             ", STR_END
TextSaved:      .byte   "SAVED TO DISK              ", STR_END
TextNotSaved:   .byte   "NOT SAVED. CHECK THE DISK  ", STR_END

PaceSlow:       .byte   "SLOW  ", STR_END
PaceNormal:     .byte   "NORMAL", STR_END
PaceFast:       .byte   "FAST  ", STR_END
PaceNameLo:     .byte   <PaceSlow, <PaceNormal, <PaceFast
PaceNameHi:     .byte   >PaceSlow, >PaceNormal, >PaceFast

SoundFx:        .byte   "EFFECTS ONLY     ", STR_END
SoundBoth:      .byte   "MUSIC AND EFFECTS", STR_END
SoundMusic:     .byte   "MUSIC ONLY       ", STR_END
SoundNameLo:    .byte   <SoundFx, 0, <SoundBoth, <SoundMusic
SoundNameHi:    .byte   >SoundFx, 0, >SoundBoth, >SoundMusic

        .segment "HIGH"                 ; at $A000, read once the game is running

        .include "logo.inc"
        .assert LOGO_ROWS = 4, error, "Menu draws four rows of logo"

        .segment "HIGH"                 ; at $A000: nothing here is read until the game is running

; The table before anyone has scored: ENTRIES rows of a score and a name.
HiDefault:      .byte   "     000", "RASTER  "
                .byte   "     000", "SPRITE  "
                .byte   "     000", "VECTOR  "
                .byte   "     000", "TURBO   "
                .byte   "     000", "PIXEL   "
                .byte   "     000", "BLADE   "
                .byte   "     000", "STATIC  "
                .byte   "     000", "GLITCH  "
        .assert * - HiDefault = ENTRIES * ENTRY, error, "a default for every row of the table"

        .segment "BSS"

MenuItem:       .res 1                  ; the cursor's row, 0 to ITEMS - 1
PaceSet:        .res 1                  ; 0 slow, 1 normal, 2 fast
JoyLast:        .res 1
MenuSecs:       .res 1
MenuTicks:      .res 1
HiNew:          .res 1                  ; the entry just made, or $FF
HiShown:        .res 1                  ; not 0 whilst the table is up
HiOfs:          .res 1                  ; its place in the table
NameLen:        .res 1
LineBuf:        .res LINE_LEN + 1
AnXLo:          .res 2                  ; the ride, a byte for each bike
AnXHi:          .res 2
AnY:            .res 2
AnPtrLo:        .res 2                  ; the cell it's in
AnPtrHi:        .res 2
AnLeg:          .res 2
AnCount:        .res 2                  ; cells left in this leg
AnSub:          .res 2                  ; frames into this cell
AnChar:         .res 2                  ; the trail character for the cell it's in
AnWait:         .res 1
ShinePos:       .res 1                  ; the glint's column on the logo, or past it
.ifdef TEST_KEYS
TestWait:       .res 1
TestPos:        .res 1
.endif

        .segment "HISCORE"

HiTable:        .res ENTRIES * ENTRY
