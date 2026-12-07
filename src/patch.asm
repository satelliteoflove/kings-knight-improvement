; King's Knight (USA): improvement patch.
;
; Everything stays on the original CNROM board. New code and text live in the 159 unused bytes at
; $FF5B and in the 20 bytes freed at $8854.
;
; What it does:
;  - Reaching stage 5 with a dead hero or a missing element opens the hero screen, where heroes can
;    be picked for a replay. Pressing Start with nobody picked carries on into stage 5.
;  - The hero screen and the end-of-stage screen show element letters instead of asterisks, and the
;    hero screen carries hints.
;  - A replay starts with everything the hero has earned. A new game starts from nothing.

norom

macro at(addr)
    org <addr>-$8000+$10
    base <addr>
endmacro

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
hints_done:
    jsr !ppu_restore
    jmp !blink_reset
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

; ---------------------------------------------------------------------------------------------
%at($FF5B)

; Replaces the call to the party screen. Warns unless everyone is alive with every element, or the
; player has just pressed Start on the hero screen with nobody picked.
check_party:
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
    jmp !hero_screen
.go:
    jmp !party_screen

; Runs on every visit to the hero screen, once the heroes are drawn.
draw_hints:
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
    jmp hints_done

macro row(n)
    db $A0+<n>
endmacro

hints:
    %row(1)  : db "ALL NEED A B C D"
    %row(3)  : db "B IS IN THE CAVE"
    %row(27) : db "TOBY'S D VIA ORB IN ARROWS"
    %row(28) : db "A REPLAY START GO"
    db $00

print "free bytes left at the end: ", dec($FFFA-pc())
assert pc() <= $FFFA
