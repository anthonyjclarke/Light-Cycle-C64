; Light Cycle C64 Remix — rounds and the game loop
;
; Oric RoundStart ($1755), GameLoop ($177A), EngineSound ($0974) and the
; crash path (Crash, $0ED9), re-hosted on a fixed 50/60 Hz tick.
;
; Timing. The Oric ran GameLoop flat out, padded by FrameDelay, and until
; 0.9.0 the remix reproduced its frame rate from costs measured on the Oric
; code. Now the pace is the remix's own. A frame of the Oric's game loop
; has a cost in microseconds, each C64 tick adds the tick's length to
; zBudget, and frames run until the budget is spent. A cycle moves 2
; pixels every second frame, or every frame when it boosts, so a cost of C
; gives tick / C pixels a tick. The cost comes from the round's level, which
; goes up a round at a time to a top speed. A boosting cycle adds half the
; cost again to the frame, as the Oric's longer boosting frame did: boost
; is 1.33x, and it slows the other cycle a little.
;
; Players. zAI picks who the computer drives: bit 0 = P1, bit 1 = P2. The
; Oric's one-player game is zAI = 2; demo mode is zAI = 3.

        .include "hw.inc"
        .include "zp.inc"

        .import RadarClear
        .import ClearMap, ArenaOn, ArenaHide, ViewUpdate, ViewSnap
        .importzp zArenaOn
        .import DrawHud, HudRound, TickTime, AwardOpponent
        .import DrawBorder, SetArenaColours, DrawArena, RandomStarts
        .import FillBoost
        .import MovePlayer, BonusBlocks, SetBonusWait, Explosion
        .import TrailShow, BikeShapes
        .import PickupReset, PickupFrame, PickupGlow
        .import BouncerReset, BouncerFrame, BouncerGlow
        .import WaitTick, WaitTicks
        .import EnginesOn, EngineTone, ExplosionSfx, StartSweep
        .export SetupFrameCost, RoundStart, RunTick, Crash

; The pace for each level, in pixels a second on PAL (NTSC comes out the
; same), quicker by PACE_STEP a level and a level a round up to the last.
; The menu's SLOW, NORMAL and FAST start a game at levels 0, 2 and 4.
PACE_FIRST      = 70
PACE_STEP       = 15
LEVELS          = 7
; A frame's cost for a pace: a frame is a pixel and PAL has 50 ticks a second.
.define COST(pace) (19950 * 50 / (pace))
; One C64 frame in microseconds: 19656 cycles at 985248 Hz (PAL),
; 17095 at 1022727 Hz (NTSC).
TICK_PAL        = 19950
TICK_NTSC       = 16716
MAX_FRAMES      = 6                     ; per tick: guards against a runaway budget


        .segment "CODE"

; A new game starts at level A.
SetupFrameCost:
        sta     Level
        rts

; Oric RoundStart: a fresh arena and the engines' rising sweep. The arena
; is built in the map while it's blacked out, then shown. The pane is drawn
; whole for a game's first round and left up between rounds: every value
; in it is already kept current as it changes.
RoundStart:
        jsr     ArenaHide
        jsr     RandomStarts
        jsr     ClearMap
        jsr     RadarClear
        jsr     SetArenaColours
        jsr     DrawBorder
        jsr     DrawArena
        lda     zArenaOn
        bne     :+
        jsr     DrawHud
:       jsr     HudRound
        jsr     FillBoost
        jsr     PickupReset
        jsr     BouncerReset
        jsr     ArenaOn
        ldx     Level                   ; the round's pace, and the next round's level
        lda     CostLo,x
        sta     zFrameBase
        lda     CostHi,x
        sta     zFrameBase + 1
        lsr     a
        sta     BoostCost + 1           ; a boosting cycle adds half the cost again
        lda     zFrameBase
        ror     a
        sta     BoostCost
        jsr     SetBonusWait            ; and how long it waits between bonus blocks
        cpx     #LEVELS - 1
        bcs     :+
        inc     Level
:       lda     #$00
        sta     zCrashed
        sta     zBudget
        sta     zBudget + 1
        lda     zVolume
        beq     :+
        jsr     StartSweep              ; ~2.6 s; leaves the engines on
        jmp     :++
:       jsr     EnginesOn
:       lda     #$01                    ; engines are at normal pitch
        sta     zLastSlowP1
        sta     zLastSlowP2
        rts

; One C64 tick: wait for the frame, then run Oric frames for the tick's
; worth of Oric time. Returns with zCrashed set if a cycle crashed.
RunTick:
        jsr     WaitTick
        jsr     TrailShow               ; the sprites have just moved: the trail follows them
        jsr     BikeShapes              ; and a bike that turned gets its new picture
        jsr     PickupGlow
        jsr     BouncerGlow
        .ifdef CHECK_LATE               ; build with -D CHECK_LATE: the border turns red for
        lda     zTick                   ; the rest of the round if a tick's work overruns
        sta     LateTick
        .endif
        ldx     zIsPAL
        lda     zBudget
        clc
        adc     TickLo,x
        sta     zBudget
        lda     zBudget + 1
        adc     TickHi,x
        sta     zBudget + 1
        lda     #MAX_FRAMES
        sta     zTmp2
@frame: lda     zBudget + 1
        bmi     @done                   ; budget <= 0: this tick is spent
        ora     zBudget
        beq     @done
        jsr     OricFrame
        lda     zCrashed
        bne     @done
        ; budget -= base + BOOST_COST per boosting cycle
        lda     zFrameBase
        sta     zFrameCost
        lda     zFrameBase + 1
        sta     zFrameCost + 1
        ldx     #1
@boost: lda     zSlowP1,x
        bne     :+
        lda     zFrameCost
        clc
        adc     BoostCost
        sta     zFrameCost
        lda     zFrameCost + 1
        adc     BoostCost + 1
        sta     zFrameCost + 1
:       dex
        bpl     @boost
        lda     zBudget
        sec
        sbc     zFrameCost
        sta     zBudget
        lda     zBudget + 1
        sbc     zFrameCost + 1
        sta     zBudget + 1
        dec     zTmp2
        bne     @frame
        lda     #$00                    ; too far behind: drop the backlog
        sta     zBudget
        sta     zBudget + 1
@done:  jsr     ViewUpdate              ; the view follows, once a tick
        .ifdef CHECK_LATE
        lda     zTick
        cmp     LateTick
        beq     :+
        lda     #COL_RED
        sta     VIC_BORDER
        inc     LateCount               ; shown as two raw screen codes in the pane's last row
        lda     LateCount
        sta     TEXT_SCREEN + 23 * 40
        lda     zCrashed
        sta     TEXT_SCREEN + 23 * 40 + 2
:       .endif
        rts

; Oric GameLoop, one frame (without its FrameDelay).
OricFrame:
        lda     #$00
        sta     zPlayer
        lda     zP1X
        sta     zX
        lda     zP1Y
        sta     zY
        lda     zP1Dir
        sta     zDir
        lda     zP2X                    ; C64: P1's target is P2 (demo mode)
        sta     zOppX
        lda     zP2Y
        sta     zOppY
        jsr     MovePlayer
        lda     zCrashed
        bne     @crash
        lda     zY
        sta     zP1Y
        lda     zX
        sta     zP1X
        lda     zDir
        sta     zP1Dir
        lda     #$01
        sta     zPlayer
        lda     zP2X
        sta     zX
        lda     zP2Y
        sta     zY
        lda     zP2Dir
        sta     zDir
        lda     zP1X                    ; P2's target is P1, as on the Oric
        sta     zOppX
        lda     zP1Y
        sta     zOppY
        jsr     MovePlayer
        lda     zCrashed
        bne     @crash
        lda     zY
        sta     zP2Y
        lda     zX
        sta     zP2X
        lda     zDir
        sta     zP2Dir
        inc     zFrame
        jsr     BouncerFrame
        lda     zCrashed
        bne     @crash
        jsr     BonusBlocks
        jsr     PickupFrame
        jsr     TickTime
        jmp     EngineSound
@crash: rts

; Oric EngineSound: retune an engine when its boost state changes.
EngineSound:
        lda     zSlowP1
        cmp     zLastSlowP1
        beq     :+
        sta     zLastSlowP1
        ldx     #0
        jsr     EngineTone
:       lda     zSlowP2
        cmp     zLastSlowP2
        beq     :+
        sta     zLastSlowP2
        ldx     #1
        jsr     EngineTone
:       rts

; Oric Crash: the explosion at the crashed cycle's position (zX, zY), the
; opponent scores TIME + 200, the crashed player loses a life, then the
; short pause (10 x FrameDelay on the Oric: 0.01-0.12 s by speed; zSpeed
; frames here). Returns Z = 1 if that was the crashed player's last life.
Crash:
        jsr     TrailShow
        jsr     PickupReset             ; the shards want their sprites
        jsr     BouncerReset
        ldy     zPlayer                 ; the view is on player 1: cut to player 2's crash
        beq     :+
        jsr     ViewSnap
:       lda     zPlayer                 ; the burst is in the crashed cycle's colour
        clc
        adc     #BLOCK_P1
        sta     zPlotState
        jsr     ExplosionSfx
        jsr     Explosion
        jsr     AwardOpponent
        php
        ldx     zSpeed
        jsr     WaitTicks
        plp
        rts

        .segment "RODATA"

CostLo: .repeat LEVELS, level
        .byte   <COST(PACE_FIRST + level * PACE_STEP)
        .endrepeat
CostHi: .repeat LEVELS, level
        .byte   >COST(PACE_FIRST + level * PACE_STEP)
        .endrepeat
TickLo:         .byte   <TICK_NTSC, <TICK_PAL       ; indexed by zIsPAL
TickHi:         .byte   >TICK_NTSC, >TICK_PAL

        .segment "BSS"
Level:          .res 1                  ; 0 to LEVELS - 1: the pace of the next round
BoostCost:      .res 2

        .ifdef CHECK_LATE
LateTick:       .res 1
LateCount:      .res 1
        .endif
