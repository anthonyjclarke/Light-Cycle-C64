; Light Cycle C64 Remix — the hi-score table on disk
;
; The table is a sequential file, LC SCORES, on the drive the game loaded
; from, or drive 8 if it didn't come from one. The file is a version byte,
; the table's 128 bytes and a checksum, and one that doesn't add up is
; ignored.
;
; The game runs with the KERNAL banked out, so DiskOn banks it in for the
; transfer and DiskOff puts things back. In between, the frame interrupt is
; off, because the KERNAL turns interrupts on for itself and its handler
; wouldn't know what to do with the VIC's. So there are no ticks, and the
; music is silent. The game's zero page runs a little way into the part the
; KERNAL uses, so those bytes are kept and put back.

        .include "hw.inc"
        .include "zp.inc"

        .import SetPlainIrq, NmiHandler, HiTable, __ZEROPAGE_SIZE__
        .export LoadScores, SaveScores, DiskDevice

READST          = $FFB7
SETLFS          = $FFBA
SETNAM          = $FFBD
OPEN            = $FFC0
CLOSE           = $FFC3
CHKIN           = $FFC6
CHKOUT          = $FFC9
CLRCHN          = $FFCC
CHRIN           = $FFCF
CHROUT          = $FFD2

K_NMI           = $0318                 ; the KERNAL's NMI vector
K_STATUS        = $90                   ; the first of its zero page that matters here
K_SENDING       = $94                   ; a character is waiting to be sent
K_FILES         = $98                   ; how many files are open
K_INPUT         = $99                   ; the default input and output devices
K_OUTPUT        = $9A
K_MESSAGES      = $9D

DATA_FILE       = 2
COMMAND_FILE    = 15
TABLE_SIZE      = 128
VERSION         = 1
KEEP            = 16                    ; zero page kept, from $90

        .assert __ZEROPAGE_SIZE__ <= K_STATUS + KEEP - 2, lderror, "the game's zero page runs past what DiskOn keeps"

        .segment "CODE"

; Read the table from disk over the one in memory. If there's no drive, no
; disk, no file or a bad file, the one in memory stays.
LoadScores:
        jsr     DiskOn
        lda     #0                      ; the command channel, with no command
        jsr     OpenCommand
        bcs     @done
        lda     #NAME_LEN + 4
        ldx     #<ReadName
        ldy     #>ReadName
        jsr     OpenData
        bcs     @done
        jsr     DiskStatus
        bne     @done
        ldx     #DATA_FILE
        jsr     CHKIN
        bcs     @done
        jsr     CHRIN
        sta     DiskSum
        cmp     #VERSION
        bne     @done
        ldy     #0
@read:  jsr     CHRIN                   ; keeps Y
        sta     DiskBuf,y
        jsr     AddSum
        iny
        cpy     #TABLE_SIZE
        bne     @read
        jsr     CHRIN
        cmp     DiskSum
        bne     @done
        ldy     #TABLE_SIZE - 1
@take:  lda     DiskBuf,y
        sta     HiTable,y
        dey
        bpl     @take
@done:  jmp     DiskOff

; Write the table to disk in place of the file that's there. Returns carry
; set if it didn't work.
SaveScores:
        jsr     DiskOn
        lda     #NAME_LEN + 3
        jsr     OpenCommand             ; scratch the old file
        bcs     @fail
        lda     #NAME_LEN + 4
        ldx     #<WriteName
        ldy     #>WriteName
        jsr     OpenData
        bcs     @fail
        jsr     DiskStatus              ; no disk, or it's write-protected
        bne     @fail
        ldx     #DATA_FILE
        jsr     CHKOUT
        bcs     @fail
        lda     #VERSION
        sta     DiskSum
        jsr     CHROUT
        ldy     #0
@write: lda     HiTable,y
        jsr     AddSum
        jsr     CHROUT                  ; keeps Y
        iny
        cpy     #TABLE_SIZE
        bne     @write
        lda     DiskSum
        jsr     CHROUT
        jsr     CLRCHN
        lda     #DATA_FILE              ; closing it is what finishes the file
        jsr     CLOSE
        jsr     DiskStatus
        bne     @fail
        jsr     DiskOff
        clc
        rts
@fail:  jsr     DiskOff
        sec
        rts

; A into the checksum: rotate, then add. Keeps A and Y.
AddSum:
        pha
        asl     DiskSum
        adc     DiskSum
        sta     DiskSum
        pla
        rts

; Open the command channel, sending the first A characters of Scratch.
OpenCommand:
        ldx     #<Scratch
        ldy     #>Scratch
        jsr     SETNAM
        lda     #COMMAND_FILE
        tay
        bne     OpenOn

; Open the data file by the A-character name at X, Y.
OpenData:
        jsr     SETNAM
        lda     #DATA_FILE
        tay
OpenOn: ldx     DiskDevice
        jsr     SETLFS
        jmp     OPEN

; Read the drive's message. Returns Z set if it was 00, OK.
DiskStatus:
        ldx     #COMMAND_FILE
        jsr     CHKIN
        bcs     @bad
        jsr     CHRIN
        sta     DiskCode
        jsr     CHRIN
        ora     DiskCode
        sta     DiskCode                ; '0' only if both digits are
@rest:  jsr     READST                  ; to the end, which also stops the light flashing
        bne     @end
        jsr     CHRIN
        jmp     @rest
@end:   jsr     CLRCHN
        lda     DiskCode
        cmp     #'0'
        rts
@bad:   lda     #1
        rts

; The KERNAL in, and the few of its variables it needs set.
DiskOn:
        sei
        ldx     #KEEP - 1
@keep:  lda     K_STATUS,x
        sta     Kept,x
        dex
        bpl     @keep
        lda     #0
        sta     VIC_IRQ_MASK
        sta     SID_VOLUME
        sta     K_STATUS
        sta     K_FILES
        sta     K_INPUT
        sta     K_MESSAGES
        sta     K_SENDING
        lda     #$01
        sta     VIC_IRQ_FLAG
        lda     #3
        sta     K_OUTPUT
        lda     #<NmiHandler            ; RESTORE still does nothing
        sta     K_NMI
        lda     #>NmiHandler
        sta     K_NMI + 1
        lda     #MEM_KERNAL
        sta     CPU_PORT
        rts

; Close whatever's open, then the game's own set-up back.
DiskOff:
        jsr     CLRCHN
        lda     #DATA_FILE
        jsr     CLOSE
        lda     #COMMAND_FILE
        jsr     CLOSE
        sei
        lda     #MEM_IO_ONLY
        sta     CPU_PORT
        ldx     #KEEP - 1
@back:  lda     Kept,x
        sta     K_STATUS,x
        dex
        bpl     @back
        jsr     SetPlainIrq
        lda     zVolume
        sta     SID_VOLUME
        cli
        rts

        .segment "RODATA"

Scratch:        .byte   "S0:LC SCORES"
NAME_LEN        = * - Scratch - 3
ReadName:       .byte   "LC SCORES,S,R"
WriteName:      .byte   "LC SCORES,S,W"

        .segment "BSS"

DiskSum:        .res 1
DiskCode:       .res 1
Kept:           .res KEEP
DiskBuf:        .res TABLE_SIZE         ; the table on its way in

        .segment "HISCORE"              ; not cleared at the start, unlike the BSS

DiskDevice:     .res 1                  ; Start sets it before the KERNAL's variables go
