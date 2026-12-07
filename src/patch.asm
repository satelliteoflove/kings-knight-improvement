; King's Knight (USA): improvement patch.
;
; The game moves from its CNROM board to MMC3, which gives it room. tools/build.py lays the ROM
; out before this file is assembled:
;
;   PRG banks 0-3 (8 KB each)   new, empty
;   PRG banks 4-7               the original 32 KB of program, in order
;   CHR banks 0-3 (8 KB each)   the original graphics
;   CHR banks 4-7               new; the first holds a copy of the font in another color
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

; New variables. The game sets its stack pointer to $3F and never touches $0140-$01F9
; (checked by watching that range through the test runs), so they live there. Like the rest of
; RAM they are cleared on power-on and kept through Reset.
!menu_layout = $0160    ; which menu is up: 0 with CONTINUE, 1 without, 2 the erase question
!menu_pick   = $0161    ; the entry the cursor is on
!howto_page  = $0165    ; the instruction page showing
!save_state  = $0162    ; 0 not looked at since power-on, 1 working, 2 no save RAM on the board
!wins        = $0163    ; times the game has been beaten
!sum         = $0164    ; scratch for the save's checksum

; The battery save: two copies of the same 35 bytes, so that a write cut short by power-off
; spoils one copy at most.
!SAVE        = $6000
!SAVE_COPY2  = $40      ; offset of the second copy
!SAVE_SIZE   = 35       ; 4 signature, lock, wins, 28 of records, checksum

; The game's font.
'A' = $7C : 'B' = $7D : 'C' = $7E : 'D' = $7F : 'E' = $80 : 'F' = $81 : 'G' = $82
'H' = $83 : 'I' = $84 : 'J' = $85 : 'K' = $86 : 'L' = $87 : 'M' = $88 : 'N' = $89
'O' = $8A : 'P' = $8B : 'Q' = $8C : 'R' = $8D : 'S' = $8E : 'T' = $8F : 'U' = $90
'V' = $91 : 'W' = $92 : 'X' = $93 : 'Y' = $94 : 'Z' = $95 : ''' = $96 : ' ' = $99
'0' = $72 : '1' = $73 : '2' = $74 : '3' = $75 : '4' = $76 : '5' = $77 : '6' = $78
'7' = $79 : '8' = $7A : '9' = $7B

!flags     = $5F        ; one byte per hero: play this hero's stage (2 = new game, 1 = replay)
!stage     = $A0
!records   = $05EA      ; 7 bytes per hero: dead, life, weapon, shield, speed, jump, elements
!records_kept = $0606   ; where the game keeps the records while the attract demo uses them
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
!locked       = $0520   ; the game's own Continue Mode lock: 1 until all four stages are done
!demo         = $DF     ; set while the attract demo plays
!pad          = $25     ; buttons down: A 01, B 02, Select 04, Start 08, Up 10, Down 20
!pad_before   = $D3
!pad_lock     = $26     ; nonzero: the NMI handler lets only Select and Start through
!idle_timer   = $1C     ; two bytes, counted down by the NMI handler
!sprites      = $0300   ; y, tile, attributes, x for each
!wait_frame   = $BB36
!screen_on    = $BE77
!sound        = $BB8F   ; A = which
!save_hero    = $9542
!clear_screen = $AF4F
!title        = $8638
!restart      = $8000   ; back to the title from anywhere: resets the stack
!palette      = $0500   ; four background palettes, then four for sprites, 4 bytes each
!palette_new  = $28     ; nonzero: the NMI handler sends the background palettes to the screen
!new_game     = $86CC

; ---------------------------------------------------------------------------------------------
; The header: mapper 4 (MMC3) with battery-backed RAM, 64 KB of PRG and 64 KB of CHR. The game's
; mirroring is set by init_mapper.
org $04 : db $04
org $05 : db $08
org $06 : db $42

; ---------------------------------------------------------------------------------------------
; New graphics. MMC3 counts graphics in 1 KB pages of 64 tiles; the original four banks are pages
; 0 to 31.
;
; Pages 32 and 33 stand in for the first half of the title screen's background tiles (the item
; and hero pictures, which the title does not show). tools/build.py puts a copy of the game's font
; there, tiles $72-$99 moved down to $12-$39 and drawn in the palette's second color where the
; original uses the third. On the title that is the tan of the original PRESS START; the font as
; it stands would be dark red, and the logo needs that red left alone.
!PAGE_TITLE = 32
;
; Pages 34 and 35 do the same for the instruction screens. tools/build.py fills them with the
; thirteen item pictures (tiles $00-$33 of the first stage's bank, which has the sphere where the
; title's bank does not) moved up to $04-$37, and the digits and A to D of the font where they
; always are, at $72-$7F. The last stage's four arrows are at $40-$4F. The rest of the font is in
; the half that stays. The punctuation the font lacks is drawn below.
!PAGE_HOWTO = 34

macro tile(page, n)
    org $10+$10000+(<page>*$400)+(<n>*16)       ; asar works left to right without these
endmacro

%tile(!PAGE_TITLE, $3A)         ; a question mark, which the game's font lacks
    db $00, $00, $00, $00, $00, $00, $00, $00
    db %01111100
    db %11000110
    db %00000110
    db %00011100
    db %00011000
    db %00000000
    db %00011000
    db %00000000

; In the font's own color, which is both bit planes.
macro glyph(n, a, b, c, d, e, f, g)
    %tile(!PAGE_HOWTO, <n>)
    db <a>, <b>, <c>, <d>, <e>, <f>, <g>, $00
    db <a>, <b>, <c>, <d>, <e>, <f>, <g>, $00
endmacro

%glyph($38, %00000000, %00000000, %00000000, %00000000, %00000000, %00110000, %00110000)   ; .
%glyph($39, %00000000, %00000000, %00000000, %00000000, %00110000, %00110000, %01100000)   ; ,
%glyph($3A, %00000000, %00011000, %00011000, %01111110, %00011000, %00011000, %00000000)   ; +
%glyph($3B, %00000000, %00000000, %00000000, %01111110, %00000000, %00000000, %00000000)   ; -
%glyph($3C, %00000011, %00000110, %00001100, %00011000, %00110000, %01100000, %11000000)   ; /
%glyph($3D, %00000000, %00110000, %00110000, %00000000, %00110000, %00110000, %00000000)   ; :
%glyph($3E, %01111100, %11000110, %00000110, %00011100, %00011000, %00000000, %00011000)   ; ?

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

; The title screen. PRESS START goes, and the menu takes over once the screen is drawn.
%at($878C)
    db $00                      ; ends the title's text before PRESS START
%at($869A)
    jmp title_menu

; A hero's stage has ended, by a clear or a death, and the record is written.
%at($88E3)
    jsr stage_end               ; was JSR $9542

; The ending begins.
%at($8CCC)
    jsr ending                  ; was JSR $AF4F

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

title_menu:
    jsr bank_new
    jmp menu                    ; leaves through bank_game

stage_end:
    jsr !save_hero
    jsr bank_new
    jsr stage_saved
    jmp bank_game

ending:
    jsr bank_new
    jsr count_win
    jsr bank_game
    jmp !clear_screen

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
    lda.b #$C0                  ; cartridge RAM on, and protected until a save is written
    sta.w !MMC3_RAM
    sta.w !MMC3_IRQ_OFF         ; the scanline counter is not used
    ldy.b #$00
    jmp chr_bank

; Carry clear to go on into stage 5: everyone is alive with every element, or the player has just
; pressed Start on the hero screen with nobody picked. Carry set to show the hero screen.
party_ready:
    lda.b #$00                  ; all four stages are done: CONTINUE is earned, and saved
    sta.w !locked
    jsr save_all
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
    lda.b #$03
    jsr draw_text
    jmp !ppu_restore

; ---------------------------------------------------------------------------------------------
; Text. A string is a list of lines, each a row, a column and the characters, and ends with $00.
; Only for use with the NMI off.

macro line(row, col)
    db $A0+<row>, <col>
endmacro

!text = $02                     ; scratch: the string, and how far along it
!textpos = $04

draw_text:                      ; A = which string
    asl a
    tax
    lda.w strings,x
    sta.b !text
    lda.w strings+1,x
    sta.b !text+1
.next:
    ldy.b #$00
    lda.b (!text),y
    beq .done
    cmp.b #$A0
    bcc .put
    and.b #$1F
    pha
    iny
    lda.b (!text),y
    tax
    pla
    tay
    jsr !ppu_address            ; X = column, Y = row
    lda.b #$02
    bne .on
.put:
    sta.w !PPUDATA
    lda.b #$01
.on:
    clc                         ; the string itself moves along, so a long one is no trouble
    adc.b !text
    sta.b !text
    bcc .next
    inc.b !text+1
    bne .next
.done:
    rts

strings:
    dw .continue, .new, .erase, .hints, .frame, .page1, .page2, .page3, .page4, .page5
.hints:
    %line(1, 4)  : db "ALL NEED A B C D"
    %line(3, 4)  : db "B IS IN THE CAVE"
    %line(27, 4) : db "TOBY'S D VIA ORB IN ARROWS"
    %line(28, 4) : db "A REPLAY START GO"
    db $00

; The instruction pages. An item's picture is four tiles, and its place must be on even rows and
; columns to take a palette of its own.
macro icon(row, col, item)
    db $A0+<row>, <col>, (<item>-1)*4+4, (<item>-1)*4+5
    db $A1+<row>, <col>, (<item>-1)*4+6, (<item>-1)*4+7
endmacro

pushtable
'.' = $38 : ',' = $39 : '+' = $3A : '-' = $3B : '/' = $3C : ':' = $3D : '?' = $3E

; On every page: columns 2 and 3 take the third palette, for the pictures (these eight bytes go
; to the attribute table, which follows row 29), and the buttons along the bottom.
.frame:
    %line(30, 0) : db $88 : %line(30, 8) : db $88 : %line(30, 16) : db $88 : %line(30, 24) : db $88
    %line(31, 0) : db $88 : %line(31, 8) : db $88 : %line(31, 16) : db $88 : %line(31, 24) : db $88
    %line(28, 2) : db "A NEXT   B BACK   START EXIT"
    db $00

; Every line here is backed by a test, named in docs/findings.md under "The instruction pages".
; Text goes on every other row: the font fills its tile, and lines on neighboring rows run together.
.page1:
    %line(2, 8)  : db "HOW TO PLAY  1/5"
    %icon(4, 2, 1)
    %line(4, 6)  : db "LIFE UP"
    %line(6, 6)  : db "GIVES YOU MORE LIFE."
    %icon(8, 2, 2)
    %line(8, 6)  : db "LIFE DOWN"
    %line(10, 6) : db "TAKES LIFE AWAY."
    %icon(12, 2, 6)
    %line(12, 6) : db "JUMP"
    %line(14, 6) : db "YOU JUMP FASTER."
    %icon(16, 2, 5)
    %line(16, 6) : db "SPEED"
    %line(18, 6) : db "YOU MOVE FASTER."
    %icon(20, 2, 3)
    %line(20, 6) : db "WEAPON"
    %line(22, 6) : db "YOUR SHOTS ARE STRONGER."
    %icon(24, 2, 4)
    %line(24, 6) : db "SHIELD"
    %line(26, 6) : db "HITS DO LESS DAMAGE."
    db $00
.page2:
    %line(2, 8)  : db "HOW TO PLAY  2/5"
    %icon(4, 2, 9)
    %line(4, 6)  : db "HIDDEN CAVE"
    %line(6, 6)  : db "FIND SPECIAL ITEMS"      ; the manual's own words
    %line(8, 6)  : db "IN HERE."
    %icon(12, 2, 8)
    %line(12, 6) : db "SPHERE"
    %line(14, 6) : db "IT REVEALS SOMETHING"
    %line(16, 6) : db "HIDDEN."
    db $00
.page3:
    %line(2, 8)  : db "HOW TO PLAY  3/5"
    %icon(4, 2, 10)
    %line(4, 6)  : db "ELEMENT A"
    %icon(6, 2, 11)
    %line(6, 6)  : db "ELEMENT B"
    %icon(8, 2, 12)
    %line(8, 6)  : db "ELEMENT C"
    %icon(10, 2, 13)
    %line(10, 6) : db "ELEMENT D"
    %line(14, 2) : db "EVERY HERO'S STAGE HAS ONE"
    %line(16, 2) : db "OF EACH, 16 IN ALL."
    %line(20, 2) : db "A SPELL IN THE LAST STAGE"
    %line(22, 2) : db "NEEDS ITS ELEMENT FROM ALL"
    %line(24, 2) : db "FOUR HEROES, AND ALL FOUR"
    %line(26, 2) : db "HEROES ALIVE."
    db $00
; The arrows are "items" 16 to 19 to the icon macro: tiles $40-$4F.
.page4:
    %line(2, 8)  : db "HOW TO PLAY  4/5"
    %line(4, 2)  : db "IN THE LAST STAGE THE HEROES"
    %line(6, 2)  : db "FIGHT AS A TEAM. THE ONE IN"
    %line(8, 2)  : db "FRONT IS THE LEADER. PRESS B"
    %line(10, 2) : db "TO CAST THE LEADER'S SPELL."
    %icon(14, 2, 16)
    %icon(16, 2, 17)
    %icon(18, 2, 18)
    %icon(20, 2, 19)
    %line(14, 6) : db "ARROWS"
    %line(16, 6) : db "CHANGE THE FORMATION,"
    %line(18, 6) : db "AND SO THE LEADER."
    db $00
; The spells' powers are in the manual's words.
.page5:
    %line(2, 8)  : db "HOW TO PLAY  5/5"
    %icon(4, 2, 10)
    %line(4, 6)  : db "KALIVA"
    %line(6, 6)  : db "DEFEAT ENEMIES IN WATER."
    %icon(8, 2, 11)
    %line(8, 6)  : db "TOBY"
    %line(10, 6) : db "DESTROY MONOLITHS."
    %icon(12, 2, 12)
    %line(12, 6) : db "BARUSA"
    %line(14, 6) : db "CHANGE INTO A DRAGON."
    %icon(16, 2, 13)
    %line(16, 6) : db "RAY JACK"
    %line(18, 6) : db "CHANGE INTO A WINGED"
    %line(20, 6) : db "HORSE."
    %line(24, 2) : db "EACH SPELL WORKS ONCE, IN"
    %line(26, 2) : db "ONE PART OF THE STAGE."
    db $00
pulltable

; The title's strings use the tan font.
pushtable
'0' = $12 : '1' = $13 : '2' = $14 : '3' = $15 : '4' = $16 : '5' = $17 : '6' = $18 : '7' = $19
'8' = $1A : '9' = $1B : 'A' = $1C : 'B' = $1D : 'C' = $1E : 'D' = $1F : 'E' = $20 : 'F' = $21
'G' = $22 : 'H' = $23 : 'I' = $24 : 'J' = $25 : 'K' = $26 : 'L' = $27 : 'M' = $28 : 'N' = $29
'O' = $2A : 'P' = $2B : 'Q' = $2C : 'R' = $2D : 'S' = $2E : 'T' = $2F : 'U' = $30 : 'V' = $31
'W' = $32 : 'X' = $33 : 'Y' = $34 : 'Z' = $35 : ''' = $36 : '*' = $37 : '!' = $38 : ' ' = $39
'?' = $3A
.continue:
    %line(14, 11) : db "CONTINUE"
    %line(16, 11) : db "NEW GAME"
    %line(18, 11) : db "HOW TO PLAY"
    db $00
.new:
    %line(15, 11) : db "NEW GAME"
    %line(17, 11) : db "HOW TO PLAY"
    db $00
.erase:
    %line(14, 6)  : db "ERASE SAVED HEROES?"
    %line(16, 14) : db "NO"
    %line(18, 14) : db "YES"
    db $00
pulltable

; ---------------------------------------------------------------------------------------------
; The title menu. Entered with the title screen drawn and the screen still off.
;
; Up and Down move, Start or A chooses. Select still opens the hero screen, as the original's
; Continue Mode did, whenever CONTINUE is on the menu. Left alone, the title goes on to the
; attract demo as before.

; Leave for a place in the original program.
macro goto(addr)
    lda.b #(<addr>-1)>>8
    pha
    lda.b #(<addr>-1)&$FF
    pha
    jmp bank_game
endmacro

menu:
    lda.w !save_state           ; the first title screen since power-on: take the save
    bne +
    jsr load_save
+   lda.w !menu_layout
    cmp.b #$02                  ; the erase question was asked for
    beq +
    lda.w !locked
    beq +
    lda.b #$01
+   sta.w !menu_layout
    lda.b #$00
    sta.w !menu_pick
    sta.b !pad_lock             ; or a Reset at the wrong moment leaves only Start and Select
    lda.w !menu_layout
    jsr draw_text
    jsr draw_badge
    lda.b #$00                  ; the tan font, in place of background tiles $00-$7F. Whatever
    sta.w !MMC3_SELECT          ; screen comes next sets all the graphics again.
    lda.b #!PAGE_TITLE
    sta.w !MMC3_DATA
    jsr !ppu_restore
    jsr !screen_on
    inc.b $1B
.idle:
    lda.b #$58                  ; 600 frames to the demo, as the original
    sta.b !idle_timer
    lda.b #$02
    sta.b !idle_timer+1
.loop:
    jsr .cursor
    jsr !wait_frame
    lda.b !pad
    cmp.b !pad_before
    beq .same
    sta.b !pad_before
    cmp.b #$10
    beq .up
    cmp.b #$20
    beq .down
    cmp.b #$08
    beq .choose
    cmp.b #$01
    beq .choose
    cmp.b #$04
    bne .idle
    lda.w !locked
    bne .idle
    jmp .continue
.same:
    lda.b !idle_timer
    ora.b !idle_timer+1
    bne .loop
    jsr .leave                  ; nobody is there: back to the title's caller, for the demo
    jmp bank_game

.up:
    ldx.w !menu_layout
    dec.w !menu_pick
    bpl .moved
    ldy.w .entries,x
    dey
    sty.w !menu_pick
    bpl .moved
.down:
    ldx.w !menu_layout
    inc.w !menu_pick
    lda.w !menu_pick
    cmp.w .entries,x
    bcc .moved
    lda.b #$00
    sta.w !menu_pick
.moved:
    lda.b #$00
    jsr !sound
    jmp .idle

.choose:
    ldx.w !menu_layout
    clc
    lda.w !menu_pick
    adc.w .first,x              ; 0 CONTINUE, 1 NEW GAME, 2 HOW TO PLAY, 3 NO, 4 YES
    beq .continue
    cmp.b #$01
    beq .new
    cmp.b #$02
    beq .how
    cmp.b #$03
    beq .no
    lda.b #$01                  ; YES: the saved heroes go, and CONTINUE with them
    sta.w !locked
    jsr save_all
.start:
    jsr .leave
    %goto(!new_game)
.new:
    lda.w !locked
    bne .start
    lda.b #$02                  ; there is a save to lose: ask first
    sta.w !menu_layout
    bne .redraw
.no:
    jsr .leave
.redraw:
    lda.b #$F0
    sta.w !sprites+$20
    %goto(!title)               ; draws the title again and comes back to menu
.continue:
    jsr .leave
    %goto(!hero_screen)
.how:
    jsr .leave
    jmp howto

.leave:
    lda.b #$00
    sta.w !menu_layout
    lda.b #$F0                  ; cursor off the screen
    sta.w !sprites+$20
    rts

.cursor:
    ldx.w !menu_layout
    lda.w !menu_pick
    asl a
    asl a
    asl a
    asl a                       ; entries are two rows apart
    clc
    adc.w .top,x
    sta.w !sprites+$20
    lda.b #$84                  ; the hero screen's pointer
    sta.w !sprites+$21
    lda.b #$00
    sta.w !sprites+$22
    lda.w .left,x
    sta.w !sprites+$23
    rts

.entries: db 3, 2, 2
.first:   db 0, 1, 3
.top:     db 14*8-1, 15*8-1, 16*8-1
.left:    db 9*8, 9*8, 12*8

; ---------------------------------------------------------------------------------------------
; The badge: a crown to the right of the menu with the number of games won under it. Nothing is
; shown until the game has been beaten once. tools/build.py draws the crown (tiles $40-$43 of the
; title's page) and a second set of digits half a tile to the right ($44-$57, two tiles each), so
; that a single digit sits under the middle of the crown.

!BADGE_COL = 26
!BADGE_ROW = 14

draw_badge:
    lda.w !wins
    beq .none
    ldx.b #!BADGE_COL
    ldy.b #!BADGE_ROW
    jsr !ppu_address
    lda.b #$40
    sta.w !PPUDATA
    lda.b #$41
    sta.w !PPUDATA
    ldx.b #!BADGE_COL
    ldy.b #!BADGE_ROW+1
    jsr !ppu_address
    lda.b #$42
    sta.w !PPUDATA
    lda.b #$43
    sta.w !PPUDATA
    ldx.b #!BADGE_COL
    ldy.b #!BADGE_ROW+2
    jsr !ppu_address
    lda.w !wins
    cmp.b #10
    bcs .two
    asl a                       ; one digit: its pair of half-shifted tiles
    adc.b #$44
    sta.w !PPUDATA
    adc.b #$01
    sta.w !PPUDATA
.none:
    rts
.two:
    ldx.b #$FF                  ; tens in X, ones in A
    sec
-   inx
    sbc.b #10
    bcs -
    adc.b #10
    pha
    txa
    clc
    adc.b #$12                  ; the tan digits
    sta.w !PPUDATA
    pla
    clc
    adc.b #$12
    sta.w !PPUDATA
    rts

; ---------------------------------------------------------------------------------------------
; The instruction pages, from HOW TO PLAY. A or Right goes on, B or Left goes back, and Start, or
; A on the last page, returns to the title.

!PAGES = 5

howto:
    lda.b #$00
    sta.w !howto_page
.show:
    jsr !clear_screen           ; blank, in the hero screen's palettes: white text
    lda.b #$00
    sta.w !PPUCTRL              ; NMI off while writing to the screen
    sta.w !MMC3_SELECT          ; the pictures, in place of background tiles $00-$7F
    lda.b #!PAGE_HOWTO
    sta.w !MMC3_DATA
    lda.b #$0A                  ; the third palette as stages 1 and 2 have it: an item on grass
    sta.w !palette+9
    lda.b #$00
    sta.w !palette+10
    lda.b #$20
    sta.w !palette+11
    inc.b !palette_new
    lda.b #$04
    jsr draw_text
    clc
    lda.w !howto_page
    adc.b #$05
    jsr draw_text
    jsr !ppu_restore
    jsr !screen_on
.loop:
    jsr !wait_frame
    lda.b !pad
    cmp.b !pad_before
    beq .loop
    sta.b !pad_before
    cmp.b #$01
    beq .next
    cmp.b #$80
    beq .next
    cmp.b #$02
    beq .back
    cmp.b #$40
    beq .back
    cmp.b #$08
    bne .loop
.exit:
    %goto(!restart)
.next:
    inc.w !howto_page
    lda.w !howto_page
    cmp.b #!PAGES
    bcc .show
    bcs .exit
.back:
    lda.w !howto_page
    beq .loop
    dec.w !howto_page
    jmp .show

; ---------------------------------------------------------------------------------------------
; The battery save. It holds the lock, the win count and the four hero records. The heroes in it
; only mean anything while the lock is 0.

signature:
    db $4B, $4B, $53, $31       ; "KKS1" in ASCII; strings here are in the game's font

; Takes the save if either copy is sound, and otherwise starts a new one. Power-on has already
; cleared RAM and locked Continue Mode, as it always did. This runs from the first title screen
; and not from the power-on code itself, because the time it takes there put the whole game one
; frame behind its own frame counter; here the title is about to wait for the next frame anyway.
load_save:
    lda.b #$01
    sta.w !save_state
    ldx.b #$00
    jsr check_copy
    beq .found
    ldx.b #!SAVE_COPY2
    jsr check_copy
    beq .found
    jsr save_all                ; no save: start one, with nothing won and CONTINUE locked
    ldx.b #$00                  ; if that did not take, there is no save RAM on this board
    jsr check_copy
    beq +
    lda.b #$02
    sta.w !save_state
+   rts
.found:                         ; X = the copy
    lda.w !SAVE+4,x
    sta.w !locked
    lda.w !SAVE+5,x
    sta.w !wins
    lda.w !locked               ; locked: the heroes in the save are ones already given up
    bne +
    ldy.b #$00
-   lda.w !SAVE+6,x
    sta.w !records,y
    sta.w !records_kept,y       ; the title has already put the (empty) records by for the demo
    inx
    iny
    cpy.b #28
    bne -
+   jmp save_all                ; mends the other copy if it was the bad one

; Z set if the copy at offset X has the signature and the right checksum. X is kept.
check_copy:
    stx.b !textpos
    ldy.b #$00
-   lda.w !SAVE,x
    cmp.w signature,y
    bne .out
    inx
    iny
    cpy.b #$04
    bne -
    lda.b #$00
    ldy.b #30
    clc
-   adc.w !SAVE,x
    clc
    inx
    dey
    bne -
    eor.b #$A5
    cmp.w !SAVE,x
.out:
    php
    ldx.b !textpos
    plp
    rts

; Writes the lock, the win count and the records to both copies.
save_all:
    lda.w !save_state
    cmp.b #$01
    bne .out
    lda.b #$80
    sta.w !MMC3_RAM             ; writes allowed
    ldx.b #$00
    jsr .copy
    ldx.b #!SAVE_COPY2
    jsr .copy
    lda.b #$C0
    sta.w !MMC3_RAM             ; and protected again
.out:
    rts
.copy:
    ldy.b #$00
-   lda.w signature,y
    sta.w !SAVE,x
    inx
    iny
    cpy.b #$04
    bne -
    lda.w !locked
    sta.w !SAVE,x
    sta.w !sum
    inx
    lda.w !wins
    sta.w !SAVE,x
    clc
    adc.w !sum
    sta.w !sum
    inx
    ldy.b #$00
-   lda.w !records,y
    sta.w !SAVE,x
    clc
    adc.w !sum
    sta.w !sum
    inx
    iny
    cpy.b #28
    bne -
    lda.w !sum
    eor.b #$A5
    sta.w !SAVE,x
    rts

; A stage has ended. During replays, which is to say whenever CONTINUE is already earned, the
; save follows each record as it is written. A first run or a new game is not saved until its
; fourth stage is done (party_ready). The demo is never saved.
stage_saved:
    lda.w !locked
    ora.b !demo
    bne +
    jsr save_all
+   rts

; The game is beaten. The count goes up, and the heroes that did it are retired: CONTINUE is
; locked again, so that each win is a whole game.
count_win:
    lda.b !demo
    bne .out
    lda.w !wins
    cmp.b #99
    bcs +
    inc.w !wins
+   lda.b #$01
    sta.w !locked
    jsr save_all
.out:
    rts

print "bytes used in the new bank: ", dec(pc()-$8000)
assert pc() <= $A000
