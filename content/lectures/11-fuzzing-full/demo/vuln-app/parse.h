#ifndef PARSE_H
#define PARSE_H

#include <stddef.h>
#include <stdint.h>

/*
 * Toy "FZ record" parser -- the shared specimen fuzzed by both Session 10 demos.
 *
 * Wire format (little-endian):
 *   offset 0 : magic byte 'F'
 *   offset 1 : magic byte 'Z'
 *   offset 2 : version   (1 or 2)
 *   offset 3 : type
 *   offset 4 : length    (for version 1)
 *   offset 5.. : payload
 *
 * It contains two DELIBERATE memory-safety bugs; see parse.c.
 * Returns 0 on "handled"; the bugs corrupt memory before any return.
 */
int parse_record(const uint8_t *data, size_t size);

#endif /* PARSE_H */
