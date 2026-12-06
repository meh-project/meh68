; gcd.asm — Euclidean GCD and LCM of two unsigned 16-bit integers.
;
; Accepts inputs in D0 and D1 (defaults to 48 and 18 if either is 0).
; Prints the result via TRAP #15 and returns:
;   D0 = GCD(a, b)
;   D1 = LCM(a, b)
;
; Run:
;   ./run68 examples/gcd.asm
;   ./run68 -r d0=1071,d1=462 -d examples/gcd.asm

	org     $1000

start:
	and.l   #$FFFF,d0
	and.l   #$FFFF,d1
	tst.w   d0
	beq.s   use_defaults
	tst.w   d1
	bne.s   compute

use_defaults:
	moveq   #48,d0
	moveq   #18,d1

compute:
	move.l  d0,d4               ; save original a
	move.l  d1,d5               ; save original b

	; Euclid's algorithm using DIVU (remainder is in upper 16 bits).
	move.l  d4,d2
	move.l  d5,d3
gcd_loop:
	tst.w   d3
	beq.s   gcd_done
	divu.w  d3,d2               ; D2.H = D2 % D3
	swap    d2
	and.l   #$FFFF,d2           ; D2 = remainder
	exg     d2,d3               ; (a, b) = (b, a % b)
	bra.s   gcd_loop

gcd_done:
	; D2 = GCD(a, b). Compute LCM = (a / gcd) * b.
	move.l  d4,d6
	divu.w  d2,d6
	and.l   #$FFFF,d6
	mulu.w  d5,d6               ; D6 = LCM(a, b)

	; Print "GCD(a, b) = gcd, LCM = lcm\n"
	lea     msg_gcd(pc),a1
	moveq   #1,d0
	trap    #15
	move.l  d4,d1
	moveq   #3,d0
	trap    #15
	lea     msg_comma(pc),a1
	moveq   #1,d0
	trap    #15
	move.l  d5,d1
	moveq   #3,d0
	trap    #15
	lea     msg_eq(pc),a1
	moveq   #1,d0
	trap    #15
	move.l  d2,d1
	moveq   #3,d0
	trap    #15
	lea     msg_lcm(pc),a1
	moveq   #1,d0
	trap    #15
	move.l  d6,d1
	moveq   #3,d0
	trap    #15
	moveq   #10,d1
	moveq   #6,d0
	trap    #15

	move.l  d2,d0               ; D0 = GCD
	move.l  d6,d1               ; D1 = LCM
	rts

msg_gcd:
	dc.b    'GCD(',0
msg_comma:
	dc.b    ', ',0
msg_eq:
	dc.b    ') = ',0
msg_lcm:
	dc.b    ', LCM = ',0
	even
