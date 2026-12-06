; fibonacci.asm — Compute and print the first 16 Fibonacci numbers.
;
; Stores 16 long words at "table" and prints them via TRAP #15.
; F(0) = 0, F(1) = 1, F(n) = F(n-1) + F(n-2).
; On return, D0 = F(15) = 610 ($0262).
;
; Run: ./run68 examples/fibonacci.asm

	org     $1000

start:
	lea     table(pc),a0        ; output table pointer
	moveq   #0,d2               ; F(n-2) = 0
	moveq   #1,d3               ; F(n-1) = 1
	moveq   #13,d7              ; 14 remaining values (dbra counts to -1)

	move.l  d2,(a0)+            ; store F(0)
	move.l  d3,(a0)+            ; store F(1)

build:
	move.l  d2,d4
	add.l   d3,d4               ; d4 = F(n-2) + F(n-1)
	move.l  d4,(a0)+            ; store F(n)
	move.l  d3,d2
	move.l  d4,d3
	dbra    d7,build

	; Print the 16 numbers separated by spaces.
	lea     table(pc),a2
	moveq   #15,d7

print_loop:
	move.l  (a2)+,d1            ; value to print
	moveq   #3,d0               ; TRAP #15 task 3: print signed decimal D1
	trap    #15
	tst.w   d7
	beq.s   print_nl
	moveq   #' ',d1
	moveq   #6,d0               ; TRAP #15 task 6: print character D1
	trap    #15
	dbra    d7,print_loop

print_nl:
	moveq   #10,d1              ; newline
	moveq   #6,d0
	trap    #15

	move.l  d3,d0               ; return F(15) = 610 in D0
	rts

table:
	ds.l    16
