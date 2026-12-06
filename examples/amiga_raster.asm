; amiga_raster.asm — Poll Amiga custom-chip registers using run68's hardware preset.
;
; Demonstrates faked hardware addresses:
;   $DFF006 (VHPOSR) — auto-incrementing raster beam position
;   $BFE001 (CIA-A)  — bit 6 = left mouse button (1 = released)
;
; Run: ./run68 --preset amiga examples/amiga_raster.asm

	org     $1000

VHPOSR  equ $DFF006
CIAA_PA equ $BFE001

start:
	moveq   #4,d7               ; sample 5 raster changes
	moveq   #0,d4               ; change counter
	move.w  VHPOSR,d2           ; initial beam position

wait_loop:
	move.w  VHPOSR,d3
	cmp.w   d2,d3
	beq.s   wait_loop           ; spin until VHPOSR advances
	move.w  d3,d2
	addq.l  #1,d4
	dbra    d7,wait_loop

	; Check CIA-A left mouse button (bit 6, active low).
	move.b  CIAA_PA,d5
	btst    #6,d5
	beq.s   btn_down

	lea     msg_up(pc),a1
	bra.s   print_msg
btn_down:
	lea     msg_down(pc),a1

print_msg:
	moveq   #14,d0
	trap    #15

	move.l  d4,d0               ; D0 = 5 raster ticks observed
	moveq   #0,d1
	move.w  d2,d1               ; D1 = last VHPOSR sample
	rts

msg_up:
	dc.b    'Amiga raster advanced 5 times (mouse button released)',0
msg_down:
	dc.b    'Amiga raster advanced 5 times (mouse button pressed)',0
	even
