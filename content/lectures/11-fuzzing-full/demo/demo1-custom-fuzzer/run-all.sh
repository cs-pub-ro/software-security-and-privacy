#!/bin/bash
# Host wrapper for Demo 1: build the image and run the fuzzer in a container.
# Run from the demo/ directory:  bash demo1-custom-fuzzer/run-all.sh
set -eu
cd "$(dirname "$0")/.."          # -> demo/  (the build context)

IMG=sis-e10-demo1
echo "[*] building $IMG ..."
docker build -q -f demo1-custom-fuzzer/Dockerfile -t "$IMG" . >/dev/null
echo "[*] running (disable core dumps so the host core handler is never invoked)"
echo
# --ulimit core=0 : a crashing ASan build must not pipe a core dump to the host.
docker run --rm --ulimit core=0 -e TIME_BUDGET="${TIME_BUDGET:-60}" "$IMG"
