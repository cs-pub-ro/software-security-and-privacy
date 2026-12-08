# Instructor Notes: Session 11 --- Fuzzing

Local exercises. Build verification owed.

The Makefiles were modernised to clang's built-in libFuzzer (`-fsanitize=fuzzer`); the previous edition linked a prebuilt `libFuzzer.a`, which is no longer committed. Re-verify the builds on a machine with a recent clang.

The AFL tutorial runs in Docker (upstream afl-training image); the previous edition also provided a dedicated fuzzing VM. Point students at that rather than committing the image. KLEE / symbolic execution was split into its own lab (session 15).

Teaching arc: random input stalls on a guard (hard-to-fuzz), coverage feedback and seeds get past it, and real targets (http-parser) make triage the hard part. Symbolic execution is the contrast, now in session 15.
