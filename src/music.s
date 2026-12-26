; Light Cycle C64 Remix - the music player
;
; MusicInit starts a tune and MusicPlay is called once a frame from the
; frame interrupt. The tunes themselves are in tunes.inc, with a note there
; on how they're written.
;
; Each voice works through a list of patterns, and a pattern is notes and
; rests with lengths and instruments. An instrument is an envelope and a
; waveform with some movement: a pulse width that sweeps, vibrato, a chord
; played as a fast arpeggio, or a drum's falling pitch. A tune can also put
; voices through the filter, which opens and closes slowly.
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

GATE            = $01
GATE_EARLY      = 2                     ; frames before its end that a note is released
VIBRATO_AFTER   = 12                    ; frames into a note before its vibrato starts
FILTER_LOW      = $18                   ; the filter's cutoff goes from here to here + 63
SID_CUTOFF      = SID + $16
SID_FILTER      = SID + $17
LOW_PASS        = $10

; What a pattern is made of. A note is 1 to 48, C2 to B5.
PATTERN_END     = 0
REST            = $7F
.define LEN(steps)      ($80 + (steps))         ; the notes from here on last this many sixteenths, 1 to 16
.define INS(number)     ($C0 + (number))        ; and are played on this instrument
; What a voice's list is made of: pattern numbers, 0 to $3F, and these.
.define UP(semitones)   ($60 + (semitones))     ; move the patterns from here on up, or down if it's negative
AGAIN           = $FF                   ; back to the start of the list

        .segment "CODE"

; Start tune A from its beginning on X voices: 3, or 2 to leave voice 3
; to the crash. Safe to call with the interrupt running.
MusicInit:
        dex
        stx     MusTop
        tay
        lda     #0
        sta     MusicOn
        ldx     #$18                    ; every voice silent, filter off
@clear: sta     SID,x
        dex
        bpl     @clear
        lda     TuneFrames,y            ; where the tune's note lengths are
        sta     MusFrames
        lda     TuneFilter,y
        sta     SID_FILTER
        beq     :+
        lda     #LOW_PASS
:       sta     MusMode
        lda     TuneVoices,y            ; its three lists' starts
        tay
        ldx     #0
@voice: lda     ListStart,y
        sta     MusStart,x
        sta     MusList,x
        lda     #<EMPTY                 ; the first call goes straight to the list
        sta     MusPat,x
        lda     #0
        sta     MusPos,x
        sta     MusUp,x
        sta     MusSweep,x
        sta     MusWave,x
        sta     MusIns,x
        lda     #1
        sta     MusLeft,x
        iny
        inx
        cpx     #3
        bne     @voice
        lda     #0
        sta     MusCut
        jsr     EffectVoice             ; used only when the music leaves voice 3 alone
        lda     #6
        sta     MusSkip
        lda     zVolume                 ; the clear took the volume with it
        ora     MusMode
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
@go:    lda     MusMode
        beq     @start
        ora     zVolume                 ; every frame, as the volume may have been set since
        sta     SID_VOLUME
        inc     MusCut                  ; the cutoff, up and down in ten seconds
        lda     MusCut
        bpl     :+
        eor     #$FF
:       lsr     a
        adc     #FILTER_LOW
        sta     SID_CUTOFF
@start: ldx     MusTop
Voice:  ldy     SidOffset,x
        dec     MusLeft,x
        bne     :+
        jmp     NextNote
:       lda     MusLeft,x
        cmp     #GATE_EARLY + 1
        lda     MusWave,x
        bcs     @wave
        and     #<~GATE                 ; the release starts
@wave:  sta     SID_V1 + 4,y

        lda     MusFall,x
        beq     @arp
        sta     MusTmp                  ; a drum: its pitch falls
        lda     MusHi,x
        sec
        sbc     MusTmp
        bcs     :+
        lda     #0
:       sta     MusHi,x
        sta     SID_V1 + 1,y
        jmp     VoiceDone

@arp:   lda     MusArp,x
        beq     @vib
        dec     MusStep,x               ; a chord: the next of its three notes
        bpl     :+
        lda     #2
        sta     MusStep,x
        lda     MusArp,x
:       clc
        adc     MusStep,x
        tay
        lda     Chords - 1,y
        clc
        adc     MusNote,x
        asl     a
        tay
        lda     Pitch + 1,y
        pha
        lda     Pitch,y
        ldy     SidOffset,x
        sta     SID_V1 + 0,y
        pla
        sta     SID_V1 + 1,y
        jmp     Sweep

@vib:   lda     MusVib,x
        beq     Sweep
        inc     MusAge,x
        lda     MusAge,x
        cmp     #VIBRATO_AFTER
        bcc     Sweep
        and     #$04                    ; four frames up, four down
        bne     @down
        clc
        lda     MusLo,x
        adc     MusVib,x
        sta     MusLo,x
        bcc     @bend
        inc     MusHi,x
        bcs     @bend
@down:  sec
        lda     MusLo,x
        sbc     MusVib,x
        sta     MusLo,x
        bcs     @bend
        dec     MusHi,x
@bend:  lda     MusLo,x
        sta     SID_V1 + 0,y
        lda     MusHi,x
        sta     SID_V1 + 1,y

; The pulse width, between $0400 and $0BF0.
Sweep:  lda     MusRate,x
        beq     VoiceDone
        clc
        adc     MusSweep,x
        sta     MusSweep,x
        bpl     :+
        eor     #$FF
:       sta     MusTmp
        asl     a
        asl     a
        asl     a
        asl     a
        sta     SID_V1 + 2,y
        lda     MusTmp
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        clc
        adc     #$04
        sta     SID_V1 + 3,y
VoiceDone:
        dex
        bmi     :+
        jmp     Voice
:       rts

; The next thing in voice X's pattern.
NextNote:
        ldy     MusPat,x
        lda     PatternLo,y
        sta     zMusic
        lda     PatternHi,y
        sta     zMusic + 1
        ldy     MusPos,x
@read:  lda     (zMusic),y
        iny
        cmp     #PATTERN_END
        beq     @list
        cmp     #$80
        bcc     @note
        cmp     #INS(0)
        bcs     @ins
        sty     MusTmp                  ; a length
        and     #$1F
        clc
        adc     MusFrames
        tay
        lda     Frames - 1,y
        sta     MusLen,x
        ldy     MusTmp
        bne     @read
@ins:   and     #$1F
        sta     MusIns,x
        bpl     @read

@list:  ldy     MusList,x               ; the pattern's done
@item:  lda     Lists,y
        iny
        cmp     #AGAIN
        bne     :+
        ldy     MusStart,x
        jmp     @item
:       cmp     #$40
        bcc     @pat
        sbc     #UP(0)
        sta     MusUp,x
        jmp     @item
@pat:   sta     MusPat,x
        tya
        sta     MusList,x
        lda     #0
        sta     MusPos,x
        beq     NextNote

@note:  sta     MusTmp
        tya
        sta     MusPos,x
        lda     MusLen,x
        sta     MusLeft,x
        lda     MusTmp
        cmp     #REST
        bne     @play
        lda     MusWave,x
        and     #<~GATE
        sta     MusWave,x
        jmp     VoiceDone

@play:  clc
        adc     MusUp,x
        sta     MusNote,x
        ldy     MusIns,x
        lda     InsArp,y
        sta     MusArp,x
        lda     InsVib,y
        sta     MusVib,x
        lda     InsRate,y
        sta     MusRate,x
        lda     InsWave,y
        sta     MusWave,x
        lda     InsAD,y
        pha
        lda     InsSR,y
        pha
        lda     #0
        sta     MusAge,x
        sta     MusStep,x
        lda     InsFall,y
        sta     MusFall,x
        beq     @pitch
        lda     InsHi,y                 ; a drum: a frame of its first sound, then the one that falls
        sta     MusHi,x
        lda     InsHitHi,y
        pha
        lda     InsHit,y
        ldy     SidOffset,x
        sta     SID_V1 + 4,y
        pla
        sta     SID_V1 + 1,y
        bne     @env
@pitch: lda     MusNote,x
        asl     a
        tay
        lda     Pitch,y
        sta     MusLo,x
        lda     Pitch + 1,y
        sta     MusHi,x
        ldy     SidOffset,x
        sta     SID_V1 + 1,y
        lda     MusLo,x
        sta     SID_V1 + 0,y
        lda     MusRate,x
        bne     :+
        lda     #$08                    ; no sweep: a square wave
        sta     SID_V1 + 3,y
:       lda     MusWave,x
        sta     SID_V1 + 4,y
@env:   pla
        sta     SID_V1 + 6,y
        pla
        sta     SID_V1 + 5,y
        jmp     VoiceDone

        .segment "HIGH"                 ; at $A000, read once the game is running

SidOffset:      .byte   0, 7, 14

; SID values for C2 to B5 on PAL: frequency * 2^24 / 985248. Notes start at 1.
Pitch:
        .word   $0000, $045A, $049C, $04E2, $052D, $057B, $05CF
        .word   $0627, $0685, $06E8, $0751, $07C1, $0837, $08B4
        .word   $0938, $09C4, $0A59, $0AF7, $0B9D, $0C4E, $0D0A
        .word   $0DD0, $0EA2, $0F81, $106D, $1167, $1270, $1389
        .word   $14B2, $15ED, $173B, $189C, $1A13, $1BA0, $1D45
        .word   $1F02, $20DA, $22CE, $24E0, $2711, $2964, $2BDA
        .word   $2E76, $3139, $3426, $3740, $3A89, $3E04, $41B4

        .include "tunes.inc"

        .segment "BSS"

MusicOn:        .res 1                  ; non-zero while a tune is playing
MusTop:         .res 1                  ; the highest voice the music has: 2, or 1
MusSkip:        .res 1                  ; NTSC: calls until the next one left out
MusFrames:      .res 1                  ; the tune's note lengths, in Frames
MusMode:        .res 1                  ; LOW_PASS if the tune uses the filter, or 0
MusCut:         .res 1                  ; where the filter's sweep has got to
MusTmp:         .res 1
; The rest are one for each voice.
MusStart:       .res 3                  ; the start of its list, and the next item in it
MusList:        .res 3
MusPat:         .res 3                  ; its pattern, and its place in that
MusPos:         .res 3
MusUp:          .res 3                  ; semitones added to its notes
MusLen:         .res 3                  ; frames to a note, and frames left of this one
MusLeft:        .res 3
MusIns:         .res 3
MusNote:        .res 3
MusWave:        .res 3
MusLo:          .res 3                  ; pitch
MusHi:          .res 3
MusFall:        .res 3                  ; the instrument's movements, 0 for none
MusArp:         .res 3
MusVib:         .res 3
MusRate:        .res 3
MusStep:        .res 3                  ; places in them
MusAge:         .res 3
MusSweep:       .res 3
