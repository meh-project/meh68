# meh68 Examples

All examples assemble cleanly with `asm68`, disassemble with `dis68`, and (except
`full.asm`, which is an encoding/addressing-mode showcase) run directly in `run68`.

| File | Description | Run command |
|------|-------------|-------------|
| `hello.asm` | Copy a string to `$2000` and print it via `TRAP #15` | `./run68 examples/hello.asm` |
| `main.asm` | Minimal arithmetic and memory write (`12 + 7 = 19` at `$2000`) | `./run68 examples/main.asm` |
| `fibonacci.asm` | Compute and print the first 16 Fibonacci numbers (`D0 = 610`) | `./run68 examples/fibonacci.asm` |
| `bubblesort.asm` | In-place signed 16-bit bubble sort with printed output | `./run68 examples/bubblesort.asm` |
| `gcd.asm` | Euclidean GCD & LCM taking optional inputs in `D0`/`D1` | `./run68 -r d0=1071,d1=462 -d examples/gcd.asm` |
| `sieve.asm` | Sieve of Eratosthenes for all 54 primes up to 256 | `./run68 examples/sieve.asm` |
| `crc32.asm` | Standard IEEE 802.3 CRC-32 (`$CBF43926` for `"123456789"`) | `./run68 examples/crc32.asm` |
| `inflate.asm` | Full RFC 1951 DEFLATE decompressor (stored, fixed & dynamic Huffman + LZ77) | `./run68 examples/inflate.asm` |
| `amiga_raster.asm` | Amiga `$DFF006` / `$BFE001` polling using `--preset amiga` | `./run68 --preset amiga examples/amiga_raster.asm` |
| `full.asm` | MC68000 addressing modes & instruction encoding showcase | `./asm68 -o /tmp/full.bin examples/full.asm && ./dis68 /tmp/full.bin` |

## Debugging an example interactively

Start `run68` in monitor mode (`-i`) to step, inspect registers, set breakpoints,
or dump memory:

```sh
./run68 -i examples/inflate.asm
```

Inside the monitor:
- `d` — disassemble from `PC`
- `t 5` — single-step 5 instructions
- `b $100c` / `g` — set a breakpoint and run
- `d0` — inspect `D0` in hex, decimal, and binary
- `help <command>` — detailed help for any command (e.g. `help fake`, `help trap15`)
