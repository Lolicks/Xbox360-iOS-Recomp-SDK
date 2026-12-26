#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash tests/runtime.sh
bash tests/generate.sh
qemu-ppc -cpu 7400 build/reference > build/expected.bin
test "$(wc -c < build/expected.bin)" -eq 32
"${CXX:-clang++}" -std=c++20 -pthread -Iruntime -O2 tests/compare.cpp build/guest.cpp -o build/compare
build/compare
cmp build/expected.bin build/native.bin
