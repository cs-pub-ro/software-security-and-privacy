# Demo 1 (Session 10) — A custom fuzzer finds a real memory bug

**What it shows:** a fuzzer is not magic. In ~100 lines of Python
(`fuzzer.py`) we build a **blackbox mutation fuzzer** — mutate a seed, run the
target, watch for a crash — and it finds a genuine **stack buffer overflow** in a
C parser. It also shows the **limit** of blackbox fuzzing: with no coverage
feedback it cannot reach a bug hidden behind a 4-byte token. That limit is
exactly what Demo 2 (a coverage-guided fuzzer) removes.

**Time:** ~20–25 minutes. **Ties to the slides:** this is the fuzzing *loop*
(generate → run → observe) with the *crash* as the oracle, and the
*dumb vs. coverage-guided* distinction made concrete.

## The target

`vuln-app/parse.c` — a toy "FZ record" parser with two planted, ASan-detectable
bugs at **different depths**:

| bug | where | trigger | who finds it |
|-----|-------|---------|--------------|
| **A** (shallow) | version-1 path | `len` byte > 16 → `memcpy` overflows `buf[16]` | this blackbox fuzzer, in < 1 s |
| **B** (deep) | version-2 path | the 4-byte token **`ROP!`** then `klen` > 8 → overflows `key[8]` | **not** this fuzzer — see Demo 2 |

The fuzzing build uses a **stack canary** (`-fstack-protector-all`) so an
overflow aborts loudly and *fast* (~1000 exec/s); we then reproduce the found
crash under **AddressSanitizer** for a precise report.

## Build & run

```sh
cd demo
bash demo1-custom-fuzzer/run-all.sh          # build image + run (default 60 s/phase)
TIME_BUDGET=20 bash demo1-custom-fuzzer/run-all.sh   # shorter
```

By hand:

```sh
docker build -f demo1-custom-fuzzer/Dockerfile -t sis-e10-demo1 .
docker run --rm --ulimit core=0 -e TIME_BUDGET=20 sis-e10-demo1
```

`--ulimit core=0`: a crashing build must not pipe a core dump to the host core
handler (keeps ASan from stalling).

## Expected result

```
[1/3] Fuzz the VULNERABLE parser  -> CRASH after a few dozen execs
[2/3] Reproduce -> AddressSanitizer: stack-buffer-overflow ... in parse_record
[3/3] Fuzz the PATCHED parser     -> thousands of execs, NO crash
RESULT: PASS
flag: SIS{a_hundred_line_fuzzer_finds_a_real_memory_bug}
```

## Guided walkthrough

1. **Read `fuzzer.py`** (it is short). The whole fuzzer is: *pick a seed, mutate
   it (bit flips / byte sets / grow / shrink), run the target, is the exit a
   crash?* No coverage, no cleverness.
2. **Run it.** It crashes the vulnerable parser in well under a second, and
   AddressSanitizer points at the exact `memcpy` and the overflowed `buf`.
3. **Note what it does *not* find.** It never reaches Bug B: that path only opens
   after the input contains `ROP!`, and a blackbox fuzzer gets **no feedback** for
   getting 1, 2 or 3 of those bytes right — so it would have to produce all four
   at once (~1 in 4 billion). Hold that thought for Demo 2.
4. **Fuzz the fix.** `parse_fixed.c` bounds every copy; the same fuzzer runs
   thousands of executions and finds nothing.

## Files

- `fuzzer.py` — the ~100-line blackbox mutation fuzzer
- `Dockerfile` — gcc toolchain; builds the vulnerable + patched + ASan targets
- `fuzz.sh` — in-container driver (fuzz vuln, reproduce, fuzz fixed, verdict)
- `run-all.sh` — host wrapper (build + run)
- `solution/` — the reference: craft both triggers by hand, confirm under ASan

## ⚠️ Safety

The vulnerable binary is built and crashed **only inside the throwaway
container** (`--rm`). Nothing escapes it. Classroom use only.
