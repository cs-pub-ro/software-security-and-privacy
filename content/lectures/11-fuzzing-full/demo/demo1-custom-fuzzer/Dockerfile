# Demo 1 (Session 10) -- a custom blackbox mutation fuzzer vs a vulnerable C parser.
# Build context is the demo/ directory (so we can COPY the shared vuln-app/).
#   docker build -f demo1-custom-fuzzer/Dockerfile -t sis-e10-demo1 .
FROM debian:12-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        gcc clang llvm libclang-rt-14-dev libc6-dev python3 xxd \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /work

# shared specimen + seeds
COPY vuln-app/parse.h vuln-app/parse.c vuln-app/parse_fixed.c vuln-app/target.c ./vuln-app/
COPY vuln-app/seeds/ ./seeds/

# the demo's own files
COPY demo1-custom-fuzzer/fuzzer.py  ./fuzzer.py
COPY demo1-custom-fuzzer/fuzz.sh    ./fuzz.sh
COPY demo1-custom-fuzzer/solution/  ./solution/

# Two kinds of build:
#  * FAST (-fstack-protector-all): an overflow trips the stack canary -> the
#    process aborts ("stack smashing detected"). ~1000 execs/s, so the blackbox
#    fuzzer gets enough tries. Used for the fuzzing loop.
#  * ASan: slow to start but prints a precise report. Used to REPRODUCE the one
#    crash the fuzzer finds, and by the reference solution.
# (ASan reproduction uses CLANG: its interceptors reliably catch the overflow;
#  gcc -O1 may inline memcpy and spiral into an ASan DEADLYSIGNAL loop here.)
RUN gcc   -g -O1 -fstack-protector-all -o target        vuln-app/target.c vuln-app/parse.c \
 && gcc   -g -O1 -fstack-protector-all -o target_fixed  vuln-app/target.c vuln-app/parse_fixed.c \
 && clang -g -O1 -fsanitize=address     -o target_asan   vuln-app/target.c vuln-app/parse.c

RUN chmod +x fuzz.sh fuzzer.py solution/*.sh

# TIME_BUDGET can be overridden at run time (-e TIME_BUDGET=30).
ENV TIME_BUDGET=60
ENTRYPOINT ["/work/fuzz.sh"]
