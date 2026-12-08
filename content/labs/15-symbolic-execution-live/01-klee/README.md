# Exercise: KLEE

**Tools:** Docker

## Goal

Run KLEE on a small program and read the test cases its symbolic execution generates, then say how that differs from fuzzing.

## Background

KLEE runs a program on *symbolic* input: instead of concrete bytes it tracks constraints on the input and forks at every branch, so one run explores many paths and, for each feasible path, solves the constraints for a concrete input that reaches it.
It ships as a Docker image, so there is nothing to build locally.

## Your Task

1. Start the upstream KLEE image: `docker run --rm -ti klee/klee`.
1. Follow the official KLEE *get started* / "testing a small function" tutorial inside the container: compile a small C program to LLVM bitcode (`clang -emit-llvm -c -g`), mark an input symbolic with `klee_make_symbolic`, and run `klee` on the bitcode.
1. Inspect the generated `klee-last/` output: list the `*.ktest` files and read each with `ktest-tool`.

## Check Your Work

You should have one generated test case per feasible path through the function, each with the concrete input that drives it.
Be ready to explain how that set differs from what a fuzzer would have produced, and where path explosion would make this approach stall.
