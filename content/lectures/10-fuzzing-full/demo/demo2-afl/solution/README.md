# Demo 2 — Reference Solution

The "application" is `../../vuln-app/parse.c`; the "solution" is **coverage-guided
fuzzing reaching both bugs**, especially the deep one that Demo 1 could not.
`../afl.sh` runs AFL++ and `../classify.py` labels each crash.

## The two bugs and how AFL reaches them

| bug | path | gate | how AFL gets there |
|-----|------|------|--------------------|
| **A** (shallow, `buf`) | version 1 | length byte > 16 | trivial — one mutation makes the length big |
| **B** (deep, `key`) | version 2 | token **`ROP!`** at offsets 5–8, then `klen` > 8 | **coverage**: each correct byte of `ROP!` is a new edge, kept and extended |

## Why coverage changes everything

The gate is written as four separate byte comparisons:

```c
if (size >= 10 && data[5]=='R' && data[6]=='O' && data[7]=='P' && data[8]=='!')
```

Each `&&` compiles to its own conditional branch. When AFL flips `data[5]` to
`'R'`, execution takes a **new edge** into the next check — AFL's instrumentation
sees new coverage, saves that input, and mutates from there. So the four bytes
are discovered **one at a time** (4 × ~256 tries) instead of **all at once**
(256⁴ ≈ 4 billion). That is the entire difference between Demo 1 and Demo 2.

> Real targets rarely spell `ROP!`. When the gate is a single multi-byte compare
> (`x == 0xC0FFEE42`) or a checksum, plain coverage stalls — which is why AFL++
> adds **CMPLOG / input-to-state** and **laf-intel** to split such comparisons,
> and why **hybrid fuzzing** (Demo talk track: Driller, QSYM) calls a solver.

## Verify

```sh
cd ..
./run-all.sh                 # RESULT: PASS, reached Bug A and Bug B
RUN_TIME=180 ./run-all.sh    # give it more time on a slow/loaded host
```

## Reproduce a specific crash

```sh
# inside the container, after a run:
python3 classify.py out/default/crashes/id:*          # label each crash A/B/?
ASAN_OPTIONS=detect_leaks=0:abort_on_error=0 ./target_asan out/default/crashes/id:000000,*
```

(We classify by bytes because re-running under ASan is flaky in some
container/overlayfs setups; the byte oracle is exact and always available.)

## Going further (optional)

- Add a **dictionary** (`-x`) containing `ROP!` and watch Bug B fall almost
  instantly — dictionaries are the cheap way to feed a fuzzer known tokens.
- Turn on **CMPLOG** (`-c`) and change the gate to a 4-byte integer magic; see
  input-to-state crack it where plain coverage could not.
- Add this `afl-fuzz` run to CI with a time budget — the OSS-Fuzz model.
