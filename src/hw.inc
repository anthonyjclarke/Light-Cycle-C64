; Light Cycle (C64) — hardware registers, memory layout and constants

; CPU port
CPU_PORT        = $01
MEM_IO_ONLY     = $35           ; RAM everywhere except I/O at $D000 (no BASIC/KERNAL)
MEM_CHARROM     = $33           ; character ROM at $D000 (for copying the font)

; Hardware vectors (RAM under the KERNAL while MEM_IO_ONLY)
VEC_NMI         = $FFFA
VEC_RESET       = $FFFC
VEC_IRQ         = $FFFE

; VIC-II
VIC_CTRL1       = $D011
VIC_RASTER      = $D012
VIC_CTRL2       = $D016
VIC_MEMSETUP    = $D018
VIC_IRQ_FLAG    = $D019
VIC_IRQ_MASK    = $D01A
VIC_BORDER      = $D020
VIC_BG0         = $D021

; CIA
CIA1_PRA        = $DC00         ; keyboard column select (write) / joystick 2 (read)
CIA1_PRB        = $DC01         ; keyboard row read / joystick 1
CIA1_DDRA       = $DC02
CIA1_DDRB       = $DC03
CIA1_ICR        = $DC0D
CIA2_PRA        = $DD00         ; bits 0-1: VIC bank, inverted
CIA2_DDRA       = $DD02
CIA2_ICR        = $DD0D

; SID
SID             = $D400
SID_V1          = SID + 0       ; voice n at SID + 7*(n-1): freq lo/hi, pw lo/hi, ctrl, AD, SR
SID_V2          = SID + 7
SID_V3          = SID + 14
SID_VOLUME      = $D418

; Memory layout: VIC bank 1 ($4000-$7FFF), see docs/REMIX_PLAN.md
VIC_BANK_BITS   = %10           ; $DD00 value selecting bank 1
SPRITE_SHAPES   = $4000         ; 16 shapes of 64 bytes
TEXT_SCREEN     = $4400         ; menus: 40x25 screen codes; rows 20-23 are the game's status pane
CHARSET         = $4800         ; menus and the pane (copy of ROM font for now)
ARENA_CHARS     = $5000         ; the 256 block characters
SCREEN_A        = $5800         ; the arena's two screens, double buffered
SCREEN_B        = $5C00         ; ...the second shares its RAM with the intro's colours
BITMAP_COLOURS  = $5C00         ; intro picture: screen colours (unpacked each time it shows)
BITMAP          = $6000         ; intro picture: 160x200 multicolour bitmap
COLOUR_RAM      = $D800
MAP             = $8000         ; the arena: 128 x 64 characters, RAM under the BASIC ROM

; $D018 values: screen at bank+nibble*$400, charset/bitmap at bank+bits*$400
MEMSETUP_TEXT   = ((TEXT_SCREEN - $4000) / $400) << 4 | ((CHARSET - $4000) / $400)
MEMSETUP_BITMAP = ((BITMAP_COLOURS - $4000) / $400) << 4 | $08

; Arena: a map of MAP_W x MAP_H characters, each four 4x4-pixel blocks. Game
; coordinates are blocks: x 0-255, y 0-127, one byte each.
MAP_W           = 128
MAP_H           = 64
ARENA_H         = MAP_H * 2     ; blocks; the width is 256, a whole byte
ARENA_ROWS      = 20            ; character rows of arena above the pane
; The one-screen arena of a two-player game: a piece of the map the size of
; the view, 76 x 38 blocks with a wall two blocks thick just inside its edge.
; The view stays on it (scroll.s).
DUEL_LEFT       = 90            ; its first block, wall included. Even, so it starts on a character
DUEL_TOP        = 44
DUEL_RIGHT      = DUEL_LEFT + 75
DUEL_BOTTOM     = DUEL_TOP + 37
PANE_ROW        = 20            ; the pane's first row on TEXT_SCREEN
RADAR_CODE      = $C0           ; the map's 32 characters: screen codes $C0-$DF, row by row
RADAR_CHARS     = CHARSET + RADAR_CODE * 8
RADAR_COL       = 16            ; the map in the pane: 8 x 4 characters from this column, 64 x 32 pixels

; Block states: two bits each, which are also the multicolour pixel pairs
BLOCK_EMPTY     = 0
BLOCK_P1        = 1             ; $D022
BLOCK_P2        = 2             ; $D023
BLOCK_WALL      = 3             ; colour RAM

; String terminator for PrintText (screen code 0 is '@')
STR_END         = $FF

; Colours
COL_BLACK       = 0
COL_WHITE       = 1
COL_RED         = 2
COL_CYAN        = 3
COL_PURPLE      = 4
COL_GREEN       = 5
COL_BLUE        = 6
COL_YELLOW      = 7
COL_ORANGE      = 8
COL_BROWN       = 9
COL_LIGHTRED    = 10
COL_DARKGREY    = 11
COL_GREY        = 12
COL_LIGHTGREEN  = 13
COL_LIGHTBLUE   = 14
COL_LIGHTGREY   = 15

; zInput bits, as on the Oric (zInput / KeyBitP1 in reference/oric/game.s)
IN_RIGHT        = $01
IN_LEFT         = $02
IN_DOWN         = $04
IN_UP           = $08
IN_BOOST        = $10
BOOST_MAX       = 128           ; a full bar of boost, in game-loop frames of boosting
PICKUP_BOOST    = BOOST_MAX / 2 ; what a pick-up puts back
BLADE_SHAPE     = 5             ; the bouncer's two pictures, 16 by 16 (scroll.s, bouncer.s)

; Key codes returned by GetKey / WaitKey (Oric ROM codes where the game used them)
; SoundMode: what a game plays. Bit 7 set = music plays, so no engines; bit 6 set = no crash noise
; either. Tested with BIT.
SOUND_EFFECTS   = $00                   ; engines and the crash, no music
SOUND_BOTH      = $80                   ; music on voices 1 and 2, the crash on voice 3
SOUND_MUSIC     = $C0                   ; music on all three voices

; The tunes, for MusicInit.
TUNE_MENU       = 0                     ; the picture, the menu and the hi-score table
TUNE_GAME       = 1

KEY_LEFT        = $08
KEY_RIGHT       = $09
KEY_DOWN        = $0A
KEY_UP          = $0B
KEY_RETURN      = $0D
KEY_STOP        = $03
KEY_DEL         = $7F
