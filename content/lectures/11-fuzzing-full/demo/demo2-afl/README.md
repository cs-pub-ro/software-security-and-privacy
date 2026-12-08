# Demo 2 (Session 10) — AFL++ reaches the bug a blackbox fuzzer can't

**What it shows:** the same vulnerable parser as Demo 1, now fuzzed by **AFL++**,
a well-established **coverage-guided** fuzzer. Because AFL++ instruments the
target and keeps any input that reaches **new code**, it does what the blackbox
fuzzer could not: it **walks through the `ROP!` token gate one byte at a time**
and reaches the **deep** bug.

**Time:** ~20–25 minutes. **Ties to the slides:** this is *greybox / coverage-guided*
fuzzing (the AFL lineage), the *fork server*, *sanitizers as the oracle*, and the
whole point that **coverage feedback beats blind mutation**.

## The idea in one line

> Demo 1 had to *guess* four bytes at once (≈1 in 4 billion). AFL++ gets a new
> coverage edge for **each** byte of `ROP!` it gets right, so it discovers the
> token incrementally — in seconds, not eons.

## Build & run

```sh
cd demo
bash demo2-afl/run-all.sh                 # build image + fuzz (default 90 s)
RUN_TIME=120 bash demo2-afl/run-all.sh    # fuzz longer
```

By hand:

```sh
docker build -f demo2-afl/Dockerfile -t sis-e10-demo2 .
docker run --rm --ulimit core=0 -e RUN_TIME=90 sis-e10-demo2
```

`--ulimit core=0`: the host sends core dumps to an external handler; disabling
cores keeps crashing ASan runs from stalling. Inside, AFL runs with
`AFL_I_DONT_CARE_ABOUT_MISSING_CRASHES=1` for the same reason.

## What the container does

1. Builds two instrumented binaries:
   - `target_afl` — `afl-clang-fast` coverage instrumentation **+ AddressSanitizer**
     (the fuzz target),
   - `target_asan` — a clean `clang -fsanitize=address` build, for reproducing.
2. Runs `afl-fuzz -i seeds -o out -m none -V <RUN_TIME> -- ./target_afl @@`.
3. **Classifies every crash** by its bytes (`classify.py`, mirroring `parse.c`)
   and reports whether AFL reached the shallow bug (`buf`) and the **deep** bug
   (`key`, behind `ROP!`).

## Expected result

```
[1/3] Fuzzing with afl-fuzz ...
[2/3] Crashes found: N
[3/3] >>> DEEP bug (Bug B -- overflows 'key', behind the "ROP!" token)
      >>> SHALLOW bug (Bug A -- overflows 'buf', version-1 path)
  reached Bug A (buf)  : yes
  reached Bug B (key)  : YES -- walked the token gate
RESULT: PASS
flag: SIS{coverage_guided_fuzzing_walks_through_the_gate}
```

(If a short run only reaches Bug A, the script prints `RESULT: PARTIAL` and
suggests `-e RUN_TIME=180`.)

## Guided walkthrough

1. **Start the fuzzer.** Watch the AFL output: executions/sec (the fork server at
   work), corpus growth, and **coverage climbing** as it discovers new paths.
2. **Why it gets further than Demo 1.** Open `parse.c`: the deep path is
   `data[5]=='R' && data[6]=='O' && data[7]=='P' && data[8]=='!'`. Each `&&` is a
   branch, so matching one more byte of `ROP!` lights up a **new edge** — AFL
   keeps that input and builds on it. The blackbox fuzzer got nothing for a
   partial match.
3. **Read the verdict.** AFL reached **both** bugs; the deep one was unreachable
   for Demo 1. That gap *is* the lesson.
4. **Scale it up (talk track).** This is exactly how **OSS-Fuzz** runs AFL++ /
   libFuzzer continuously on 1000+ projects, and how **syzkaller** fuzzes the
   kernel — the same loop, parallelized in CI.

## Note on seeds

`seeds/seed_v2` is a *valid* version-2 record with the **wrong** token — a normal
starting corpus. AFL's job is to discover the real token. (A blackbox fuzzer
starting from the very same seed still cannot, for the reason in step 2.)

## Files

- `Dockerfile` — AFL++ + clang/LLVM + compiler-rt; builds the two targets
- `afl.sh` — in-container driver (fuzz, classify crashes, verdict)
- `classify.py` — byte-level crash oracle (which bug was reached)
- `run-all.sh` — host wrapper (build + run)
- `solution/` — how AFL defeats the gate, and the per-bug mapping

## ⚠️ Safety

All building and crashing happens **inside the throwaway container** (`--rm`).
The parser is deliberately vulnerable; nothing here is production code.
Classroom use only.
