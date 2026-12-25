; Light Cycle (C64) — entry point and attract loop
;
; The attract cycle: the intro picture, the menu, the hi-score table, then
; demo mode, the computer against itself, and round again. A key or fire on
; the picture or the table brings up the menu, and any key the menu doesn't
; use goes back to the picture, as on my Dork's Dilemma and Tycoon Tex
; remixes. A game is started from the menu: one player against the
; computer, or two players, five lives each. A played-out game ends on the
; hi-score table, where the player types a name if the score earned a
; place, and then goes back to the menu. RUN/STOP, and a key during the
; demo, go straight to the menu.

        .include "hw.inc"
        .include "zp.inc"

        .import __BSS_RUN__, __BSS_SIZE__, __HIGH_LOAD__, __HIGH_RUN__, __HIGH_SIZE__
        .import InitPlatform
        .import TextOn, ClearText, PrintText
        .import WaitTick, GetKey, ReadFire
        .import SetVolume, EnginesOff
        .import SeedRandom, SetupFrameCost, RoundStart, RunTick, Crash
        .import IntroScreen
        .import DefineHudGlyphs, ResetScores, DecideWinner, FlashWinner, Delay
        .import InitScroll, ArenaOff
        .import MusicInit, MusicStop, SoundMode, ArenaNo
        .import ScoreP1
        .import Menu, MenuInit, PaceSet, InitHiscores, LoadHiscores, ShowHiscores, HiscoreEntry
        .import HiscoreStep, HiscoreGone
        .import DiskDevice
        .export Start

DEFAULT_VOLUME  = 10
DEFAULT_SPEED   = 1
INTRO_SECONDS   = 8                     ; idle time on the picture
HISCORE_SECONDS = 6                     ; idle time on the hi-score table
DEMO_LEVEL      = 2                     ; the demo's pace: the menu's NORMAL
DEMO_ROUNDS     = 4

AI_NONE         = %00                   ; two players
AI_P2           = %10                   ; one player against the computer (the Oric's)
AI_BOTH         = %11                   ; demo
MENU_BACK       = %01                   ; from Menu: back to the picture

        .segment "CODE"

Start:
        sei
        ldx     $BA                     ; the drive the game came from, for the hi-score table: 8 to 15,
        cpx     #8                      ; or 8 if it was a tape or nothing
        bcc     :+
        cpx     #16
        bcc     :++
:       ldx     #8
:       stx     DiskDevice
        lda     #<__HIGH_LOAD__         ; the data for $A000 loaded at $4000: move it up, in whole
        sta     zPtr                    ; pages, before the video memory goes there. The ROM is
        lda     #>__HIGH_LOAD__         ; still banked in, and writes go to the RAM under it.
        sta     zPtr + 1
        lda     #<__HIGH_RUN__
        sta     zPix
        lda     #>__HIGH_RUN__
        sta     zPix + 1
        ldx     #>(__HIGH_SIZE__ + 255)
        ldy     #0
@high:  lda     (zPtr),y
        sta     (zPix),y
        iny
        bne     @high
        inc     zPtr + 1
        inc     zPix + 1
        dex
        bne     @high
        lda     #0                      ; clear zero page ($00 and $01 are the processor port). BASIC
        ldx     #2                      ; and the KERNAL leave their own values there, and a variable
@zp:    sta     $00,x                   ; that's read before it's set would make the game play
        inx                             ; differently every time the program's layout changed.
        bne     @zp
        jsr     InitPlatform
        jsr     ClearBss
        jsr     DefineHudGlyphs
        jsr     InitScroll
        jsr     InitHiscores
        jsr     LoadHiscores
        jsr     MenuInit
        lda     #SOUND_BOTH
        sta     SoundMode
        lda     #1                      ; NORMAL
        sta     PaceSet
        lda     #$12                    ; fixed seed; mixed with the tick count when a key starts a game
        ldx     #$34
        ldy     #$56
        jsr     SeedRandom
        lda     #DEFAULT_VOLUME
        jsr     SetVolume
        lda     #DEFAULT_SPEED
        sta     zSpeed

.ifdef TEST_KEYS                        ; two games lost to the computer, for the table, then the menu
        lda     #AI_P2
        sta     zAI
        jsr     ResetScores
        ldx     #3
:       txa
        ora     #'1'
        sta     ScoreP1 + 4,x
        dex
        bpl     :-
        lda     #1
        jsr     HiscoreEntry
        jsr     ResetScores
        lda     #'5'
        sta     ScoreP1 + 6
        lda     #1
        jsr     HiscoreEntry
        jsr     Menu
        jsr     ShowHiscores
@hang:  jmp     @hang
.endif

.ifdef TEST_DUEL                        ; two-player games one after another, steered by DuelTurns
:       lda     #AI_NONE
        sta     zAI
        jsr     PlayGame
        jmp     :-
.endif

Attract:
        jsr     MenuMusic
@picture:
        jsr     IntroScreen
        lda     #INTRO_SECONDS          ; a key or fire brings the menu up sooner
        jsr     WaitAny
@menu:  jsr     Menu
        cmp     #MENU_BACK
        beq     @picture
        cmp     #AI_BOTH
        bne     @play
        jsr     ShowHiscores
        lda     #HISCORE_SECONDS
        jsr     WaitAny
        bcs     @menu
        jsr     MusicStop               ; nothing touched on all three: the demo
        jsr     Demo
        jsr     ArenaOff
        lda     DemoLeft                ; played right through: round again from the picture
        beq     Attract
        bne     @back                   ; stopped with a key or fire: the menu
@play:  sta     zAI
        jsr     MixSeed
        jsr     PlayGame
        jsr     ArenaOff
        lda     Winner                  ; abandoned with RUN/STOP: straight back to the menu
        bmi     @back
        jsr     MenuMusic
        jsr     HiscoreEntry            ; a played-out game ends on the table
        bcs     :+
        jsr     ShowHiscores
:       lda     #HISCORE_SECONDS
        jsr     WaitAny
        jmp     @menu
@back:  jsr     MenuMusic
        jmp     @menu

; The tune for the picture, the menu and the table, on all three voices.
MenuMusic:
        ldx     #3
        lda     #0
        jmp     MusicInit

; ---------------------------------------------------------------------------
; A match: rounds until a player has no lives left (or RUN/STOP), then the
; Oric's winner flash. zAI chooses the players.
PlayGame:
        jsr     GameSound
        jsr     ResetScores
        lda     #$FF                    ; the first round is in the classic arena
        sta     ArenaNo
        sta     Winner                  ; no winner until the game is played out
        lda     PaceSet                 ; slow, normal and fast start two levels apart
        asl     a
        jsr     SetupFrameCost
@round: jsr     RoundStart
@tick:  jsr     RunTick
        lda     zCrashed
        bne     @crash
.ifdef TEST_DUEL
        jsr     DuelSteer
.endif
        jsr     GetKey
        cmp     #KEY_STOP
        bne     @tick
        jmp     EnginesOff
@crash: jsr     Crash
        bne     @round
        jsr     EnginesOff
        jsr     DecideWinner
        sta     Winner
        jsr     FlashWinner
        jsr     Delay                   ; Oric GameOver: two Delays
        jmp     Delay

.ifdef TEST_DUEL
; Headless VICE can't press keys: every 16 ticks both cycles ask for the
; next turn in the script, player 2 four turns ahead of player 1.
DuelSteer:
        inc     DuelTick
        lda     DuelTick
        and     #$0F
        bne     @done
        lda     DuelTick
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        and     #$07
        tax
        lda     DuelTurns,x
        sta     zWantP1
        lda     DuelTurns + 4,x
        sta     zWantP2
@done:  rts
DuelTurns:      .byte   IN_UP, IN_RIGHT, IN_DOWN, IN_RIGHT, IN_DOWN, IN_LEFT, IN_UP, IN_LEFT
                .byte   IN_UP, IN_RIGHT, IN_DOWN, IN_RIGHT
.endif

; The SID as SoundMode wants it for a game: the engines and the crash, the
; music on two voices with the crash on the third, or the music on all three.
GameSound:
        jsr     MusicStop
        bit     SoundMode
        bpl     @done
        ldx     #3
        bvs     :+
        dex
:       lda     #0
        jsr     MusicInit
@done:  rts

; Computer against computer, silent (with volume 0 the Oric also skipped
; the start sweep), for DEMO_ROUNDS crashes or until a key or fire.
Demo:
        lda     #AI_BOTH
        sta     zAI
        lda     zVolume
        pha
.ifdef DEMO_SOUND                       ; for checking the sound modes: headless VICE can't start a game
        jsr     GameSound
.else
        lda     #0
        jsr     SetVolume
.endif
        lda     #DEMO_ROUNDS
        sta     DemoLeft
        jsr     ResetScores
        lda     #$FF                    ; the first round is in the classic arena
        sta     ArenaNo
        lda     #DEMO_LEVEL
        jsr     SetupFrameCost
@round: jsr     RoundStart
@tick:  jsr     RunTick
        lda     zCrashed
        bne     @crash
        jsr     GetKey
        bne     @quit
        jsr     ReadFire
        bcs     @quit
        jmp     @tick
@crash: jsr     Crash
        beq     @quit
        dec     DemoLeft
        bne     @round
@quit:  jsr     EnginesOff
        pla
        jmp     SetVolume

; Wait up to A seconds, or until a key or fire once fire has been let go.
; Returns carry set if it was a key or fire. Keeps the hi-score
; table moving if that's what is up, and puts its bikes away afterwards.
WaitAny:
        jsr     WaitQuiet
        jmp     HiscoreGone             ; keeps the carry
WaitQuiet:
        sta     TitleSecs
@held:  jsr     WaitTick
        jsr     HiscoreStep
        jsr     ReadFire
        bcs     @held
@sec:   lda     #50
        sta     TitleTicks
@tick:  jsr     WaitTick
        jsr     HiscoreStep
        jsr     ReadFire
        bcs     @done
        jsr     GetKey                  ; Z clear for a key (A isn't 0 without one)
        beq     :+
        sec
        rts
:       dec     TitleTicks
        bne     @tick
        dec     TitleSecs
        bne     @sec
        clc
@done:  rts

; A human started the game: let the moment vary the arena.
MixSeed:
        lda     zTick
        eor     zRnd3
        sta     zRnd3
        rts

; Zero the BSS segment (the loader leaves whatever was in RAM).
ClearBss:
        lda     #<__BSS_RUN__
        sta     zPtr
        lda     #>__BSS_RUN__
        sta     zPtr + 1
        ldx     #<__BSS_SIZE__
        ldy     #0
        tya
@loop:  cpx     #0
        bne     @byte
        dec     BssPages
        bmi     @done
@byte:  sta     (zPtr),y
        iny
        bne     :+
        inc     zPtr + 1
:       dex
        jmp     @loop
@done:  rts

        .segment "DATA"

BssPages:       .byte   >__BSS_SIZE__   ; ClearBss page counter

        .segment "BSS"

TitleSecs:      .res 1
TitleTicks:     .res 1
Winner:         .res 1                  ; 0 or 1 once a game is played out, $FF if it was abandoned
DemoLeft:       .res 1
.ifdef TEST_DUEL
DuelTick:       .res 1
.endif
