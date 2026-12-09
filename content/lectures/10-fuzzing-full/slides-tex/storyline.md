# Session 10 — Storyline: Fuzzing

The proactive-discovery session. Session 9 argued for "shifting left" and building
security in before deployment; **fuzzing** is the most productive dynamic technique
for actually doing it. The narrative is a **loop**: generate or mutate an input, run
an **instrumented** target that has been made to crash loudly (sanitizers), watch
which inputs reach **new code** (coverage), keep those as seeds, and save every crash
for triage and fix. We start from classic testing and its oracles, build up to
**coverage-guided greybox** fuzzing (the AFL lineage), scale it to **API** and **OS
kernel** targets and to **OSS-Fuzz** in CI, tie it back to **ROP** (fuzzing finds the
memory-corruption foothold a ROP chain needs), and end on **fuzzing in the age of AI**
(LLMs write harnesses and triage crashes, but the crash stays the ground-truth
oracle). Each step maps to a stage in `img/storyline.svg` / `img/storyline.png`, which
opens and closes the deck.

1. Software must be **tested** against what it should do. Testing needs **oracles** ---
   a specification, contracts, or simply "it must not crash" --- to decide pass from
   fail. Most testing uses inputs a human thought of; the bugs that bite are the ones
   nobody thought of.
2. **Fuzzing** automates that: feed the program a flood of **quasi-random** inputs,
   run it, and watch for failures. The universal oracle is a **crash** --- no expected
   output to write, so it scales to millions of inputs.
3. Fuzzing has deep roots: **Miller et al. (1990)** crashed a third of UNIX utilities
   with random input. The idea is old; what changed is making it **smart** and
   **feedback-driven**.
4. The core **loop**: mutate or generate an input, run the target, observe the result,
   and feed what you learn back into the next input. Everything else is making that
   loop **faster**, **smarter**, and **louder**.
5. Inputs come two ways: **mutation-based** (perturb real seed files --- flip bits,
   splice) and **generation-based** (build inputs from a model/grammar of the format).
   Orthogonally, **dumb** fuzzers ignore structure; **smart** fuzzers know it and get
   deeper.
6. How much the fuzzer sees defines **blackbox** (inputs/outputs only), **greybox**
   (lightweight coverage feedback), and **whitebox** (program analysis / symbolic
   execution). **Greybox is the sweet spot** that made modern fuzzing explode.
7. **Coverage-guided greybox** (AFL and its descendants) is the key idea: instrument
   the target so every input reports which **edges** it exercised; an input that
   reaches **new** coverage is saved as a seed. The fuzzer **evolves** its corpus
   toward unexplored code.
8. Make bugs **observable** and runs **cheap**: **sanitizers** (ASan, UBSan, MSan,
   KASAN) turn silent memory corruption into a loud, catchable crash; a **fork server**
   and massive **parallelism** push executions-per-second into the thousands.
9. Beyond byte payloads: **API/library fuzzing** drives functions with structured
   arguments and call sequences (libFuzzer), and **OS fuzzing** hammers the **syscall**
   interface inside a VM --- **syzkaller** (KCOV) files thousands of Linux-kernel bugs.
10. Getting coverage without source or rebuilds: **kAFL / Nyx** use **hardware Intel
    PT** for coverage under KVM; **binary** instrumentation (and k/FX on Xen) fuzzes
    what you cannot recompile. Coverage no longer requires the source tree.
11. Fuzzing scales to the ecosystem: Google's **OSS-Fuzz** continuously fuzzes 1000+
    open-source projects and has auto-filed tens of thousands of bugs; **FuzzBench**
    benchmarks fuzzers fairly. Fuzzing belongs **in CI/CD**, not as a one-off.
12. **ROP, revisited.** A ROP chain (Sessions 3--6) needs a **memory-corruption
    foothold** --- an overflow or use-after-free --- to hijack control flow. Fuzzing +
    sanitizers are how you **find that exact bug** proactively, before an attacker
    weaponizes it.
13. Every crash is only useful after **triage**: deduplicate, **minimize** the input to
    a few bytes, find the **root cause**, fix, and add a **regression test** so it
    never comes back. Finding the crash is half the job.
14. **Fuzzing in the age of AI.** LLMs now **write harnesses and seeds** (OSS-Fuzz-Gen),
    and **triage and patch** crashes (**DARPA AIxCC 2025**, successor to the 2016 Cyber
    Grand Challenge); **Big Sleep** even found a SQLite bug that fuzzing had missed. But
    the sanitized **crash remains the ground-truth oracle** --- AI proposes, the run
    disposes.
15. Takeaway: fuzzing is **cheap, automated, proactive** bug discovery. Make bugs loud
    with **sanitizers**, steer with **coverage**, choose the right **target interface**
    (payload / API / kernel), **scale it in CI** (OSS-Fuzz), and **triage** every
    crash. Combine fuzzing with **symbolic execution** and **AI** --- no single
    technique finds everything.
