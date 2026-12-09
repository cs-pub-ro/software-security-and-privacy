# Session 10 (Fuzzing) — Demos

Two demos that fuzz **the same deliberately vulnerable C component** and show the
single most important idea in modern fuzzing: **coverage feedback beats blind
mutation**. Everything builds and runs **inside throwaway containers**.

| # | demo | tool | what it teaches |
|---|------|------|-----------------|
| 1 | [`demo1-custom-fuzzer/`](demo1-custom-fuzzer/) | a ~100-line **custom** blackbox mutation fuzzer (Python) | a fuzzer is just *mutate → run → watch for a crash*; it finds a real bug — but **cannot** reach a bug behind a multi-byte token |
| 2 | [`demo2-afl/`](demo2-afl/) | **AFL++** (a well-established coverage-guided fuzzer) | instrumentation + the **coverage loop** walk through that token gate and reach the **deep** bug |

Each demo is a self-contained ~20–25-minute walk-through with its own `README.md`
and `solution/`.

## The shared specimen

Both demos target `vuln-app/parse.c`, a toy **"FZ record"** parser with two
planted, memory-safety bugs at different depths:

| bug | path | gate | overflows |
|-----|------|------|-----------|
| **A** (shallow) | version 1 | a length byte > 16 | `buf[16]` |
| **B** (deep) | version 2 | the 4-byte token **`ROP!`**, then `klen` > 8 | `key[8]` |

The **story across the two demos**: the blackbox fuzzer (Demo 1) finds **Bug A**
in under a second but never reaches **Bug B** — the token gate gives it no partial
credit. AFL++ (Demo 2), guided by **coverage**, discovers the token **one byte at
a time** and reaches **Bug B**. `parse_fixed.c` is the bounds-checked fix both
demos can be re-pointed at.

This ties straight to the lecture: the fuzzing **loop**, **sanitizers** as the
oracle, **dumb vs. coverage-guided (greybox)**, and why **ROP** matters — the
overflow a fuzzer finds is the **memory-corruption foothold** a ROP chain needs.

## Build & run everything

```sh
cd 10-fuzzing/demo
bash demo1-custom-fuzzer/run-all.sh      # ~ seconds to crash + a fixed-build pass
bash demo2-afl/run-all.sh                # ~90 s of coverage-guided fuzzing
```

Each `run-all.sh` builds its image with the build context set to **this `demo/`
directory** (so the shared `vuln-app/` is available) and runs the container with
`--ulimit core=0`. Both end in `RESULT: PASS` and print a `SIS{...}` flag.

## Requirements

- Docker. Images are built on `debian:12-slim`; Demo 2 installs `afl++` and
  `clang`/LLVM from the Debian repos (needs network on first build).
- No GPU, no KVM, no privileged mode. Everything is unprivileged containers.

## ⚠️ Safety

`parse.c` is intentionally insecure and is only ever built and crashed **inside
the containers** (`--rm`). Nothing is exposed to the host or network. For
classroom use only.
