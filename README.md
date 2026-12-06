# meh68

An original Motorola MC68000 assembler, disassembler, and VM/debugger written in
[Meh](https://github.com/Urethramancer/meh), ported from
[Urethramancer/m68k](https://github.com/Urethramancer/m68k).
`asm68` produces flat, big-endian binaries; `dis68` produces assembly text;
`run68` executes binaries or assembly source directly or in an interactive
Action Replay-style monitor. All three tools share the `m68k` opcode,
addressing-mode and byte helpers.

## Build

Use Meh **v0.85.0**, the verified toolchain for this checkout:

```sh
mehc --version
mehc build -F
```

The root `mehkfile` builds fresh `asm68`, `dis68`, and `run68` executables in the project
directory. On Darwin/arm64 the default backend emits ARM64 directly; set
`MEH_BACKEND=llvm` to select LLVM explicitly. No compiler changes are required.

## Usage

```sh
./asm68 -o output.bin input.asm
./asm68 input.asm                         # hexdump to stdout
./asm68 --out output.bin part1.asm part2.asm

./dis68 input.bin                         # assembly to stdout
./dis68 -o output.asm input.bin

./run68 input.asm                         # assemble, run, and show register table
./run68 -r d0=10,d1=4 -d -b input.bin     # pre-set registers, show decimal & binary
./run68 -i input.asm                      # interactive Action Replay-style monitor
./run68                                   # start monitor directly
```

Multiple assembly inputs are concatenated in order and share one symbol table.
Both tools accept `--help` and `--out` as the long form of `-o`. Errors produce
a non-zero exit status and an error message on stderr. Assembly completes
before an output file is opened, so invalid source does not replace that file.

## Assembly dialect

The complete original MC68000 instruction inventory is supported, including
CMPM, ROXL and ROXR. Later CPU extensions, macros, relocatable objects and
linking are outside this project's scope. Invalid instruction sizes, operand
counts, addressing combinations and unrepresentable numeric fields are rejected.

- Mnemonics, registers, labels and EQU names are case insensitive. Registers
  are D0–D7 and A0–A7; SP aliases A7, including in MOVEM lists. Condition aliases
  HS/LO are accepted alongside CC/CS, and DBRA aliases DBF.
- Constants use decimal, `$` or `0x` hexadecimal, `%` binary, and optional minus
  signs. Immediate operands start with `#`. Character immediates support common
  escapes, hexadecimal escapes and up to three octal digits. Byte, word and
  long data fields accept signed values or unsigned bit patterns of their width;
  MOVEQ, quick counts, trap vectors and displacements have their own limits.
- Most unsized data instructions default to word size. Fixed-size instructions
  accept their architectural size where applicable. `.s` is a short-branch
  suffix; long branches are unavailable on the original MC68000.
- Generic `move.l #n,Dn` (and unsized immediate MOVE) uses MOVEQ for −128…127.
  Generic immediate ADD/SUB uses ADDQ/SUBQ for counts 1…8 and immediate forms
  otherwise. Explicit ADDI/SUBI and ADDA/SUBA preserve their named operations.
- Addressing includes register direct, `(An)`, `(An)+`, `-(An)`, `disp(An)`,
  `disp(An,Xn.w/l)`, `($address).w/l`, `(disp,pc)`, and `disp(pc,Xn.w/l)`.
  The `(disp,An)` spelling is also accepted. Numeric PC displacements are
  offsets from their extension word, rather than absolute target addresses.
- Labels end with `:`. Bare source labels use PC-relative addressing when legal
  and in range, otherwise absolute long addressing. Bare JMP/JSR labels retain
  absolute long addressing. `label(pc)` and `label(pc,Xn.w/l)` explicitly request
  PC-relative addressing. Forward/backward labels and non-zero library base
  addresses settle through sizing passes.
- `name equ expr` (as well as `.equ` and `name: equ expr`) defines a constant
  or alias, including forward aliases and label references. Constant and symbol
  expressions support unary and binary `+`/`-` (e.g. `SIZE equ end-start`,
  `-FOO(a0)`, `target+2(pc)`, `(target).w`/`.l`, and bare `EQU` absolute
  addresses). Duplicate definitions, undefined references, cycles and unstable
  sizing are errors.
- Directives are `org`/`.org`, `dc.b/w/l`, `ds.b/w/l` and `even`/`.even`.
  Data directives also accept a leading dot. Quoted data contributes its raw
  bytes, including commas, colons and semicolons. Each `dc.b` directive pads an
  odd byte count with zero; `ds.b` reserves exactly its count. `even` pads an
  odd logical address. Reserve counts must be non-negative and fit the output
  address range.
- A leading `org` sets the starting logical address without padding. A
  mid-program forward `org` zero-pads the gap so flat binary offsets stay
  aligned with logical addresses (matching `vasmm68k_mot -Fbin`); backwards
  `org` is rejected. Flat output contains no load-address metadata. The
  library's `Assemble` base address provides the initial logical address; the
  CLI starts at zero.
- `;` begins a comment outside quotes; a line whose first non-space character
  is `*` is a comment.

## Disassembly

`dis68` combines a linear sweep with control-flow analysis. It names branch and
subroutine targets `loc_XXXX` and `sub_XXXX`, emits data as directives, and
collapses zero runs into reserve directives. PC references retain their encoding
and use labels for suitable targets within the binary. Absolute word addresses
and references outside the binary retain numeric operands.

The encoding corpus round-trips byte for byte. Code/data inference is heuristic;
flat binaries do not describe entry points, origins or data boundaries, so an
arbitrary binary may require editing its disassembly before reassembly.

## Verification

```sh
mehc test tests
bash tests/smoke.sh                       # after the fresh default build
MEH_BACKEND=llvm mehc test tests
MEH_BACKEND=llvm mehc build -F
bash tests/smoke.sh                       # exercise the fresh LLVM CLIs
```

The backend, assembler, disassembler and round-trip suites run on both the
Darwin/arm64 default and LLVM backends. Tests are self-contained and require no
reference assembler or network access. They include **2,673 independently
assembled encoding fixtures**, organised by instruction family, decoder
extension-length checks, round trips, numeric boundaries and invalid-input
regressions. The CLI smoke script checks examples, multiple source files,
stdout/file output, errors and preservation of an existing file on failure.

See the [coverage matrix and reference notes](tests/fixtures/README.md) for the
Motorola manual, vasm provenance, legal addressing profiles and corrected old
expectations. Round trips supplement those independent encoding checks.

## Project layout

```text
m68k/           Shared opcode, addressing-mode, size and byte helpers
assembler/      Parser, sizing passes, validation and instruction encoders
disassembler/   Decoders and code/data analysis
cmd/asm68/      Assembler CLI
cmd/dis68/      Disassembler CLI
tests/          Unit suites, independent fixtures and CLI smoke script
examples/       Example assembly programs
```

## Licence

MIT — see [LICENSE](LICENSE). Derived from `github.com/Urethramancer/m68k`,
copyright Ronny Bangsund.
