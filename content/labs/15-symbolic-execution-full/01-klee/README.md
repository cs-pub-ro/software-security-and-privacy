# KLEE

## Goal

Run KLEE on a small program and read the test cases its symbolic execution generates, and contrast that with fuzzing.

## Solution

KLEE is distributed as a Docker image, so there is nothing to compile locally:

```console
docker run --rm -ti klee/klee
```

Inside the container, follow the upstream *get started* tutorial
(<https://klee.github.io/tutorials/testing-function/>).
The shape of it is:

```console
# a tiny function with a symbolic input
clang -emit-llvm -c -g get_sign.c      # -> get_sign.bc
klee get_sign.bc                       # symbolically execute it
ls klee-last/                          # one .ktest per explored path
ktest-tool klee-last/test000001.ktest  # the concrete input for a path
```

`klee_make_symbolic(&x, sizeof(x), "x")` tells KLEE to treat `x` as symbolic.
At each branch on `x` KLEE forks the state and records the constraint for both
sides; for every feasible path it asks its constraint solver for a concrete `x`
that satisfies the path and writes it out as a `.ktest`.
So the result is not "a crash KLEE happened to hit" but a test suite that covers
every path it could reach — one concrete input each.

### Contrast with fuzzing

A fuzzer (session 11) reaches a guarded branch only by stumbling onto an input
that satisfies it; a magic value or checksum can stall it indefinitely.
KLEE instead *solves* for the input that takes the branch, so it gets past such
guards directly.

The price is **path explosion**: branches multiply the number of states
exponentially, and loops or large symbolic buffers blow the state count (and the
solver time) up quickly — which is why symbolic execution is usually aimed at
small, critical functions or combined with other techniques rather than run over
a whole program.

## References

* KLEE tutorials: <https://klee.github.io/tutorials/>
* KLEE Docker image: <https://klee.github.io/docker/>
