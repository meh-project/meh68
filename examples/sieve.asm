; sieve.asm — Sieve of Eratosthenes for all primes up to 256.
;
; Marks composite numbers in a 257-byte array, prints every prime via
; TRAP #15, and returns the total prime count (54 = $36) in D0.
;
; Run: ./run68 examples/sieve.asm

	org     $1000

LIMIT equ 256

start:
	; Clear flags[0..LIMIT] (0 = prime, 1 = composite).
	lea     flags(pc),a0
	move.w  #LIMIT,d7
clr_loop:
	clr.b   (a0)+
	dbra    d7,clr_loop

	lea     flags(pc),a0
	move.b  #1,0(a0)            ; 0 is not prime
	move.b  #1,1(a0)            ; 1 is not prime

	moveq   #2,d2               ; p = 2
sieve_outer:
	move.w  d2,d3
	mulu.w  d2,d3               ; d3 = p * p
	cmp.w   #LIMIT,d3
	bgt.s   sieve_done

	tst.b   0(a0,d2.w)
	bne.s   sieve_next

sieve_mark:
	move.b  #1,0(a0,d3.w)       ; mark multiple as composite
	add.w   d2,d3
	cmp.w   #LIMIT,d3
	ble.s   sieve_mark

sieve_next:
	addq.w  #1,d2
	bra.s   sieve_outer

sieve_done:
	; Print all primes and count them in D5.
	moveq   #0,d5               ; prime count
	moveq   #2,d2               ; candidate n = 2

print_loop:
	cmp.w   #LIMIT,d2
	bgt.s   finished
	tst.b   0(a0,d2.w)
	bne.s   print_next

	tst.l   d5
	beq.s   no_space
	moveq   #' ',d1
	moveq   #6,d0
	trap    #15
no_space:
	moveq   #0,d1
	move.w  d2,d1
	moveq   #3,d0
	trap    #15
	addq.l  #1,d5

print_next:
	addq.w  #1,d2
	bra.s   print_loop

finished:
	moveq   #10,d1
	moveq   #6,d0
	trap    #15
	move.l  d5,d0               ; return prime count (54) in D0
	rts

flags:
	ds.b    LIMIT+2
	even
