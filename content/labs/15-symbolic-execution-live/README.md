# Session 15: Symbolic Execution

Where fuzzing finds inputs by trying many, symbolic execution reasons about all the inputs along a path at once: it runs the program on symbolic values, forks at each branch, and solves the collected constraints for a concrete input that reaches each path. We use KLEE.

## Getting the Files

Clone the repository to get the challenge source files:

```console
git clone https://github.com/cs-pub-ro/software-security-and-privacy.git
cd software-security-and-privacy/content/labs/15-symbolic-execution-live
```

Challenges that need local files have a Setup section pointing to the exact subdirectory.

## Prerequisites and Required Tools

* Docker, for the KLEE tutorial (the upstream `klee/klee` image).

From the repository root, run `./scripts/check-prerequisites.sh 15` to check.

## Learning Objectives

After this session you should be able to:

* explain what symbolic execution does and how it differs from fuzzing;
* run KLEE on a small program and read the test cases it generates;
* describe path explosion and why it limits symbolic execution.

## Tasks

| Order | Task | Type | Objective |
| --- | --- | --- | --- |
| 1 | [`01-klee`](01-klee/) | exercise | Run KLEE on a small program and inspect the generated tests |

The KLEE tutorial runs in Docker; follow the upstream KLEE guides.
