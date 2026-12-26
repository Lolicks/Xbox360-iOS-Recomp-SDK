#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
"${CXX:-clang++}" -std=c++20 -pthread -Iruntime -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=all tests/runtime.cpp -o build/runtime-test
build/runtime-test
