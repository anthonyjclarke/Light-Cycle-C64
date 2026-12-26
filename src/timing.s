; Light Cycle (C64) — timing: PAL/NTSC detection, raster IRQ, frame ticks
;
; The Oric paces the game with busy-wait loops (FrameDelay, Delay), so its
; speed varies with how much it draws. The C64 version counts raster ticks
; instead: one zTick per frame (50 Hz PAL, 60 Hz NTSC). The game turns
; ticks into Oric frames with a time budget measured from the Oric code
; (RunTick in game.s).

        .include "hw.inc"
        .include "zp.inc"

        .import MusicPlay, MusicOn, ReadFire
        .export InitTiming, SetPlainIrq, SecondTicks, WaitTick, WaitTicks, Delay, KeyHit

IRQ_LINE = 251                          ; bottom border, below the 200 visible lines

        .segment "CODE"

; Detect PAL/NTSC, install the IRQ/NMI vectors and start the raster IRQ.
; Expects IRQs masked and MEM_IO_ONLY; leaves IRQs masked (caller CLIs).
InitTiming:
        ; Highest raster line, low byte: PAL $37 (311), NTSC $06 or $05.
@w0:    lda     VIC_RASTER
@w1:    cmp     VIC_RASTER
        beq     @w1
        bmi     @w0
        ldx     #0
        cmp     #$20
        bcc     :+
        inx
:       stx     zIsPAL
        lda     #0
        sta     zTick
        ; fall through

; The plain frame interrupt: one tick a frame, and the music if a tune is on. The arena
; swaps in its own pair (scroll.s) and comes back here with ArenaOff.
; Expects IRQs masked.
SetPlainIrq:
        lda     #<IrqHandler
        sta     VEC_IRQ
        lda     #>IrqHandler
        sta     VEC_IRQ + 1
        lda     #<NmiHandler
        sta     VEC_NMI
        lda     #>NmiHandler
        sta     VEC_NMI + 1

        lda     #IRQ_LINE
        sta     VIC_RASTER
        lda     VIC_CTRL1
        and     #$7F                    ; raster compare bit 8 = 0
        sta     VIC_CTRL1
        lda     #$01
        sta     VIC_IRQ_MASK            ; raster IRQ only
        sta     VIC_IRQ_FLAG
        rts

IrqHandler:
        pha
        lda     #$01
        sta     VIC_IRQ_FLAG            ; acknowledge
        inc     zTick
        lda     MusicOn
        beq     :+
        txa
        pha
        tya
        pha
        jsr     MusicPlay
        pla
        tay
        pla
        tax
:       pla
NmiHandler:                             ; RESTORE key: ignored
        rti

; A = the ticks in a second: 50 on PAL, 60 on NTSC. Preserves X, Y.
SecondTicks:
        lda     zIsPAL
        beq     :+
        lda     #50
        rts
:       lda     #60
        rts

; Wait for the next frame tick. Preserves X, Y.
WaitTick:
        lda     zTick
@wait:  cmp     zTick
        beq     @wait
        rts

; Oric Delay ($0764): about 0.15 s. Preserves Y.
Delay:
        ldx     #8
        ; fall through

; Wait X frame ticks (X = 0 waits 256). Preserves Y. Nobody reads the
; keyboard during a crash, so this notes in KeyHit that a key or fire went
; down, for the demo to act on afterwards.
WaitTicks:
        lda     #$00                    ; every column at once: any key pulls a row low
        sta     CIA1_PRA
        lda     CIA1_PRB
        eor     #$FF
        ora     KeyHit
        sta     KeyHit
        jsr     ReadFire                ; puts CIA1_PRA back
        bcc     :+
        sta     KeyHit                  ; A = 0 with fire down, so make it something else
        inc     KeyHit
:       jsr     WaitTick
        dex
        bne     WaitTicks
        rts

        .segment "BSS"

KeyHit:         .res 1                  ; not 0 once WaitTicks has seen a key or fire
