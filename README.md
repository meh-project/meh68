# meh68

A Motorola 68000 assembler and disassembler, written in
[Meh](https://github.com/Urethramancer/meh).

Ported from the Go project
[Urethramancer/m68k](https://github.com/Urethramancer/m68k). The two tools
share the `m68k` backend module, so the opcode, addressing-mode and size
definitions live in one place.

## Tools

| Tool | Description |
|------|-------------|
| `asm68` | Assembles MC68000 source into a flat big-endian binary |
| `dis68` | Disassembles a flat big-endian binary back into assembly |

## Build

```sh
mehc build
```

This produces `asm68` and `dis68` in the project directory.

## Usage

```sh
asm68 -o output.bin input.asm      # assemble to a file
asm68 input.asm                    # assemble and hexdump to stdout
asm68 -o output.bin part1.asm part2.asm

dis68 input.bin                    # disassemble to stdout
dis68 input.bin output.asm         # disassemble to a file
```

## Assembler features

- Full MC68000 instruction set, including all 12 standard addressing modes
- Labels, forward references and automatic PC-relative encoding
- `SP` alias for `A7` in operands and register lists
- Directives: `.org`, `dc.b`, `dc.w`, `dc.l`, `ds.b`, `ds.w`, `ds.l`, `even`
- Comment syntax: `;` and `*`
- Multi-pass sizing with label stabilisation

## Disassembler features

- Linear sweep followed by control-flow analysis
- Automatic labels: `sub_XXXX` for subroutine targets, `loc_XXXX` for branches
- PC-relative operands resolved to bare label references
- Data regions emitted as even-aligned `dc.b` lines, with zero runs collapsed
  into `ds.l`/`ds.w`/`ds.b`
- Big-endian input (native M68k byte order)

The assembler and disassembler are designed to round-trip: assembling,
disassembling and reassembling a program produces the same bytes.

## Testing

```sh
mehc test tests
```

The test suites cover the backend helpers, the assembler encoders, the
disassembler decoders and round-trip reassembly. Output has been verified
byte-for-byte against the Go reference.

## Project layout

```
m68k/           Shared opcode, addressing-mode, size and byte helpers
assembler/      Assembler engine
disassembler/   Disassembler engine
cmd/asm68/      Assembler CLI
cmd/dis68/      Disassembler CLI
tests/          Backend, assembler, disassembler and round-trip tests
examples/       Example assembly programs
```

## Licence

MIT — see [LICENSE](LICENSE). Derived from `github.com/Urethramancer/m68k`,
copyright Ronny Bangsund.
