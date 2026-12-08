# Session 10: Fuzzing

Finding bugs by throwing inputs at a program until it crashes: coverage-guided fuzzing with libFuzzer on a toy target and on a real HTTP parser, and the AFL tutorial.

## Getting the Files

Clone the repository to get the challenge source files:

```console
git clone https://github.com/cs-pub-ro/software-security-and-privacy.git
cd software-security-and-privacy/content/labs/10-fuzzing-live
```

Challenges that need local files have a Setup section pointing to the exact subdirectory.

## Prerequisites and Required Tools

* `clang` (with libFuzzer) and a C/C++ toolchain.
* Docker, for the AFL tutorial.

From the repository root, run `./scripts/check-prerequisites.sh 10` to check.

## Learning Objectives

After this session you should be able to:

* write a fuzz harness and run a coverage-guided fuzzer against it;
* fuzz a real library and triage the crashes it finds;
* explain what makes code hard to fuzz, and how to triage the crashes a fuzzer finds.

## Tasks

| Order | Task | Type | Objective |
| --- | --- | --- | --- |
| 1 | [`01-hard-to-fuzz`](01-hard-to-fuzz/) | exercise | Fuzz a target with a guard the fuzzer must get past |
| 2 | [`02-http-parser`](02-http-parser/) | exercise | Fuzz a real HTTP parser |

The AFL tutorial runs in Docker; follow the upstream afl-training guide. Symbolic execution (KLEE) is now its own lab — see session 15.
