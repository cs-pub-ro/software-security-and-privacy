# Instructor Notes: Session 15 --- Symbolic Execution

Single Docker-based exercise; nothing committed or built.

The KLEE tutorial runs in the upstream `klee/klee` Docker image; point students
at that (and the klee.github.io tutorials) rather than committing the image or a
VM. This material was split out of the fuzzing session (11), where it had been
only a pointer bundled with the AFL tutorial.

Teaching arc: this is the deliberate contrast to fuzzing. Fuzzing stalls on a
guard it must randomly satisfy; KLEE solves the path constraints and gets past
it, but pays for it with path explosion. Make the fuzzing-vs-symbolic trade-off
(coverage by trying many inputs vs. by solving for them, and where each breaks
down) the discussion point.
