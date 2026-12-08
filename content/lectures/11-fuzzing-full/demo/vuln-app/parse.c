/*
 * parse.c -- the shared VULNERABLE specimen for Session 10 (Fuzzing).
 *
 * Two planted, ASan-detectable memory-safety bugs at DIFFERENT depths, so the
 * two demos tell one story:
 *
 *   Bug A (SHALLOW): a classic stack buffer overflow on the version-1 path.
 *     Reachable from a valid seed by mutating the length byte + growing input.
 *     A simple blackbox mutation fuzzer (Demo 1) finds this in seconds.
 *
 *   Bug B (DEEP): the same class of overflow, but gated behind a 4-byte token
 *     ("ROP!") checked ONE BYTE AT A TIME. A coverage-guided fuzzer (Demo 2:
 *     AFL++) gets a new coverage edge for each byte it gets right, so it walks
 *     the token in one character at a time and arrives in seconds. A blackbox
 *     fuzzer gets NO credit for a partial match -- it must produce all four
 *     bytes at once (~1 in 4 billion) and never gets there. This is exactly why
 *     coverage-guided fuzzing beats blind random mutation.
 *
 * This is the "why coverage-guided fuzzing exists" lesson, made runnable.
 *
 * FOR CLASSROOM USE ONLY. Deliberately insecure.
 */
#include "parse.h"
#include <string.h>

/* Keep the compiler from optimizing the vulnerable copies away. */
volatile int sink;

int parse_record(const uint8_t *data, size_t size)
{
    if (size < 5)
        return 0;
    if (data[0] != 'F' || data[1] != 'Z')   /* magic gate: "FZ" */
        return 0;

    uint8_t version = data[2];
    uint8_t type    = data[3];
    uint8_t len     = data[4];

    if (version == 1) {
        /* ---- Bug A: shallow stack buffer overflow (CWE-121) ----
         * len is attacker-controlled (0..255); buf holds only 16 bytes.
         * The source read is bounded by `size`, so this is a clean WRITE
         * overflow of `buf`, which AddressSanitizer flags precisely. */
        if (size >= (size_t)5 + len) {
            char buf[16];
            memcpy(buf, data + 5, len);      /* overflow when len > 16 */
            sink = buf[0];
            return sink;
        }
    } else if (version == 2 && type == 'K') {
        /* A deeper "key" path, gated by the 4-byte token "ROP!".
         * Each byte is checked in its OWN branch (separate if/return), so every
         * correct byte lights up a new coverage edge. A coverage-guided fuzzer
         * therefore discovers the token one character at a time; a blackbox
         * fuzzer gets no credit until all four bytes are right at once. */
        if (size < 10)      return 0;
        if (data[5] != 'R') return 0;
        if (data[6] != 'O') return 0;
        if (data[7] != 'P') return 0;
        if (data[8] != '!') return 0;
        uint8_t klen = data[9];
        /* ---- Bug B: the same overflow, now behind the token ---- */
        if (size >= (size_t)10 + klen) {
            char key[8];
            memcpy(key, data + 10, klen);   /* overflow when klen > 8 */
            sink = key[0];
            return sink;
        }
    }
    return 0;
}
