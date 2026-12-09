# Demo 1 — Reference Solution

The "application" is `../../vuln-app/parse.c`. The fuzzer finds **Bug A** by
chance; this reference shows **both** planted bugs reproduced *deterministically*
by crafting the triggering inputs by hand — proof that the crashes are real and
understood.

## The two bugs

| bug | path | trigger bytes | effect |
|-----|------|---------------|--------|
| **A** (shallow) | version 1 | `FZ` · `01` · type · **len>16** · len payload bytes | `memcpy` overflows `buf[16]` |
| **B** (deep) | version 2 | `FZ` · `02` · `K` · _ · **`ROP!`** · **klen>8** · klen bytes | `memcpy` overflows `key[8]` |

## Run it

```sh
# inside the Demo 1 container (targets already built):
docker run --rm --ulimit core=0 --entrypoint /work/solution/solve.sh sis-e10-demo1
```

`solve.sh` crafts one input per bug and shows AddressSanitizer catching each:

```
### Bug A -- shallow stack overflow (version-1 path)
==..==ERROR: AddressSanitizer: stack-buffer-overflow ...
    in parse_record vuln-app/parse.c:47   (overflows 'buf')
### Bug B -- deep overflow behind the "ROP!" token
==..==ERROR: AddressSanitizer: stack-buffer-overflow ...
    in parse_record vuln-app/parse.c:66   (overflows 'key')
Both planted bugs reproduce under AddressSanitizer.
```

## Why the blackbox fuzzer finds only Bug A

Bug A needs one mutation to matter: make the **length byte** large. The fuzzer
does that within dozens of executions.

Bug B sits behind the token **`ROP!`** (four specific bytes at offsets 5–8). A
blackbox fuzzer gets **no feedback** for matching one, two or three of them — the
program behaves identically until all four are right — so it must produce the
whole token at once: about **1 in 4 billion**. It never arrives. That is the
precise limitation **coverage-guided** fuzzing removes (Demo 2): the coverage map
rewards each byte of the token as it is discovered.

## The fix

`../../vuln-app/parse_fixed.c` clamps every copy to its destination size
(`memcpy(dst, src, min(n, sizeof dst))`). Re-fuzzing it (phase 3 of the demo)
yields no crashes.

## Going further (optional)

- Add **coverage** to `fuzzer.py` (even a coarse edge count) and watch it start
  to reach Bug B — you will have rebuilt a baby AFL. Then compare with Demo 2.
- Rewrite the parser in a **memory-safe language** (Rust): both overflows become
  impossible by construction.
