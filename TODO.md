# TODO

## MC68020 support
- Add full MC68020 instruction set support across assembler (`asm68`), disassembler (`dis68`), and runner (`run68` / `vm`).
- Add a CLI flag (e.g. `--68020` / `--cpu 68020`) to enable 68020 mode; keep strict MC68000 as the default so 68000-only code blocks can be verified without accidentally emitting or running 68020 instructions.
