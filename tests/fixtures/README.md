# MC68000 encoding coverage

`mc68000.tsv` stores literal expected big-endian bytes, grouped by instruction
family. The tests read this file; they do not calculate expected opcodes with
assembler or backend helpers. A literal `\n` in a source column denotes a newline.

## Independent reference

The 2,673 cases were assembled independently with vasm 2.0f, M68k backend 2.8c,
Motorola syntax 3.19f, from
[vasm-mirror commit a13e7e7](https://github.com/mbitsnbites/vasm-mirror/tree/a13e7e728a3dd5a9ba468bf479119e0bc23e70fd).
The downloaded master archive had SHA-256
`d8724fc5ba711abf7716f9b6a62ed79b4d315027d218b4fab3689c7be9756f7e`.
The reference executable was built outside this repository using
`make CPU=m68k SYNTAX=mot` and run separately for each case:

```sh
vasmm68k_mot -m68000 -nodpc -no-opt -Fbin -quiet -o expected.bin case.asm
```

Only these dialect translations were necessary:

- Indent instructions; leave labels at the start of their lines.
- For generic immediate ADD/SUB/AND/OR, use the corresponding explicit immediate
  mnemonic. Meh retains these generic aliases.
- Use `moveq #1,d7` for the `move.l #1,d7` optimisation case.
- Vasm binary sections interpret numeric PC operands as absolute target addresses.
  Add the extension-word address (2, or 4 for MOVEM and static BTST) to Meh's
  numeric displacement when preparing reference input. Symbolic branch targets
  require no translation.

The instruction inventory was checked against Table A-3 (printed pages A-12–A-13)
and the individual instruction formats and effective-address tables in section 4
of the [Motorola programmer's reference manual](https://www.nxp.com/docs/en/reference-manual/M68000PRM.pdf).
Only MC68000 forms apply: the manual also describes later processors.
In particular, CMPM uses postincrement operands (4-81); memory shifts/rotates
use operation bits 10–9 (AS/LS/RO/ROX entries); MOVEM reverses all sixteen mask
bits for predecrement (4-128–4-130); MOVEP has four direction/size forms
(4-131 onwards). Dynamic BTST permits an immediate effective address (4-62),
while static BTST does not (4-63). A branch byte of `$FF` is a displacement of
−1 on this processor, rather than a later CPU's long-branch marker.

Existing expectations corrected with these formats include `lsl.w (a0)` =
`e3d0`, `movem.w d0-d3,-(a7)` = `48a7f000`, and the invalid ADDI-to-An case.
Decoder expectations also correct EXG versus AND, CLR size, NOT addressing and
MOVEM's reversed mask. Supplementary boundary tests contain manually derived
literal bytes for fields that vasm restricts more narrowly, including an
8-bit static bit-number field of 255.

## Coverage matrix

The address profiles exercise D0/D7, A0/A7, indirect, postincrement,
predecrement, signed 16-bit displacement, signed 8-bit brief index, address
and data index registers, both index widths, absolute word/long, PC
displacement/index and immediate operands wherever the instruction permits.
Both register extremes and displacement extremes are represented. MOVE's
source/destination extension ordering also has dedicated regressions.

| Family | Forms and sizes |
| --- | --- |
| MOVE, MOVEA, MOVEQ | B/W/L, W/L, signed 8-bit quick field; immediate extensions and SP alias |
| ADD/SUB, ADDA/SUBA | B/W/L in both directions; W/L address arithmetic |
| ADDI/SUBI/CMPI/ANDI/ORI/EORI | B/W/L; data alterable destinations; immediate before EA extensions |
| ADDQ/SUBQ | B/W/L, counts 1/8, word/long address destinations |
| ADDX/SUBX | B/W/L, register and paired predecrement |
| AND/OR/EOR | B/W/L, both legal directions and generic immediate aliases |
| CMP/CMPA/CMPM | B/W/L, W/L address comparison, paired postincrement |
| MULU/MULS/DIVU/DIVS/CHK | Word sources in every data EA profile |
| CLR/NEG/NEGX/NOT/TST | B/W/L, every data alterable profile |
| EXT/SWAP/NBCD/TAS/EXG | Both EXT sizes; fixed sizes and register combinations |
| ASL/ASR/LSL/LSR/ROL/ROR/ROXL/ROXR | B/W/L register forms, immediate/register counts, word memory forms |
| BTST/BCHG/BCLR/BSET | Static/dynamic, long registers and byte memory; read-only PC forms for BTST |
| ABCD/SBCD | Register and paired predecrement |
| MOVEM | W/L, both directions, single/mixed/full register lists and reversed predecrement masks |
| MOVEP | W/L, both directions, signed displacement limits |
| LEA/PEA/JMP/JSR | Every control EA profile |
| Bcc/BRA/BSR, DBcc, Scc | All condition codes; short/word branches, both register extremes, data alterable Scc |
| Status and stack | SR, CCR, USP; immediate logic; LINK/UNLK |
| System | RESET/NOP/ILLEGAL/STOP/TRAP/TRAPV/RTE/RTR/RTS |

Every single-instruction fixture also checks decoder extension consumption and
that the decoded operands assemble legally. Every fixture runs through the
full assembler → disassembler → assembler round trip. Separate tests cover
invalid counts/sizes/modes, adjacent numeric overflows, branch boundaries,
undefined and duplicate symbols, forward/backward references, EQU aliases and
cycles, non-zero bases, origins, padding, comments, quotes and malformed input.
These checks establish the listed coverage; they are not an exhaustive test of
all possible source programs or arbitrary binary control-flow graphs.
