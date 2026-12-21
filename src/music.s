; Light Cycle C64 Remix - the music hook and a placeholder player
;
; The interface is the one the real player will have (docs/REMIX_PLAN.md,
; Soundtrack): MusicInit starts a tune and MusicPlay is called once a frame
; from the frame interrupt. Behind it for now is a small placeholder
; player with one short looping tune, there so the game is built with
; music running. A tracker's player and tunes replace both later.
;
; The tune is three tracks, one a voice, in one table under 256 bytes.
; A track is pairs of bytes: a note (0 = rest) and a length in frames,
; ending with $FF, which goes back to the track's start. Each voice has
; one fixed sound.
;
; Pitches are right on PAL and about 4% sharp on NTSC, like the engines
; (sound.s). The tempo is kept on NTSC by leaving out every sixth call.
;
; The music takes three voices, or the first two with the third left set
; up for the crash's noise, and it changes their settings. MusicStop puts
; the engine and explosion settings back.

        .include "hw.inc"
        .include "zp.inc"

        .import InitSound, SetVolume, EffectVoice
        .export MusicInit, MusicPlay, MusicStop, MusicOn

STEP            = 6                     ; frames to a sixteenth note: 125 beats a minute on PAL
GATE_EARLY      = 2                     ; frames before its end that a note is released
TRACK_END       = $FF
GATE            = $01

        .segment "CODE"

; Start tune A from its beginning on X voices: 3, or 2 to leave voice 3
; to the crash. There's only tune 0 so far, and A is ignored. Safe to call
; with the interrupt running.
MusicInit:
        dex
        stx     MusTop
        lda     #0
        sta     MusicOn
        ldx     #$18                    ; every voice silent, filter off
@clear: sta     SID,x
        dex
        bpl     @clear
        jsr     EffectVoice             ; used only when the music leaves voice 3 alone
        ldx     MusTop
@voice: ldy     SidOffset,x
        lda     VoicePulse,x
        sta     SID_V1 + 3,y
        lda     VoiceAD,x
        sta     SID_V1 + 5,y
        lda     VoiceSR,x
        sta     SID_V1 + 6,y
        lda     TrackStart,x
        sta     MusPos,x
        lda     #1                      ; the first call fetches each voice's first note
        sta     MusLeft,x
        dex
        bpl     @voice
        lda     #6
        sta     MusSkip
        lda     zVolume                 ; the clear took the volume with it
        sta     SID_VOLUME
        inc     MusicOn
        rts

; Stop the music and give the SID back to the engines and the explosion,
; at the volume it had.
MusicStop:
        lda     #0
        sta     MusicOn
        lda     zVolume
        pha
        jsr     InitSound
        pla
        jmp     SetVolume

; Once a frame, from the frame interrupt. Uses A, X and Y.
MusicPlay:
        lda     MusicOn
        beq     @rts
        lda     zIsPAL
        bne     @go
        dec     MusSkip                 ; NTSC: five calls in six
        bne     @go
        lda     #6
        sta     MusSkip
@rts:   rts
@go:    ldx     MusTop
@voice: ldy     SidOffset,x
        dec     MusLeft,x
        beq     @next
        lda     MusLeft,x
        cmp     #GATE_EARLY
        bne     @cont
        lda     VoiceWave,x             ; gate off: the release starts
        sta     SID_V1 + 4,y
@cont:  dex
        bpl     @voice
        rts

@next:  sty     MusSid
        ldy     MusPos,x
        lda     Tune,y
        cmp     #TRACK_END
        bne     @note
        ldy     TrackStart,x
        lda     Tune,y
@note:  sta     MusNote
        iny
        lda     Tune,y
        sta     MusLeft,x
        iny
        tya
        sta     MusPos,x
        ldy     MusSid
        lda     MusNote
        beq     @cont                   ; a rest: the gate is already off
        stx     MusVoice
        asl
        tax
        lda     Pitch,x
        sta     SID_V1 + 0,y
        lda     Pitch + 1,x
        sta     SID_V1 + 1,y
        ldx     MusVoice
        lda     VoiceWave,x
        ora     #GATE
        sta     SID_V1 + 4,y
        jmp     @cont

        .segment "RODATA"

SidOffset:      .byte   0, 7, 14

; The three sounds: a pulse bass, a sawtooth lead and a soft triangle.
VoiceWave:      .byte   $40, $20, $10
VoicePulse:     .byte   $08, $00, $00   ; pulse width high byte: $0800 is 50%
VoiceAD:        .byte   $08, $0A, $58
VoiceSR:        .byte   $A6, $88, $C9

; SID values for C2 to B5 on PAL: frequency * 2^24 / 985248. Entry 0 is the rest.
Pitch:
        .word   $0000, $045A, $049C, $04E2, $052D, $057B, $05CF
        .word   $0627, $0685, $06E8, $0751, $07C1, $0837, $08B4
        .word   $0938, $09C4, $0A59, $0AF7, $0B9D, $0C4E, $0D0A
        .word   $0DD0, $0EA2, $0F81, $106D, $1167, $1270, $1389
        .word   $14B2, $15ED, $173B, $189C, $1A13, $1BA0, $1D45
        .word   $1F02, $20DA, $22CE, $24E0, $2711, $2964, $2BDA
        .word   $2E76, $3139, $3426, $3740, $3A89, $3E04, $41B4

; A note's number: octave 2 to 5, semitone 0 (C) to 11 (B).
.define NOTE(octave, semitone) (1 + ((octave) - 2) * 12 + (semitone))
nC = 0
nD = 2
nE = 4
nF = 5
nG = 7
nA = 9
nB = 11

; One note: its number and its length in sixteenths.
.macro  play    note, length
        .byte   note, (length) * STEP
.endmacro

; A bar of bass: the root in eighths, jumping up an octave on the off beats.
.macro  bassbar octave, semitone
        play    NOTE(octave, semitone), 2
        play    NOTE(octave, semitone), 2
        play    NOTE((octave) + 1, semitone), 2
        play    NOTE(octave, semitone), 2
        play    NOTE(octave, semitone), 2
        play    NOTE((octave) + 1, semitone), 2
        play    NOTE(octave, semitone), 2
        play    NOTE((octave) + 1, semitone), 2
.endmacro

; The placeholder: four bars, A minor, F, C, G, about 7.7 seconds a time round.
Tune:
Bass:   bassbar 2, nA
        bassbar 2, nF
        bassbar 3, nC
        bassbar 2, nG
        .byte   TRACK_END

Lead:   play    NOTE(5, nE), 4
        play    NOTE(5, nC), 2
        play    NOTE(4, nA), 2
        play    NOTE(5, nC), 4
        play    NOTE(5, nE), 4

        play    NOTE(5, nF), 4
        play    NOTE(5, nC), 2
        play    NOTE(4, nA), 2
        play    NOTE(5, nC), 4
        play    NOTE(5, nF), 4

        play    NOTE(5, nE), 4
        play    NOTE(5, nC), 2
        play    NOTE(4, nG), 2
        play    NOTE(5, nC), 4
        play    NOTE(5, nE), 4

        play    NOTE(5, nD), 4
        play    NOTE(4, nB), 2
        play    NOTE(4, nG), 2
        play    NOTE(4, nB), 4
        play    NOTE(5, nD), 4
        .byte   TRACK_END

Pad:    play    NOTE(4, nE), 16
        play    NOTE(4, nF), 16
        play    NOTE(4, nG), 16
        play    NOTE(4, nG), 8
        play    NOTE(4, nB), 8
        .byte   TRACK_END
TuneEnd:
        .assert TuneEnd - Tune <= 256, error, "the tune's three tracks share one 256-byte table"

TrackStart:     .byte   Bass - Tune, Lead - Tune, Pad - Tune

        .segment "BSS"

MusicOn:        .res 1                  ; non-zero while a tune is playing
MusTop:         .res 1                  ; the highest voice the music has: 2, or 1
MusSkip:        .res 1                  ; NTSC: calls until the next one left out
MusPos:         .res 3                  ; each voice's place in Tune
MusLeft:        .res 3                  ; frames left of each voice's note
MusSid:         .res 1
MusNote:        .res 1
MusVoice:       .res 1
