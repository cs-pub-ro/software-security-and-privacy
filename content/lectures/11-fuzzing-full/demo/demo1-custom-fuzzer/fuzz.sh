#!/bin/bash
# In-container driver for Demo 1: run the custom fuzzer against the vulnerable
# parser (expect a crash), then against the patched parser (expect none).
set -u
cd /work
BUDGET="${TIME_BUDGET:-60}"
FLAG="SIS{a_hundred_line_fuzzer_finds_a_real_memory_bug}"

echo "=================================================================="
echo " Demo 1 -- custom blackbox mutation fuzzer (tinyfuzz)"
echo "=================================================================="
echo
echo "The target is the toy 'FZ record' parser (vuln-app/parse.c). The fuzzing"
echo "build uses a stack canary (-fstack-protector-all) so an overflow aborts"
echo "loudly and fast (~1000 execs/s); we then reproduce the crash under"
echo "AddressSanitizer for a precise report."
echo

echo "------------------------------------------------------------------"
echo "[1/3] Fuzz the VULNERABLE parser  (budget ${BUDGET}s, stop on 1st crash)"
echo "------------------------------------------------------------------"
rm -rf crashes && mkdir -p crashes
out=$(python3 fuzzer.py --target ./target --seeds seeds --out crashes \
        --time-budget "$BUDGET" --max-crashes 1 --seed 1)
echo "$out"
vuln_crashes=$(echo "$out" | sed -n 's/.*SUMMARY execs=[0-9]* crashes=\([0-9]*\).*/\1/p')
vuln_crashes=${vuln_crashes:-0}
echo

if [ "$vuln_crashes" -ge 1 ]; then
    cf=$(ls crashes/crash-* 2>/dev/null | head -1)
    echo "------------------------------------------------------------------"
    echo "[2/3] Reproduce the crash -> AddressSanitizer pinpoints the bug"
    echo "------------------------------------------------------------------"
    echo "crashing input ($(wc -c < "$cf") bytes):"
    xxd "$cf" | head -4
    echo
    # Capture to a file first (piping ASan into `head` can make it loop), and
    # guard with a timeout so a flaky ASan reproduction can never stall the demo.
    ASAN_OPTIONS=detect_leaks=0:exitcode=99:abort_on_error=0 \
        timeout 20 ./target_asan "$cf" >asan.txt 2>&1 || true
    grep -E "ERROR: AddressSanitizer|WRITE of size|parse_record|overflows this variable" \
        asan.txt | head -8
    echo
fi

echo "------------------------------------------------------------------"
echo "[3/3] Fuzz the PATCHED parser  (same budget) -- expect NO crash"
echo "------------------------------------------------------------------"
rm -rf crashes_fixed && mkdir -p crashes_fixed
out2=$(python3 fuzzer.py --target ./target_fixed --seeds seeds --out crashes_fixed \
        --time-budget "$BUDGET" --max-crashes 1 --seed 1)
echo "$out2"
fixed_crashes=$(echo "$out2" | sed -n 's/.*SUMMARY execs=[0-9]* crashes=\([0-9]*\).*/\1/p')
fixed_crashes=${fixed_crashes:-0}
echo

echo "=================================================================="
echo "  vulnerable parser : $vuln_crashes crash(es) found"
echo "  patched parser    : $fixed_crashes crash(es) found"
echo
echo "  NOTE: this blackbox fuzzer finds the SHALLOW overflow (Bug A), but it"
echo "  cannot reach Bug B -- that path is gated by a 4-byte magic it would have"
echo "  to guess (1 in 4 billion). Coverage-guided fuzzing (Demo 2) solves that."
echo "------------------------------------------------------------------"
if [ "$vuln_crashes" -ge 1 ] && [ "$fixed_crashes" -eq 0 ]; then
    echo "RESULT: PASS  (fuzzing crashed the vulnerable parser; the fix holds)"
    echo "flag: $FLAG"
    exit 0
else
    echo "RESULT: FAIL  (vuln=$vuln_crashes fixed=$fixed_crashes)"
    exit 1
fi
