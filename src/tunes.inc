; Light Cycle C64 Remix - the tunes
;
; Part of music.s, in the RAM at $A000. Everything is in sixteenths, 16 to a
; bar. A pattern sets a length with LEN and an instrument with INS, and both
; hold until the next one. Each of a tune's three voices has a list of the
; patterns it plays, and UP moves the ones after it by semitones, so one
; bar of bass does for every chord.
;
; All three voices of a tune have to come to the same number of bars, or
; they'll drift apart when they go round again.

; The notes: C2 to B5, with s for a sharp.
.macro  octave  number, n1, n2, n3, n4, n5, n6, n7, n8, n9, n10, n11, n12
        n1      = 1 + ((number) - 2) * 12
        n2      = n1 + 1
        n3      = n1 + 2
        n4      = n1 + 3
        n5      = n1 + 4
        n6      = n1 + 5
        n7      = n1 + 6
        n8      = n1 + 7
        n9      = n1 + 8
        n10     = n1 + 9
        n11     = n1 + 10
        n12     = n1 + 11
.endmacro
        octave  2, C2, Cs2, D2, Ds2, E2, F2, Fs2, G2, Gs2, A2, As2, B2
        octave  3, C3, Cs3, D3, Ds3, E3, F3, Fs3, G3, Gs3, A3, As3, B3
        octave  4, C4, Cs4, D4, Ds4, E4, F4, Fs4, G4, Gs4, A4, As4, B4
        octave  5, C5, Cs5, D5, Ds5, E5, F5, Fs5, G5, Gs5, A5, As5, B5

; By tune: its lengths in Frames, its voices in ListStart, and what goes in
; the SID's filter register: resonance, and a bit for each voice it filters.
TuneFrames:     .byte   MenuFrames - Frames, GameFrames - Frames
TuneVoices:     .byte   0, 3
TuneFilter:     .byte   $62, $00

; Frames in 1 to 16 sixteenths. 7 frames each is 107 beats a minute, 5 is 150.
Frames:
MenuFrames:
        .repeat 16, i
        .byte   (i + 1) * 7
        .endrepeat
GameFrames:
        .repeat 16, i
        .byte   (i + 1) * 5
        .endrepeat

; ---------------------------------------------------------------------------
; The instruments. Hit and HitHi are a drum's first frame, Hi and Fall the
; pitch after that and how much it falls each frame.
BASS            = 0
KICK            = 1
SNARE           = 2
LEAD            = 3
PLUCK           = 4
MINOR           = 5
MAJOR           = 6
SOFT            = 7
RIPPLE          = 8
DEEP            = 9
SING            = 10

;                       bass kick snar lead pluk mino majo soft ripp deep sing
InsWave:        .byte   $41, $11, $81, $41, $21, $41, $41, $11, $41, $21, $41
InsAD:          .byte   $08, $06, $07, $0A, $08, $08, $08, $48, $09, $09, $2A
InsSR:          .byte   $85, $04, $05, $97, $25, $45, $45, $B9, $35, $76, $A9
InsRate:        .byte   3,   0,   0,   2,   0,   4,   4,   0,   1,   0,   1     ; pulse sweep
InsVib:         .byte   0,   0,   0,   $18, 0,   0,   0,   $10, 0,   0,   $18   ; vibrato
InsArp:         .byte   0,   0,   0,   0,   0,   1,   4,   0,   0,   0,   0     ; place in Chords + 1
InsFall:        .byte   0,   3,   1,   0,   0,   0,   0,   0,   0,   0,   0
InsHi:          .byte   0,   $16, $30, 0,   0,   0,   0,   0,   0,   0,   0
InsHit:         .byte   0,   $81, $41, 0,   0,   0,   0,   0,   0,   0,   0
InsHitHi:       .byte   0,   $38, $14, 0,   0,   0,   0,   0,   0,   0,   0

Chords:         .byte   0, 7, 3                 ; minor
                .byte   0, 7, 4                 ; major

; ---------------------------------------------------------------------------
; The menu's tune, in D minor. Written on D, moved to the other chords.

; The bass, on its own and then with drums.
MBass:  .byte   INS(DEEP), LEN(3), D2, D2, LEN(2), D2, D3, D2, D2, A2, PATTERN_END
MBeat:  .byte   LEN(1), INS(KICK), D2, INS(DEEP), LEN(2), D2, LEN(1), D2
        .byte   LEN(2), INS(SNARE), D2, INS(DEEP), D2
        .byte   LEN(1), INS(KICK), D2, INS(DEEP), D2, LEN(2), D3
        .byte   INS(SNARE), D2, LEN(1), INS(DEEP), D3, D2, PATTERN_END

; The ripple up and down a chord, twice in a bar.
MMinor: .byte   INS(RIPPLE), LEN(1), D3, A3, D4, F4, A4, F4, D4, A3
        .byte   D3, A3, D4, F4, A4, F4, D4, A3, PATTERN_END
MMajor: .byte   INS(RIPPLE), LEN(1), D3, A3, D4, Fs4, A4, Fs4, D4, A3
        .byte   D3, A3, D4, Fs4, A4, Fs4, D4, A3, PATTERN_END

; The melody, four bars at a time.
MQuiet: .byte   LEN(16), REST, REST, REST, REST, PATTERN_END
MTune1: .byte   INS(SING), LEN(8), A4, LEN(4), F4, G4
        .byte   LEN(8), F4, D5
        .byte   LEN(6), C5, LEN(2), A4, LEN(8), F4
        .byte   LEN(8), G4, LEN(4), E4, G4, PATTERN_END
MTune2: .byte   INS(SING), LEN(8), A4, LEN(4), D5, E5
        .byte   LEN(6), F5, LEN(2), D5, LEN(8), As4
        .byte   LEN(4), D5, C5, As4, G4
        .byte   A4, Cs5, LEN(8), E5, PATTERN_END
MTune3: .byte   INS(SING), LEN(4), As4, D5, LEN(8), G5
        .byte   LEN(6), F5, LEN(2), E5, LEN(8), D5
        .byte   LEN(4), F5, D5, As4, D5
        .byte   LEN(8), Cs5, E5, PATTERN_END

; ---------------------------------------------------------------------------
; The game's tune, in E minor. Written on E, moved to the other chords.

; Bass and drums on one voice: a bar, a bar that ends in a fill, and a
; lighter bar for the middle.
GBeat:  .byte   LEN(1), INS(KICK), E2, INS(BASS), E2, E3, E2
        .byte   LEN(2), INS(SNARE), E2, LEN(1), INS(BASS), E2, E3
        .byte   INS(KICK), E2, INS(BASS), E2, E2, E3
        .byte   INS(SNARE), E2, INS(BASS), E3, E2, B2, PATTERN_END
GFill:  .byte   LEN(1), INS(KICK), E2, INS(BASS), E2, E3, E2
        .byte   LEN(2), INS(SNARE), E2, INS(BASS), E2
        .byte   LEN(1), INS(KICK), E2, INS(SNARE), E2, INS(KICK), E2, INS(BASS), E2
        .byte   INS(SNARE), E2, E2, E2, E2, PATTERN_END
GLight: .byte   LEN(1), INS(KICK), E2, LEN(3), INS(BASS), E2, LEN(2), E2, E3
        .byte   LEN(1), INS(KICK), E2, LEN(3), INS(BASS), E2, LEN(2), E2, E3, PATTERN_END

; The main tune: three bars, then two ways to end it.
GTuneA: .byte   INS(LEAD), LEN(3), E5, D5, LEN(4), B4, LEN(2), G4, A4, B4
        .byte   LEN(3), C5, B4, LEN(6), G4, LEN(2), E4, G4
        .byte   LEN(3), D5, B4, LEN(4), G4, LEN(2), A4, B4, D5, PATTERN_END
GEndA1: .byte   LEN(6), A4, LEN(2), Fs4, A4, LEN(6), D5, PATTERN_END
GEndA2: .byte   LEN(3), Fs5, E5, LEN(4), D5, LEN(2), A4, LEN(4), D5, PATTERN_END
; The second tune, the same way.
GTuneB: .byte   INS(LEAD), LEN(4), C5, E5, LEN(6), A5, LEN(2), G5
        .byte   LEN(3), G5, E5, LEN(4), C5, LEN(2), D5, LEN(4), E5
        .byte   Fs5, D5, A4, D5, PATTERN_END
GEndB1: .byte   LEN(8), E5, LEN(4), B4, D5, PATTERN_END
GEndB2: .byte   LEN(6), Ds5, LEN(2), B4, Ds5, LEN(6), Fs5, PATTERN_END
; The middle: a bar of runs, neither major nor minor.
GRun:   .byte   INS(PLUCK), LEN(1), E4, B4, E5, B4, Fs5, E5, B4, E5
        .byte   E4, B4, E5, B4, Fs5, E5, B4, E5, PATTERN_END

; Voice 3, which plays when there are no effects: chords in rhythm, then a
; slow tune under the runs.
GMinor: .byte   INS(MINOR), LEN(3), E3, E3, LEN(2), E3, REST, LEN(3), E3, E3, PATTERN_END
GMajor: .byte   INS(MAJOR), LEN(3), E3, E3, LEN(2), E3, REST, LEN(3), E3, E3, PATTERN_END
GSlow:  .byte   INS(SOFT), LEN(16), B4, LEN(8), G4, Fs4, LEN(16), E4, LEN(8), Fs4, A4, PATTERN_END

; ---------------------------------------------------------------------------
; Every pattern, and its number for the lists.
.define PATTERNS MBass, MBeat, MMinor, MMajor, MQuiet, MTune1, MTune2, MTune3
.define PATTERNS2 GBeat, GFill, GLight, GTuneA, GEndA1, GEndA2, GTuneB, GEndB1, GEndB2, GRun, GMinor, GMajor, GSlow
PatternLo:      .lobytes PATTERNS
                .lobytes PATTERNS2
                .byte   <Empty
PatternHi:      .hibytes PATTERNS
                .hibytes PATTERNS2
                .byte   >Empty
Empty:          .byte   PATTERN_END
.enum
        pMBass
        pMBeat
        pMMinor
        pMMajor
        pMQuiet
        pMTune1
        pMTune2
        pMTune3
        pGBeat
        pGFill
        pGLight
        pGTuneA
        pGEndA1
        pGEndA2
        pGTuneB
        pGEndB1
        pGEndB2
        pGRun
        pGMinor
        pGMajor
        pGSlow
        EMPTY
.endenum

ListStart:      .byte   Menu1 - Lists, Menu2 - Lists, Menu3 - Lists
                .byte   Game1 - Lists, Game2 - Lists, Game3 - Lists

Lists:
; The menu's: 24 bars, 54 seconds. The chords are Dm Bb F C, Dm Bb Gm A and
; Gm Dm Bb A.
Menu1:  .byte   UP(0), pMBass, UP(8), pMBass, UP(3), pMBass, UP(-2), pMBass
        .byte   UP(0), pMBeat, UP(8), pMBeat, UP(3), pMBeat, UP(-2), pMBeat
        .byte   UP(0), pMBeat, UP(8), pMBeat, UP(5), pMBeat, UP(7), pMBeat
        .byte   UP(0), pMBeat, UP(8), pMBeat, UP(3), pMBeat, UP(-2), pMBeat
        .byte   UP(5), pMBeat, UP(0), pMBeat, UP(8), pMBeat, UP(7), pMBeat
        .byte   UP(0), pMBeat, UP(8), pMBeat, UP(5), pMBeat, UP(7), pMBeat, AGAIN
Menu2:
        .repeat 2
        .byte   UP(0), pMMinor, UP(-4), pMMajor
        .byte   UP(3), pMMajor, UP(-2), pMMajor
        .endrepeat
        .byte   UP(0), pMMinor, UP(-4), pMMajor
        .byte   UP(5), pMMinor, UP(7), pMMajor
        .byte   UP(0), pMMinor, UP(-4), pMMajor
        .byte   UP(3), pMMajor, UP(-2), pMMajor
        .byte   UP(5), pMMinor, UP(0), pMMinor
        .byte   UP(-4), pMMajor, UP(7), pMMajor
        .byte   UP(0), pMMinor, UP(-4), pMMajor
        .byte   UP(5), pMMinor, UP(7), pMMajor, AGAIN
Menu3:  .byte   pMQuiet, pMTune1, pMTune2, pMTune1, pMTune3, pMTune2, AGAIN

; The game's: 32 bars, 51 seconds. The chords are Em C G D for the main tune,
; Am C D Em then Am C D B for the second, and Em Em C D for the middle.
Game1:
        .repeat 2, i
        .byte   UP(0), pGBeat, UP(-4), pGBeat, UP(3), pGBeat, UP(-2), pGBeat
        .byte   UP(0), pGBeat, UP(-4), pGBeat, UP(3), pGBeat, UP(-2), pGFill
        .if i = 0
        .byte   UP(5), pGBeat, UP(-4), pGBeat, UP(-2), pGBeat, UP(0), pGBeat
        .byte   UP(5), pGBeat, UP(-4), pGBeat, UP(-2), pGBeat, UP(7), pGFill
        .endif
        .endrepeat
        .byte   UP(0), pGLight, pGLight, UP(-4), pGLight, UP(-2), pGLight
        .byte   UP(0), pGLight, pGLight, UP(-4), pGLight, UP(-2), pGFill, AGAIN
Game2:  .byte   UP(0), pGTuneA, pGEndA1, pGTuneA, pGEndA2
        .byte   pGTuneB, pGEndB1, pGTuneB, pGEndB2
        .byte   pGTuneA, pGEndA1, pGTuneA, pGEndA2
        .repeat 2
        .byte   UP(0), pGRun, pGRun, UP(-4), pGRun, UP(-2), pGRun
        .endrepeat
        .byte   AGAIN
Game3:
        .repeat 2, i
        .byte   UP(0), pGMinor, UP(-4), pGMajor, UP(3), pGMajor, UP(-2), pGMajor
        .byte   UP(0), pGMinor, UP(-4), pGMajor, UP(3), pGMajor, UP(-2), pGMajor
        .if i = 0
        .byte   UP(5), pGMinor, UP(-4), pGMajor, UP(-2), pGMajor, UP(0), pGMinor
        .byte   UP(5), pGMinor, UP(-4), pGMajor, UP(-2), pGMajor, UP(7), pGMajor
        .endif
        .endrepeat
        .byte   UP(0), pGSlow, pGSlow, AGAIN
ListsEnd:
        .assert * - Lists <= 256, error, "the voices' lists share one 256-byte table"
