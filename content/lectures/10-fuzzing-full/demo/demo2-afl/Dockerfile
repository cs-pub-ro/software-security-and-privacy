# Demo 2 (Session 10) -- AFL++ (a well-established coverage-guided fuzzer) vs the
# same vulnerable C parser. Build context is the demo/ directory.
#   docker build -f demo2-afl/Dockerfile -t sis-e10-demo2 .
FROM debian:12-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        afl++ clang llvm libclang-rt-14-dev gcc libc6-dev make xxd python3 ca-certificates \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /work

COPY vuln-app/parse.h vuln-app/parse.c vuln-app/parse_fixed.c vuln-app/target.c ./vuln-app/
COPY vuln-app/seeds/ ./seeds/
COPY demo2-afl/afl.sh       ./afl.sh
COPY demo2-afl/classify.py  ./classify.py
COPY demo2-afl/dict.txt     ./dict.txt

# Instrumented builds:
#  * target_afl  : AFL coverage instrumentation + a stack canary, at -O0. The
#                  fuzz target. -O0 keeps each byte of the "ROP!" token as its OWN
#                  branch (at -O1 the compiler merges them into one test and the
#                  coverage gradient disappears); the canary turns an overflow
#                  into a fast, loud abort that AFL records as a crash. No ASan in
#                  the hot loop -> thousands of execs/sec.
#  * target_asan : a clean clang ASan build used to REPRODUCE a crash with a
#                  precise report (best effort; crash classification is by bytes).
RUN afl-clang-fast -g -O0 -fstack-protector-all \
        -o target_afl  vuln-app/target.c vuln-app/parse.c \
 && clang -g -O1 -fsanitize=address \
        -o target_asan vuln-app/target.c vuln-app/parse.c

RUN chmod +x afl.sh

# RUN_TIME: seconds of fuzzing (afl-fuzz -V). Override with -e RUN_TIME=120.
ENV RUN_TIME=90
ENTRYPOINT ["/work/afl.sh"]
