#!/bin/bash
# Run after a fresh `mehc build -F`, from anywhere inside the checkout.
set -euo pipefail
cd "$(dirname "$0")/.."
smoke_dir=$(mktemp -d "${TMPDIR:-/tmp}/meh68-smoke.XXXXXX")
trap 'rm -rf "$smoke_dir"' EXIT

expect_failure() {
	if "$@" >"$smoke_dir/stdout" 2>"$smoke_dir/stderr"; then
		printf 'Expected failure: %s\n' "$*" >&2
		exit 1
	fi
	if [[ ! -s "$smoke_dir/stdout" && ! -s "$smoke_dir/stderr" ]]; then
		printf 'Missing error message: %s\n' "$*" >&2
		exit 1
	fi
}

./asm68 --help >"$smoke_dir/asm-help"
./dis68 --help >"$smoke_dir/dis-help"
./run68 --help >"$smoke_dir/run-help"
for source in examples/*.asm; do
	./asm68 -o "$smoke_dir/example.bin" "$source"
	./dis68 -o "$smoke_dir/example.asm" "$smoke_dir/example.bin"
	test -s "$smoke_dir/example.bin"
	test -s "$smoke_dir/example.asm"
done

printf 'start: nop\n' >"$smoke_dir/one.asm"
printf 'bra.s start\nrts\n' >"$smoke_dir/two.asm"
printf '\x4e\x71\x60\xfc\x4e\x75' >"$smoke_dir/expected.bin"
./asm68 -o "$smoke_dir/actual.bin" "$smoke_dir/one.asm" "$smoke_dir/two.asm"
cmp "$smoke_dir/expected.bin" "$smoke_dir/actual.bin"
./asm68 --out "$smoke_dir/long-option.bin" "$smoke_dir/one.asm" "$smoke_dir/two.asm"
cmp "$smoke_dir/expected.bin" "$smoke_dir/long-option.bin"
./asm68 "$smoke_dir/one.asm" >"$smoke_dir/hexdump"
test -s "$smoke_dir/hexdump"
./dis68 "$smoke_dir/actual.bin" >"$smoke_dir/listing.asm"
./dis68 --out "$smoke_dir/file.asm" "$smoke_dir/actual.bin"
cmp "$smoke_dir/listing.asm" "$smoke_dir/file.asm"
./asm68 -o "$smoke_dir/roundtrip.bin" "$smoke_dir/file.asm"
cmp "$smoke_dir/expected.bin" "$smoke_dir/roundtrip.bin"

printf 'moveq #128,d0\n' >"$smoke_dir/bad.asm"
printf 'keep this output\n' >"$smoke_dir/preserved.bin"
cp "$smoke_dir/preserved.bin" "$smoke_dir/preserved-copy.bin"
expect_failure ./asm68 -o "$smoke_dir/preserved.bin" "$smoke_dir/bad.asm"
cmp "$smoke_dir/preserved.bin" "$smoke_dir/preserved-copy.bin"
expect_failure ./asm68
expect_failure ./dis68
expect_failure ./asm68 "$smoke_dir/missing.asm"
expect_failure ./dis68 "$smoke_dir/missing.bin"
expect_failure ./asm68 -o "$smoke_dir/missing/output.bin" "$smoke_dir/one.asm"
expect_failure ./dis68 -o "$smoke_dir/missing/output.asm" "$smoke_dir/actual.bin"

printf 'add.l d1,d0\nrts\n' >"$smoke_dir/add.asm"
./run68 -r d0=20,d1=22 "$smoke_dir/add.asm" >"$smoke_dir/run-out"
grep -q 'D0: 0000002A' "$smoke_dir/run-out"
printf 'help fake\na $1000 moveq #7,d0\na $1002 rts\ng\nd0\nq\n' | ./run68 -i >"$smoke_dir/repl-out"
grep -q 'auto-incrementing' "$smoke_dir/repl-out"
grep -q 'dec=7' "$smoke_dir/repl-out"
./run68 examples/inflate.asm >"$smoke_dir/inflate-out"
grep -q 'RFC 1951 DEFLATE decompressor running in meh68!' "$smoke_dir/inflate-out"
./run68 examples/crc32.asm >"$smoke_dir/crc32-out"
grep -q 'CBF43926' "$smoke_dir/crc32-out"
./run68 examples/sieve.asm >"$smoke_dir/sieve-out"
grep -q 'D0: 00000036' "$smoke_dir/sieve-out"
./run68 -r d0=1071,d1=462 examples/gcd.asm >"$smoke_dir/gcd-out"
grep -q 'GCD(1071, 462) = 21, LCM = 23562' "$smoke_dir/gcd-out"
./run68 --preset amiga examples/amiga_raster.asm >"$smoke_dir/amiga-out"
grep -q 'Amiga raster advanced 5 times' "$smoke_dir/amiga-out"
printf 'CLI smoke tests passed.\n'
