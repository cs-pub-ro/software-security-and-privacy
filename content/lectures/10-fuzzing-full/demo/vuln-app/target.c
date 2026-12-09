/*
 * target.c -- the fuzz target / harness around parse_record().
 *
 * Reads one input and hands it to parse_record():
 *   - from a file  : ./target <file>     (AFL++ uses this with "@@")
 *   - from stdin   : ./target            (the custom fuzzer uses this)
 *
 * Link with parse.c (vulnerable) or parse_fixed.c (patched).
 */
#include "parse.h"
#include <stdio.h>

int main(int argc, char **argv)
{
    unsigned char buf[8192];
    size_t n;

    if (argc > 1) {
        FILE *f = fopen(argv[1], "rb");
        if (!f)
            return 0;
        n = fread(buf, 1, sizeof(buf), f);
        fclose(f);
    } else {
        n = fread(buf, 1, sizeof(buf), stdin);
    }

    parse_record(buf, n);
    return 0;
}
