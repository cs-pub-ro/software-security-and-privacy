/*
 * parse_fixed.c -- the DEFENSIVE rewrite of parse.c (the reference fix).
 *
 * Same wire format and same two code paths, but every copy is bounds-checked
 * against the destination buffer. Re-run either fuzzer against this build and
 * it finds NO crashes -- the bugs are gone, the feature is intact.
 *
 * Drop-in: exposes the same parse_record() as parse.h.
 */
#include "parse.h"
#include <string.h>

volatile int sink;

int parse_record(const uint8_t *data, size_t size)
{
    if (size < 5)
        return 0;
    if (data[0] != 'F' || data[1] != 'Z')
        return 0;

    uint8_t version = data[2];
    uint8_t type    = data[3];
    uint8_t len     = data[4];

    if (version == 1) {
        char buf[16];
        /* FIX: never copy more than the destination can hold. */
        size_t n = len;
        if (n > sizeof(buf))
            n = sizeof(buf);
        if (size >= (size_t)5 + n) {
            memcpy(buf, data + 5, n);
            sink = buf[0];
            return sink;
        }
    } else if (version == 2 && type == 'K') {
        if (size < 10)      return 0;
        if (data[5] != 'R') return 0;
        if (data[6] != 'O') return 0;
        if (data[7] != 'P') return 0;
        if (data[8] != '!') return 0;
        uint8_t klen = data[9];
        char key[8];
        /* FIX: clamp to the destination size. */
        size_t n = klen;
        if (n > sizeof(key))
            n = sizeof(key);
        if (size >= (size_t)10 + n) {
            memcpy(key, data + 10, n);
            sink = key[0];
            return sink;
        }
    }
    return 0;
}
