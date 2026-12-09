#!/bin/bash
# Demo 1 reference solution -- deterministic proof the bugs are real.
#
# The fuzzer finds Bug A by chance; here we CRAFT the triggering inputs by hand
# (knowing the format) and show AddressSanitizer catching each one. Bug B is the
# magic-gated path the blackbox fuzzer cannot reach -- but once you know the
# magic (0xC0FFEE42), it is trivial to trigger.
set -u
cd /work 2>/dev/null || cd "$(dirname "$0")/.."
TARGET=./target_asan
[ -x "$TARGET" ] || TARGET=./target
[ -x "$TARGET" ] || { echo "build target first (see README)"; exit 2; }
export ASAN_OPTIONS=detect_leaks=0:exitcode=99:abort_on_error=0

run() {   # $1 = label, $2 = file
    echo "### $1"
    xxd "$2" | head -3
    # Capture to a file first: piping ASan straight into `head` makes ASan loop
    # when head closes the pipe early.
    timeout 20 $TARGET "$2" >/tmp/asan.txt 2>&1 || true
    grep -E "ERROR: AddressSanitizer|overflows this variable|parse_record" \
        /tmp/asan.txt | head -4
    echo
}

tmp=$(mktemp -d)

# Bug A: version 1, length byte = 0x40 (64) but buf is only 16 -> overflow.
#   FZ | ver=1 | type='A' | len=0x40 | 64 payload bytes
printf 'FZ\x01\x41\x40' > "$tmp/bugA"
head -c 64 /dev/zero | tr '\0' 'A' >> "$tmp/bugA"
run "Bug A -- shallow stack overflow (version-1 path)" "$tmp/bugA"

# Bug B: version 2, type 'K', token "ROP!" at offsets 5-8, klen=0x40.
#   FZ | ver=2 | 'K' | len(unused) | R O P ! | klen=0x40 | 64 bytes
printf 'FZ\x02\x4b\x00ROP!\x40' > "$tmp/bugB"
head -c 64 /dev/zero | tr '\0' 'B' >> "$tmp/bugB"
run "Bug B -- deep overflow behind the \"ROP!\" token" "$tmp/bugB"

rm -rf "$tmp"
echo "Both planted bugs reproduce under AddressSanitizer."
