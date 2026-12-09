#!/usr/bin/env python3
"""
classify.py -- say which planted bug a crashing input triggers.

We decide from the BYTES, exactly mirroring the conditions in parse.c. This is a
reliable oracle that does not depend on re-running the target under ASan (which
is flaky to reproduce in some container/overlayfs setups). Prints one of:
    A   -- Bug A: version-1 stack overflow of 'buf'
    B   -- Bug B: deep overflow of 'key', behind the "ROP!" token
    ?   -- does not match either trigger
"""
import sys


def classify(d: bytes) -> str:
    if len(d) < 5 or d[0:2] != b"FZ":
        return "?"
    version = d[2]
    if version == 1:
        # Bug A: len = d[4] > 16 and the input is long enough to overflow buf[16]
        ln = d[4]
        if ln > 16 and len(d) >= 5 + ln:
            return "A"
    elif version == 2 and d[3] == ord("K"):
        # Bug B: token "ROP!" at offsets 5..8, klen = d[9] > 8, long enough
        if len(d) >= 10 and d[5:9] == b"ROP!":
            klen = d[9]
            if klen > 8 and len(d) >= 10 + klen:
                return "B"
    return "?"


if __name__ == "__main__":
    for path in sys.argv[1:]:
        with open(path, "rb") as f:
            print(f"{classify(f.read())} {path}")
