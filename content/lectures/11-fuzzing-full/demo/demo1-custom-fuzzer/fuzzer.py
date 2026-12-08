#!/usr/bin/env python3
"""
tinyfuzz -- a ~100-line BLACKBOX mutation fuzzer, written from scratch.

This is Demo 1 of Session 10. It shows that even a trivial fuzzer -- random
mutations of a seed, run the target, watch for a crash -- finds real memory
bugs. It also shows the LIMIT of blackbox fuzzing: with NO coverage feedback it
cannot discover inputs that must pass a narrow check (a multi-byte "magic"),
which is exactly what Demo 2 (a coverage-guided fuzzer) is for.

The loop (this is all a fuzzer fundamentally is):
    pick a seed  ->  mutate it  ->  run the target  ->  did it crash?

A crash = the target process exits by a signal (SIGSEGV/SIGABRT) or with the
AddressSanitizer error exit code. There is no other oracle.

Usage:  fuzzer.py --target ./target --seeds seeds/ --out crashes/ \
                  [--time-budget 60] [--max-crashes 1] [--seed 0]
"""
import argparse
import os
import random
import subprocess
import sys
import time

# AddressSanitizer: exit (don't abort -> no core dump -> no host core handler),
# distinctive code, no leak check. This is what makes a memory bug observable.
ASAN_EXITCODE = 99
CHILD_ENV = dict(os.environ,
                 ASAN_OPTIONS=f"abort_on_error=0:exitcode={ASAN_EXITCODE}:"
                              "detect_leaks=0:handle_segv=1")


def load_seeds(seed_dir):
    seeds = []
    for name in sorted(os.listdir(seed_dir)):
        path = os.path.join(seed_dir, name)
        if os.path.isfile(path):
            with open(path, "rb") as f:
                seeds.append(bytearray(f.read()))
    if not seeds:
        seeds.append(bytearray(b"FZ\x01A\x08AAAAAAAA"))  # a fallback seed
    return seeds


def mutate(data, rng):
    """Apply a few random 'havoc' mutations to a COPY of the input."""
    d = bytearray(data)
    for _ in range(rng.randint(1, 8)):
        if not d:
            d = bytearray(b"FZ\x01A\x01")
        choice = rng.randint(0, 4)
        if choice == 0 and d:                       # flip a random bit
            i = rng.randrange(len(d))
            d[i] ^= 1 << rng.randrange(8)
        elif choice == 1 and d:                     # set a random byte
            d[rng.randrange(len(d))] = rng.randrange(256)
        elif choice == 2:                           # insert a run of bytes (grow)
            i = rng.randrange(len(d) + 1)
            d[i:i] = bytes(rng.randrange(256) for _ in range(rng.randint(1, 32)))
        elif choice == 3 and len(d) > 1:            # delete a run of bytes
            i = rng.randrange(len(d))
            del d[i:i + rng.randint(1, 8)]
        else:                                       # overwrite a byte with 0xFF
            if d:
                d[rng.randrange(len(d))] = 0xFF
    return d


def run_once(target, data, tmp):
    """Run the target on `data` (via a file arg); return the crash kind or None."""
    with open(tmp, "wb") as f:
        f.write(data)
    try:
        r = subprocess.run([target, tmp], env=CHILD_ENV,
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                           timeout=2)
    except subprocess.TimeoutExpired:
        return None  # a hang, not a crash
    if r.returncode < 0:
        return f"signal {-r.returncode}"
    if r.returncode == ASAN_EXITCODE:
        return "AddressSanitizer"
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--target", required=True)
    ap.add_argument("--seeds", required=True)
    ap.add_argument("--out", default="crashes")
    ap.add_argument("--time-budget", type=float, default=60.0)
    ap.add_argument("--max-crashes", type=int, default=1)
    ap.add_argument("--seed", type=int, default=None, help="PRNG seed (reproducible)")
    args = ap.parse_args()

    rng = random.Random(args.seed)
    seeds = load_seeds(args.seeds)
    os.makedirs(args.out, exist_ok=True)
    tmp = os.path.join(args.out, ".cur_input")

    print(f"[*] tinyfuzz: target={args.target} seeds={len(seeds)} "
          f"budget={args.time_budget:.0f}s")
    execs, crashes = 0, 0
    seen = set()
    start = time.time()
    while time.time() - start < args.time_budget:
        data = mutate(rng.choice(seeds), rng)
        kind = run_once(args.target, data, tmp)
        execs += 1
        if kind:
            key = bytes(data)
            if key not in seen:
                seen.add(key)
                crashes += 1
                cf = os.path.join(args.out, f"crash-{crashes:03d}")
                with open(cf, "wb") as f:
                    f.write(data)
                rate = execs / max(time.time() - start, 1e-9)
                print(f"[!] CRASH #{crashes} ({kind}) after {execs} execs "
                      f"(~{rate:.0f}/s): saved {cf} ({len(data)} bytes)")
                if crashes >= args.max_crashes:
                    break
        if execs % 2000 == 0:
            rate = execs / max(time.time() - start, 1e-9)
            print(f"    ... {execs} execs, {crashes} crashes (~{rate:.0f}/s)")

    elapsed = time.time() - start
    rate = execs / max(elapsed, 1e-9)
    print(f"[*] done: {execs} execs in {elapsed:.1f}s (~{rate:.0f}/s), "
          f"{crashes} unique crash(es)")
    print(f"SUMMARY execs={execs} crashes={crashes}")
    # exit 0 so the harness can decide PASS/FAIL from the SUMMARY
    sys.exit(0)


if __name__ == "__main__":
    main()
