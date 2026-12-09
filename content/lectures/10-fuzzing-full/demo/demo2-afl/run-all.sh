#!/bin/bash
# Host wrapper for Demo 2: build the image and run AFL++ in a container.
# Run from the demo/ directory:  bash demo2-afl/run-all.sh
set -eu
cd "$(dirname "$0")/.."          # -> demo/  (the build context)

IMG=sis-e10-demo2
echo "[*] building $IMG (installs AFL++ + clang on first build) ..."
docker build -q -f demo2-afl/Dockerfile -t "$IMG" . >/dev/null
echo "[*] running (disable core dumps so the host core handler is never invoked)"
echo
# --ulimit core=0 : crashing ASan/canary builds must not reach the host core handler.
docker run --rm --ulimit core=0 -e RUN_TIME="${RUN_TIME:-90}" "$IMG"
