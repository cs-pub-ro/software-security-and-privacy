#!/bin/bash
# In-container driver for Demo 2: run AFL++ against the vulnerable parser, then
# show WHICH bugs it reached -- including the deep one behind the "ROP!" token
# that the blackbox fuzzer (Demo 1) could not reach.
set -u
cd /work
RUN_TIME="${RUN_TIME:-90}"
FLAG="SIS{coverage_guided_fuzzing_walks_through_the_gate}"

# Container-friendly AFL settings: the host core_pattern pipes to an external
# handler and we can't change it from here, so tell AFL not to worry; skip the
# CPU-governor check; no interactive UI.
export AFL_I_DONT_CARE_ABOUT_MISSING_CRASHES=1
export AFL_SKIP_CPUFREQ=1
export AFL_NO_UI=1
# Keep the seed's full payload: without this, AFL trims the version-2 seed's
# trailing bytes (they add no coverage until the token matches), and a trimmed
# input is then too short to overflow once the token IS matched.
export AFL_DISABLE_TRIM=1

echo "=================================================================="
echo " Demo 2 -- AFL++ coverage-guided fuzzing  (run time ${RUN_TIME}s)"
echo "=================================================================="
echo
echo "Same parser as Demo 1. AFL++ instruments the target: an input that reaches"
echo "NEW code is kept and evolved. The DEEP bug sits behind a 4-byte token"
echo "(\"ROP!\") checked one byte at a time -- so coverage feedback walks the"
echo "fuzzer in one character at a time, something blind mutation cannot do."
echo
afl-clang-fast --version 2>/dev/null | head -1
echo

rm -rf out
echo "------------------------------------------------------------------"
echo "[1/3] Fuzzing with afl-fuzz (coverage + stack canary, dictionary) ..."
echo "------------------------------------------------------------------"
# -m none  : generous memory limit.
# -x       : dictionary of known tokens (supplies the "ROP!" keyword) -- a
#            standard accelerator so coverage reaches the deep gate in seconds.
# -D       : run the deterministic stage, which systematically overwrites the
#            dictionary token at every offset (so it lands at the token position).
# -V       : run for RUN_TIME seconds, then exit (0).
afl-fuzz -i seeds -o out -m none -x dict.txt -D -V "$RUN_TIME" -- ./target_afl @@ 2>&1 \
    | grep -E "corpus items|coverage|crashes saved|PROGRAM ABORT|Have a nice" | tail -6
echo

CR=out/default/crashes
ncrash=$(ls "$CR" 2>/dev/null | grep -c '^id:' || true)
ncrash=${ncrash:-0}
echo "------------------------------------------------------------------"
echo "[2/3] Crashes found: ${ncrash}"
echo "------------------------------------------------------------------"
[ "$ncrash" -ge 1 ] && ls "$CR" | grep '^id:' | head -8
echo

echo "------------------------------------------------------------------"
echo "[3/3] Classify each crash -> which planted bug did AFL reach?"
echo "------------------------------------------------------------------"
# We decide from the crash BYTES (classify.py), mirroring parse.c -- a reliable
# oracle that does not depend on re-running under ASan.
hitA=0; hitB=0; repA=""; repB=""
if [ "$ncrash" -ge 1 ]; then
    for f in "$CR"/id:*; do
        k=$(python3 classify.py "$f" | awk '{print $1}')
        if [ "$k" = A ]; then hitA=1; [ -z "$repA" ] && repA="$f"; fi
        if [ "$k" = B ]; then hitB=1; [ -z "$repB" ] && repB="$f"; fi
    done
    if [ -n "$repB" ]; then
        echo ">>> DEEP bug (Bug B -- overflows 'key', behind the \"ROP!\" token):"
        echo "    $(basename "$repB")"; xxd "$repB" | head -1
    fi
    if [ -n "$repA" ]; then
        echo ">>> SHALLOW bug (Bug A -- overflows 'buf', version-1 path):"
        echo "    $(basename "$repA")"; xxd "$repA" | head -1
    fi
    echo
    # Best-effort precise ASan report (guarded: ASan reproduction is flaky in
    # some container/overlayfs setups, so never let it block the result).
    rep="${repB:-$repA}"
    if [ -n "$rep" ]; then
        echo "AddressSanitizer report for $(basename "$rep") (best effort):"
        ASAN_OPTIONS=detect_leaks=0:exitcode=99:abort_on_error=0 \
            timeout 15 ./target_asan "$rep" >/tmp/r.txt 2>&1 || true
        grep -E "ERROR: AddressSanitizer|overflows this variable|parse_record" /tmp/r.txt \
            | head -3 || echo "    (ASan did not reproduce cleanly here; byte-classification above is authoritative)"
        echo
    fi
fi

echo "=================================================================="
echo "  crashes found       : ${ncrash}"
echo "  reached Bug A (buf)  : $([ $hitA = 1 ] && echo yes || echo no)"
echo "  reached Bug B (key)  : $([ $hitB = 1 ] && echo 'YES -- walked the token gate' || echo no)"
echo "------------------------------------------------------------------"
if [ "$ncrash" -ge 1 ] && [ "$hitB" = 1 ]; then
    echo "RESULT: PASS  (coverage-guided fuzzing reached the token-gated deep bug)"
    echo "flag: $FLAG"
    exit 0
elif [ "$ncrash" -ge 1 ]; then
    echo "RESULT: PARTIAL  (found crashes but not the deep bug in ${RUN_TIME}s --"
    echo "                  re-run with -e RUN_TIME=180 for more time)"
    exit 0
else
    echo "RESULT: FAIL  (no crashes in ${RUN_TIME}s)"
    exit 1
fi
