; bubblesort.asm — Sort 10 signed 16-bit words in place and print the result.
;
; Demonstrates: nested loops, indexed displacement addressing, signed compare,
; and host TRAP #15 decimal output.
;
; Run: ./run68 examples/bubblesort.asm

	org     $1000

start:
	lea     data(pc),a0         ; base address of array
	moveq   #9,d6               ; n - 1

outer:
	moveq   #0,d5               ; swapped flag
	movea.l a0,a1               ; scan pointer
	move.w  d6,d7
	subq.w  #1,d7               ; compare n - 1 pairs

inner:
	move.w  (a1),d0             ; array[i]
	move.w  2(a1),d1            ; array[i+1]
	cmp.w   d1,d0
	ble.s   noswap

	move.w  d1,(a1)
	move.w  d0,2(a1)
	moveq   #1,d5               ; swapped = true

noswap:
	addq.l  #2,a1
	dbra    d7,inner

	tst.w   d5
	bne.s   outer

	; Print sorted array.
	lea     data(pc),a2
	moveq   #9,d7

print_loop:
	move.w  (a2)+,d1
	ext.l   d1                  ; sign-extend word to 32-bit for task 3
	moveq   #3,d0
	trap    #15
	tst.w   d7
	beq.s   done
	moveq   #' ',d1
	moveq   #6,d0
	trap    #15
	dbra    d7,print_loop

done:
	moveq   #10,d1
	moveq   #6,d0
	trap    #15
	rts

data:
	dc.w    42, 17, 93, 5, 88
	dc.w    31, 72, 11, 56, 3
