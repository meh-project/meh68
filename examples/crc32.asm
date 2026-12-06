; crc32.asm — Standard IEEE 802.3 CRC-32 (Ethernet / ZIP / PNG / gzip).
;
; Generates the 256-entry lookup table in RAM using polynomial $EDB88320,
; computes the CRC-32 of "123456789", prints the hex result, and returns
; $CBF43926 in D0.
;
; Run: ./run68 examples/crc32.asm

	org     $1000

CRC_POLY equ $EDB88320

start:
	bsr.s   init_crc_table

	lea     test_str(pc),a0
	moveq   #9,d0               ; length of "123456789"
	bsr.s   crc32
	move.l  d0,d6               ; preserve CRC result

	; Print label + 8-digit hex value.
	lea     prefix_msg(pc),a1
	moveq   #1,d0
	trap    #15

	move.l  d6,d0
	bsr.s   print_hex32

	moveq   #10,d1
	moveq   #6,d0
	trap    #15

	move.l  d6,d0               ; return $CBF43926 in D0
	rts

; ---------------------------------------------------------------------------
; init_crc_table — Populate 256-long table at crc_table.
; ---------------------------------------------------------------------------
init_crc_table:
	lea     crc_table(pc),a0
	move.l  #CRC_POLY,d3
	moveq   #0,d0               ; byte index 0..255

tbl_outer:
	move.l  d0,d1
	moveq   #7,d2               ; 8 bits per byte

tbl_inner:
	lsr.l   #1,d1
	bcc.s   tbl_no_xor
	eor.l   d3,d1
tbl_no_xor:
	dbra    d2,tbl_inner

	move.l  d1,(a0)+
	addq.l  #1,d0
	cmp.l   #256,d0
	blt.s   tbl_outer
	rts

; ---------------------------------------------------------------------------
; crc32(A0 = buf, D0.L = len) -> D0.L = CRC-32
; ---------------------------------------------------------------------------
crc32:
	movem.l d1-d3/a0-a1,-(sp)
	lea     crc_table(pc),a1
	moveq   #-1,d1              ; crc = $FFFFFFFF
	tst.l   d0
	beq.s   crc_done

crc_loop:
	moveq   #0,d2
	move.b  (a0)+,d2
	eor.b   d1,d2               ; idx = (crc ^ byte) & $FF
	and.w   #$FF,d2
	lsl.w   #2,d2               ; longword offset
	lsr.l   #8,d1
	move.l  0(a1,d2.w),d3
	eor.l   d3,d1
	subq.l  #1,d0
	bne.s   crc_loop

crc_done:
	not.l   d1                  ; final XOR $FFFFFFFF
	move.l  d1,d0
	movem.l (sp)+,d1-d3/a0-a1
	rts

; ---------------------------------------------------------------------------
; print_hex32(D0.L = value) — Print 8 uppercase hex digits via TRAP #15.
; ---------------------------------------------------------------------------
print_hex32:
	movem.l d0-d3,-(sp)
	move.l  d0,d2
	moveq   #7,d3

hex_loop:
	rol.l   #4,d2
	move.l  d2,d1
	and.l   #$0F,d1
	cmp.b   #10,d1
	blt.s   hex_digit
	add.b   #'A'-10,d1
	bra.s   hex_emit
hex_digit:
	add.b   #'0',d1
hex_emit:
	moveq   #6,d0
	trap    #15
	dbra    d3,hex_loop

	movem.l (sp)+,d0-d3
	rts

prefix_msg:
	dc.b    'CRC-32("123456789") = $',0
test_str:
	dc.b    '123456789'
	even

crc_table:
	ds.l    256
