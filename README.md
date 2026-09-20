# meh68

A Motorola 68000 assembler and disassembler, written in [Meh](https://github.com/Urethramancer/meh).

Ported from the Go project [Urethramancer/m68k](https://github.com/Urethramancer/m68k);
the assembler and disassembler share the `m68k` backend module so opcode,
addressing-mode and size definitions live in one place.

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

## Testing

```sh
mehc test
```

## Project layout

```
m68k/           Shared opcode, addressing-mode, size and byte helpers
assembler/      Assembler engine
disassembler/   Disassembler engine
cmd/asm68/      Assembler CLI
cmd/dis68/      Disassembler CLI
tests/          Round-trip and integration tests
examples/       Example assembly programs
```

## Licence

MIT — see [LICENSE](LICENSE). Derived from `github.com/Urethramancer/m68k`,
copyright Ronny Bangsund.
