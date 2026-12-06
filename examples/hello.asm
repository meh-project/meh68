; hello.asm — Copy "Hello, World!" to $2000 and print it via TRAP #15.
;
; Demonstrates: lea, byte-copy loop, host TRAP #15 string output, clean rts.
; Run: ./run68 examples/hello.asm

	org     $1000

start:
	lea     message(pc),a0      ; source pointer
	lea     $2000.w,a1          ; destination pointer

copy:
	move.b  (a0)+,d0            ; load next byte
	move.b  d0,(a1)+            ; store it
	bne.s   copy                ; loop until NUL terminator

	lea     $2000.w,a1          ; point A1 at copied NUL-terminated string
	moveq   #14,d0              ; TRAP #15 task 14: print string + newline
	trap    #15
	rts

message:
	dc.b    'Hello, World!',0
	even
