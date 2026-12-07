; King's Knight (USA): improvement patch.
;
; The game moves from its CNROM board to MMC3, which gives it room. tools/build.py lays the ROM
; out before this file is assembled:
;
;   PRG banks 0-3 (8 KB each)   new, empty
;   PRG banks 4-7               the original 32 KB of program, in order
;   CHR                         the original 32 KB of graphics
;
; MMC3 keeps the last two PRG banks at $C000-$FFFF. Banks 4 and 5 sit at $8000 and $A000, so the
; original program is where it always was. New code lives in bank 0 and is switched in at $8000
; in place of bank 4. That leaves $A000-$FFFF in reach of new code: the NMI handler, the screen
; and sound routines and all the data. The NMI handler never touches $8000-$9FFF, so it does not
; care which bank is there.
;
; The only room that is always in reach is the 159 unused bytes at $FF5B. They hold the code that
; switches banks and the entry points that original code calls.
;
; What it does:
;  - Reaching stage 5 with a dead hero or a missing element opens the hero screen, where heroes can
;    be picked for a replay. Pressing Start with nobody picked carries on into stage 5.
;  - The hero screen and the end-of-stage screen show element letters instead of asterisks, and the
;    hero screen carries hints.
;  - A replay starts with everything the hero has earned. A new game starts from nothing.

norom

; A place in the original program.
macro at(addr)
    org <addr>-$8000+$8010
    base <addr>
endmacro

; A place in new PRG bank <bank>, which runs at $8000.
macro new(bank, addr)
    org <bank>*$2000+<addr>-$8000+$10
    base <addr>
endmacro

!MMC3_SELECT  = $8000   ; which bank register the next write to MMC3_DATA sets
!MMC3_DATA    = $8001
!MMC3_MIRROR  = $A000
!MMC3_RAM     = $A001
!MMC3_IRQ_OFF = $E000

!BANK_GAME = 4          ; the original program's $8000-$9FFF
!BANK_NEW  = 0

; The game's font.
'A' = $7C : 'B' = $7D : 'C' = $7E : 'D' = $7F : 'E' = $80 : 'F' = $81 : 'G' = $82
'H' = $83 : 'I' = $84 : 'J' = $85 : 'K' = $86 : 'L' = $87 : 'M' = $88 : 'N' = $89
'O' = $8A : 'P' = $8B : 'Q' = $8C : 'R' = $8D : 'S' = $8E : 'T' = $8F : 'U' = $90
'V' = $91 : 'W' = $92 : 'X' = $93 : 'Y' = $94 : 'Z' = $95 : ''' = $96 : ' ' = $99

!flags     = $5F        ; one byte per hero: play this hero's stage (2 = new game, 1 = replay)
!stage     = $A0
!records   = $05EA      ; 7 bytes per hero: dead, life, weapon, shield, speed, jump, elements
!elements  = !records+6
!textpos   = $02        ; scratch

!PPUCTRL   = $2000
!PPUDATA   = $2007

!party_screen = $8964
!hero_screen  = $87BB
!blink_reset  = $8A5B
!load_hero    = $9531
!clear_list   = $B2BF
!free_point   = $B2BB
!ppu_address  = $B10D   ; X = column, Y = row
!ppu_restore  = $BB22
!after_init   = $B1E9
!reset        = $8E52

; ---------------------------------------------------------------------------------------------
; The header: mapper 4 (MMC3), 64 KB of PRG. The game's mirroring is set by init_mapper.
org $04 : db $04
org $06 : db $40

; ---------------------------------------------------------------------------------------------
; The attract demo sets most of its hero's stats itself, after the stage is set up. A flag left
; over from the hero screen can load a real hero there, so it must clear jump as well. Rearranging
; the set-up makes room.
%at($804B)
    ldy.b #$00
    sty.b $E0
    sty.b $9E
    ldx.b #$03
assert pc() == $8053

; New game: mark every hero's stage with 2, so stage start can tell it from a replay.
%at($86CF)
    ldx.b #$02

; Reaching stage 5.
%at($8C18)
    jsr check_party

; Start on the hero screen: go on whether or not anyone is alive, since a dead hero can now be
; replayed. If nobody was picked and nobody is alive, stage 5 has no party and goes to the title,
; as it did. Frees the 20 bytes after the jump.
%at($8851)
    jmp $86D9
fresh_hero:                     ; the original start of a stage, moved here
    lda.b #$00
    tay
    jsr !clear_list
    ldy.b !stage
    ldx.w !free_point,y
    inc.b $00,x
    rts
assert pc() <= $8868

; Hero screen: add the text once the heroes are drawn.
%at($87E3)
    jsr draw_hints

; Elements as letters, found ones only, in place of asterisks.
%at($8A0C)
    ldx.b #'A'
    lda.b $9F
    sta.b $00
.next:
    txa
    lsr.b $00
    bcs +
    lda.b #' '
+   sta.w !PPUDATA
    bit.w !PPUDATA              ; steps over the blank between letters
    inx
    cpx.b #'D'+1
    bne .next
    rts
assert pc() <= $8A25

; Stage start.
%at($B1D1)
    ldx.b !stage                ; was LDA: the same test, with the hero in X
    cpx.b #$04
    bcs .done
    lda.b !flags,x
    cmp.b #$01
    beq .replay
    jsr fresh_hero
    bne .life
.replay:
    jsr !load_hero
.life:
    lda.b #$0C
    sta.b $9A
.done:
assert pc() == !after_init

; Graphics banks. CNROM switched all 8 KB at once with a write to ROM. On MMC3 that write would
; land in a mapper register, so it becomes a call that sets all six of MMC3's graphics registers.
; This is the game's only bank switch.
%at($B33A)
    jsr chr_bank                ; was LDA $B346,Y : STA $B346,Y
    nop #3

; ---------------------------------------------------------------------------------------------
; Always in reach.
%at($FF5B)

; Power-on and Reset. MMC3 only promises the last bank at $E000 until it has been set up.
start:
    sei
    jsr bank_new
    jsr init_mapper
    jsr bank_game
    jmp !reset

; Put the original program, or the new bank, at $8000. A, X, Y and carry are kept.
bank_game:
    pha
    lda.b #!BANK_GAME
    bne bank_set
bank_new:
    pha
    lda.b #!BANK_NEW
bank_set:
    pha
    lda.b #$06
    sta.w !MMC3_SELECT
    pla
    sta.w !MMC3_DATA
    pla
    rts

; Show graphics bank Y (0-3), 8 KB as CNROM had it. MMC3 counts in 1 KB pages: registers 0 and 1
; each take a 2 KB pair, and 2 to 5 take 1 KB each. Y is kept.
chr_bank:
    tya
    asl a
    asl a
    asl a
    ora.b #$07                  ; the bank's last page, for register 5
    ldx.b #$05
-   stx.w !MMC3_SELECT
    sta.w !MMC3_DATA
    cpx.b #$03                  ; carry set for registers 3-5: step back one page, else two
    sbc.b #$01
    dex
    bpl -
    rts

; Replaces the call to the party screen as stage 5 is reached.
check_party:
    jsr bank_new
    jsr party_ready
    jsr bank_game
    bcs +
    jmp !party_screen
+   jmp !hero_screen

; Runs on every visit to the hero screen, once the heroes are drawn.
draw_hints:
    jsr bank_new
    jsr write_hints
    jsr bank_game
    jmp !blink_reset

print "free bytes left at $FF5B: ", dec($FFFA-pc())
assert pc() <= $FFFA

%at($FFFC)
    dw start

; ---------------------------------------------------------------------------------------------
; The new bank.
%new(!BANK_NEW, $8000)

; Called with only this bank and the last one in place.
init_mapper:
    lda.b #$07                  ; $A000-$BFFF: the original program's second quarter
    sta.w !MMC3_SELECT
    lda.b #!BANK_GAME+1
    sta.w !MMC3_DATA
    lda.b #$01                  ; horizontal mirroring, as the CNROM board was wired
    sta.w !MMC3_MIRROR
    lda.b #$80                  ; cartridge RAM on
    sta.w !MMC3_RAM
    sta.w !MMC3_IRQ_OFF         ; the scanline counter is not used
    ldy.b #$00
    jmp chr_bank

; Carry clear to go on into stage 5: everyone is alive with every element, or the player has just
; pressed Start on the hero screen with nobody picked. Carry set to show the hero screen.
party_ready:
    lda.b !flags
    ora.b !flags+1
    ora.b !flags+2
    ora.b !flags+3
    beq .go
    ldx.b #21
    lda.b #$0F
.hero:
    and.w !elements,x
    ldy.w !records,x
    bne .warn
    dex #7
    bpl .hero
    cmp.b #$0F
    beq .go
.warn:
    sec
    rts
.go:
    clc
    rts

write_hints:
    lda.b #$00
    sta.w !PPUCTRL              ; NMI off while writing to the screen
    sta.b !textpos
.next:
    ldy.b !textpos
    inc.b !textpos
    lda.w hints,y
    beq .done
    cmp.b #$A0
    bcc .put
    and.b #$1F
    tay
    ldx.b #$04
    jsr !ppu_address            ; returns with carry clear
    bcc .next
.put:
    sta.w !PPUDATA
    bne .next
.done:
    jmp !ppu_restore

macro row(n)
    db $A0+<n>
endmacro

hints:
    %row(1)  : db "ALL NEED A B C D"
    %row(3)  : db "B IS IN THE CAVE"
    %row(27) : db "TOBY'S D VIA ORB IN ARROWS"
    %row(28) : db "A REPLAY START GO"
    db $00

print "bytes used in the new bank: ", dec(pc()-$8000)
assert pc() <= $A000
