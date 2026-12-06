; inflate.asm — Full RFC 1951 DEFLATE decompressor in MC68000 assembly.
;
; Supports all three RFC 1951 block types:
;   - Type 0: Stored (uncompressed) blocks
;   - Type 1: Fixed Huffman blocks
;   - Type 2: Dynamic Huffman blocks with LZ77 back-references
;
; Calling convention for `inflate`:
;   Input:  A0 = pointer to raw DEFLATE stream
;           A1 = pointer to output buffer
;   Output: D0 = decompressed byte count (or -1 on corrupt stream)
;
; Run: ./run68 examples/inflate.asm

	org     $1000

start:
	lea     compressed_data(pc),a0
	lea     out_buf(pc),a1
	bsr.w   inflate
	tst.l   d0
	bmi.s   fail

	; NUL-terminate and print the decompressed text via TRAP #15 task 1.
	lea     out_buf(pc),a1
	clr.b   0(a1,d0.l)
	move.l  d0,d2               ; preserve byte count
	moveq   #1,d0               ; print NUL-terminated string at A1
	trap    #15
	move.l  d2,d0               ; return decompressed length in D0
	rts

fail:
	lea     err_msg(pc),a1
	moveq   #14,d0
	trap    #15
	moveq   #-1,d0
	rts

; ---------------------------------------------------------------------------
; inflate(A0 = src, A1 = dst) -> D0.L = bytes written (or -1 on error)
;
; Internal register allocation:
;   A4 = input byte pointer
;   A5 = output byte pointer
;   D6 = LSB-first bit buffer
;   D7 = valid bit count in D6
; ---------------------------------------------------------------------------
inflate:
	movem.l d1-d7/a0-a6,-(sp)
	movea.l a0,a4               ; input cursor
	movea.l a1,a5               ; output cursor
	move.l  a1,-(sp)            ; save output start for length calculation
	moveq   #0,d6               ; bit buffer = 0
	moveq   #0,d7               ; bit count = 0

block_loop:
	moveq   #1,d0
	bsr.w   read_bits           ; D0 = BFINAL
	move.w  d0,-(sp)            ; save BFINAL on stack

	moveq   #2,d0
	bsr.w   read_bits           ; D0 = BTYPE (0, 1, 2)
	tst.w   d0
	beq.s   do_stored
	cmp.w   #1,d0
	beq.s   do_fixed
	cmp.w   #2,d0
	beq.w   do_dynamic

	; BTYPE == 3 is invalid.
	addq.l  #6,sp               ; discard BFINAL (2) + saved out start (4)
	moveq   #-1,d0
	movem.l (sp)+,d1-d7/a0-a6
	rts

; --- Type 0: Stored block --------------------------------------------------
do_stored:
	; Align to next byte boundary by discarding D7 & 7 bits.
	move.w  d7,d0
	and.w   #7,d0
	beq.s   stored_aligned
	lsr.l   d0,d6
	sub.w   d0,d7

stored_aligned:
	moveq   #8,d0
	bsr.w   read_bits
	move.w  d0,d2               ; LEN low byte
	moveq   #8,d0
	bsr.w   read_bits
	lsl.w   #8,d0
	or.w    d0,d2               ; D2 = LEN

	moveq   #8,d0
	bsr.w   read_bits
	move.w  d0,d3               ; NLEN low byte
	moveq   #8,d0
	bsr.w   read_bits
	lsl.w   #8,d0
	or.w    d0,d3               ; D3 = NLEN

	; Verify LEN == ~NLEN
	not.w   d3
	cmp.w   d2,d3
	bne.w   inflate_err

	tst.w   d2
	beq.w   block_done
	subq.w  #1,d2

stored_copy:
	moveq   #8,d0
	bsr.w   read_bits
	move.b  d0,(a5)+
	dbra    d2,stored_copy
	bra.w   block_done

; --- Type 1: Fixed Huffman block -------------------------------------------
do_fixed:
	lea     code_lens(pc),a0
	move.w  #143,d1
fix_l1:
	move.b  #8,(a0)+
	dbra    d1,fix_l1
	move.w  #111,d1
fix_l2:
	move.b  #9,(a0)+
	dbra    d1,fix_l2
	move.w  #23,d1
fix_l3:
	move.b  #7,(a0)+
	dbra    d1,fix_l3
	move.w  #7,d1
fix_l4:
	move.b  #8,(a0)+
	dbra    d1,fix_l4

	lea     code_lens(pc),a0
	move.w  #288,d0
	lea     lit_tree(pc),a1
	bsr.w   build_tree

	lea     code_lens(pc),a0
	move.w  #31,d1
fix_d1:
	move.b  #5,(a0)+
	dbra    d1,fix_d1

	lea     code_lens(pc),a0
	move.w  #32,d0
	lea     dist_tree(pc),a1
	bsr.w   build_tree
	bra.w   decode_codes

; --- Type 2: Dynamic Huffman block -----------------------------------------
do_dynamic:
	moveq   #5,d0
	bsr.w   read_bits
	add.w   #257,d0
	move.w  d0,d3               ; D3 = HLIT (257..286)

	moveq   #5,d0
	bsr.w   read_bits
	addq.w  #1,d0
	move.w  d0,d4               ; D4 = HDIST (1..32)

	moveq   #4,d0
	bsr.w   read_bits
	addq.w  #4,d0
	move.w  d0,d5               ; D5 = HCLEN (4..19)

	; Clear cl_lens[0..18].
	lea     cl_lens(pc),a0
	moveq   #18,d1
clr_cl:
	clr.b   (a0)+
	dbra    d1,clr_cl

	; Read HCLEN 3-bit code-length-alphabet lengths in RFC 1951 order.
	lea     cl_order(pc),a2
	lea     cl_lens(pc),a3
	subq.w  #1,d5
read_cl:
	moveq   #3,d0
	bsr.w   read_bits
	moveq   #0,d1
	move.b  (a2)+,d1
	move.b  d0,0(a3,d1.w)
	dbra    d5,read_cl

	; Build code-length Huffman tree in lit_tree (reused afterwards).
	lea     cl_lens(pc),a0
	moveq   #19,d0
	lea     lit_tree(pc),a1
	bsr.w   build_tree

	; Decode HLIT + HDIST code lengths into code_lens[].
	move.w  d3,d5
	add.w   d4,d5               ; D5 = total lengths to decode
	lea     code_lens(pc),a2
	moveq   #0,d2               ; D2 = current index

dyn_len_loop:
	cmp.w   d5,d2
	bge.s   dyn_len_done

	lea     lit_tree(pc),a1
	bsr.w   decode_sym
	tst.w   d0
	bmi.w   inflate_err

	cmp.w   #16,d0
	bge.s   dyn_repeat
	move.b  d0,0(a2,d2.w)
	addq.w  #1,d2
	bra.s   dyn_len_loop

dyn_repeat:
	cmp.w   #16,d0
	bne.s   dyn_rep_zero
	; Symbol 16: copy previous length 3..6 times.
	moveq   #2,d0
	bsr.w   read_bits
	addq.w  #3,d0
	move.w  d0,d1               ; repeat count
	move.b  -1(a2,d2.w),d0      ; previous length
	bra.s   dyn_fill

dyn_rep_zero:
	cmp.w   #17,d0
	bne.s   dyn_rep_zero_long
	; Symbol 17: repeat zero 3..10 times.
	moveq   #3,d0
	bsr.w   read_bits
	addq.w  #3,d0
	move.w  d0,d1
	moveq   #0,d0
	bra.s   dyn_fill

dyn_rep_zero_long:
	; Symbol 18: repeat zero 11..138 times.
	moveq   #7,d0
	bsr.w   read_bits
	add.w   #11,d0
	move.w  d0,d1
	moveq   #0,d0

dyn_fill:
	subq.w  #1,d1
dyn_fill_loop:
	move.b  d0,0(a2,d2.w)
	addq.w  #1,d2
	dbra    d1,dyn_fill_loop
	bra.s   dyn_len_loop

dyn_len_done:
	; Build final literal/length tree and distance tree.
	lea     code_lens(pc),a0
	move.w  d3,d0
	lea     lit_tree(pc),a1
	bsr.w   build_tree

	lea     code_lens(pc),a0
	adda.w  d3,a0
	move.w  d4,d0
	lea     dist_tree(pc),a1
	bsr.w   build_tree

; --- Decode literals and LZ77 length/distance pairs ------------------------
decode_codes:
	lea     lit_tree(pc),a1
	bsr.w   decode_sym
	tst.w   d0
	bmi.w   inflate_err

	cmp.w   #256,d0
	blt.s   emit_literal
	beq.s   block_done

	; Length symbol 257..285.
	sub.w   #257,d0
	move.w  d0,d1               ; index 0..28
	add.w   d0,d0               ; word offset
	lea     len_base(pc),a0
	move.w  0(a0,d0.w),d2       ; base length
	lea     len_extra(pc),a0
	moveq   #0,d0
	move.b  0(a0,d1.w),d0       ; extra bits
	beq.s   got_len
	bsr.w   read_bits
	add.w   d0,d2               ; D2 = final match length

got_len:
	lea     dist_tree(pc),a1
	bsr.w   decode_sym
	tst.w   d0
	bmi.s   inflate_err

	move.w  d0,d1               ; distance index 0..29
	add.w   d0,d0               ; word offset
	lea     dist_base(pc),a0
	move.w  0(a0,d0.w),d3       ; base distance
	lea     dist_extra(pc),a0
	moveq   #0,d0
	move.b  0(a0,d1.w),d0       ; extra bits
	beq.s   got_dist
	bsr.w   read_bits
	add.w   d0,d3               ; D3 = final match distance

got_dist:
	; Copy D2 bytes from (A5 - D3) to A5 (byte-by-byte for overlaps).
	movea.l a5,a0
	moveq   #0,d0
	move.w  d3,d0
	suba.l  d0,a0
	subq.w  #1,d2
lz_copy:
	move.b  (a0)+,(a5)+
	dbra    d2,lz_copy
	bra.s   decode_codes

emit_literal:
	move.b  d0,(a5)+
	bra.s   decode_codes

block_done:
	move.w  (sp)+,d0            ; restore BFINAL
	tst.w   d0
	beq.w   block_loop

	; Return total bytes written = A5 - saved_start.
	movea.l (sp)+,a0
	move.l  a5,d0
	sub.l   a0,d0
	movem.l (sp)+,d1-d7/a0-a6
	rts

inflate_err:
	addq.l  #6,sp               ; discard BFINAL (2) + saved out start (4)
	moveq   #-1,d0
	movem.l (sp)+,d1-d7/a0-a6
	rts

; ---------------------------------------------------------------------------
; read_bits(D0.W = count 0..15) -> D0.L = extracted bits
; Preserves D1-D5, A0-A3, A5; updates D6, D7, A4.
; ---------------------------------------------------------------------------
read_bits:
	tst.w   d0
	beq.s   rb_zero
	movem.l d1-d2,-(sp)
	move.w  d0,d1               ; D1 = requested bit count

rb_fill:
	cmp.w   d1,d7
	bge.s   rb_extract
	moveq   #0,d2
	move.b  (a4)+,d2
	lsl.l   d7,d2
	or.l    d2,d6
	addq.w  #8,d7
	bra.s   rb_fill

rb_extract:
	moveq   #1,d2
	lsl.l   d1,d2
	subq.l  #1,d2               ; mask = (1 << count) - 1
	move.l  d6,d0
	and.l   d2,d0               ; result = D6 & mask
	lsr.l   d1,d6
	sub.w   d1,d7
	movem.l (sp)+,d1-d2
	rts

rb_zero:
	moveq   #0,d0
	rts

; ---------------------------------------------------------------------------
; build_tree(A0 = lengths[] bytes, D0.W = num_syms, A1 = HuffTree)
; HuffTree layout: 16 words counts[0..15], followed by word symbols[].
; Preserves D2-D7, A2-A6.
; ---------------------------------------------------------------------------
build_tree:
	movem.l d0-d5/a0-a3,-(sp)

	; Clear counts[0..15].
	movea.l a1,a2
	moveq   #15,d1
bt_clr:
	clr.w   (a2)+
	dbra    d1,bt_clr

	; Count bit lengths.
	move.w  d0,d1
	subq.w  #1,d1
	movea.l a0,a2
bt_cnt:
	moveq   #0,d2
	move.b  (a2)+,d2
	add.w   d2,d2
	addq.w  #1,0(a1,d2.w)
	dbra    d1,bt_cnt

	; Compute starting offsets offs[1..15] from counts[1..15].
	lea     bt_offs(pc),a3
	clr.w   (a3)                ; offs[0] = 0
	clr.w   2(a3)               ; offs[1] = 0
	moveq   #1,d1               ; len = 1..14
	moveq   #0,d2               ; running sum
bt_off_loop:
	move.w  d1,d3
	add.w   d3,d3
	add.w   0(a1,d3.w),d2       ; sum += counts[len]
	move.w  d2,2(a3,d3.w)       ; offs[len + 1] = sum
	addq.w  #1,d1
	cmp.w   #15,d1
	blt.s   bt_off_loop

	; Populate symbols[] at A1 + 32.
	lea     32(a1),a2           ; symbols[]
	moveq   #0,d1               ; sym = 0..num_syms-1
bt_sym_loop:
	cmp.w   d0,d1
	bge.s   bt_done
	moveq   #0,d2
	move.b  0(a0,d1.w),d2       ; len = lengths[sym]
	beq.s   bt_sym_next
	add.w   d2,d2               ; word index into offs[]
	move.w  0(a3,d2.w),d3       ; pos = offs[len]
	addq.w  #1,0(a3,d2.w)       ; offs[len]++
	add.w   d3,d3               ; word index into symbols[]
	move.w  d1,0(a2,d3.w)       ; symbols[pos] = sym
bt_sym_next:
	addq.w  #1,d1
	bra.s   bt_sym_loop

bt_done:
	movem.l (sp)+,d0-d5/a0-a3
	rts

; ---------------------------------------------------------------------------
; decode_sym(A1 = HuffTree) -> D0.W = decoded symbol (or -1 on error)
; Preserves D1-D5, A0-A3, A5; updates D6, D7, A4.
; ---------------------------------------------------------------------------
decode_sym:
	movem.l d1-d5/a2,-(sp)
	moveq   #0,d1               ; code = 0
	moveq   #0,d2               ; first = 0
	moveq   #0,d3               ; index = 0
	moveq   #1,d4               ; len = 1..15

ds_loop:
	moveq   #1,d0
	bsr.w   read_bits
	add.w   d1,d1
	or.w    d0,d1               ; code = (code << 1) | bit

	move.w  d4,d0
	add.w   d0,d0
	move.w  0(a1,d0.w),d5       ; count = counts[len]

	move.w  d1,d0
	sub.w   d5,d0               ; code - count
	cmp.w   d2,d0
	blt.s   ds_found            ; code < first + count

	add.w   d5,d3               ; index += count
	add.w   d5,d2               ; first += count
	add.w   d2,d2               ; first <<= 1
	addq.w  #1,d4
	cmp.w   #15,d4
	ble.s   ds_loop

	moveq   #-1,d0
	movem.l (sp)+,d1-d5/a2
	rts

ds_found:
	move.w  d1,d0
	sub.w   d2,d0               ; code - first
	add.w   d3,d0               ; + index
	add.w   d0,d0               ; word offset
	lea     32(a1),a2
	move.w  0(a2,d0.w),d0       ; symbols[index + code - first]
	movem.l (sp)+,d1-d5/a2
	rts

; ---------------------------------------------------------------------------
; RFC 1951 lookup tables
; ---------------------------------------------------------------------------
cl_order:
	dc.b    16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15
	even

len_base:
	dc.w    3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31
	dc.w    35,43,51,59,67,83,99,115,131,163,195,227,258

len_extra:
	dc.b    0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2
	dc.b    3,3,3,3,4,4,4,4,5,5,5,5,0
	even

dist_base:
	dc.w    1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193
	dc.w    257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577

dist_extra:
	dc.b    0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6
	dc.b    7,7,8,8,9,9,10,10,11,11,12,12,13,13
	even

err_msg:
	dc.b    'DEFLATE stream error',0
	even

; Raw RFC 1951 DEFLATE stream (162 bytes -> 221 bytes, dynamic Huffman + LZ77)
compressed_data:
	dc.b    $5c,$ce,$31,$4f,$c3,$30,$10,$05,$e0,$3d,$bf,$e2
	dc.b    $b1,$9b,$2a,$1d,$68,$0b,$1b,$2a,$ad,$18,$da,$05
	dc.b    $98,$d8,$2e,$f6,$99,$58,$b1,$ef,$a2,$73,$22,$e0
	dc.b    $df,$33,$20,$33,$b0,$be,$27,$bd,$f7,$5d,$75,$51
	dc.b    $d3,$4c,$b8,$1e,$77,$87,$be,$ef,$f1,$72,$3e,$62
	dc.b    $7b,$7f,$b7,$c5,$d3,$e9,$7c,$79,$7c,$3b,$21,$b0
	dc.b    $d7,$32,$1b,$d7,$aa,$06,$5b,$45,$92,$7c,$20,$09
	dc.b    $0a,$8f,$bb,$c3,$4d,$f7,$ba,$a8,$71,$c0,$90,$d5
	dc.b    $4f,$d5,$21,$a6,$2f,$0e,$78,$5e,$63,$2c,$24,$7f
	dc.b    $29,$49,$40,$f8,$16,$2a,$c9,$ff,$eb,$40,$39,$e3
	dc.b    $53,$6d,$da,$74,$97,$f7,$fd,$1e,$03,$f9,$e9,$d6
	dc.b    $38,$b2,$b1,$78,$ae,$68,$df,$30,$9e,$99,$16,$0e
	dc.b    $98,$47,$a3,$ca,$f5,$a1,$89,$5d,$93,$ba,$36,$ed
	dc.b    $7e,$6d,$9b,$ee,$67,$00
	even

; ---------------------------------------------------------------------------
; Scratch buffers & output
; ---------------------------------------------------------------------------
cl_lens:
	ds.b    20
code_lens:
	ds.b    320
bt_offs:
	ds.w    16
lit_tree:
	ds.w    16+288
dist_tree:
	ds.w    16+32
out_buf:
	ds.b    512
