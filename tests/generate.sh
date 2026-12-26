#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
powerpc-linux-gnu-as -mppc -maltivec -o build/demo.o tests/demo.s
powerpc-linux-gnu-ld -static -Ttext=0x110000 --section-start=.guest=0x120000 -Tbss=0x130000 -e _start -o build/reference build/demo.o
powerpc-linux-gnu-objcopy -O binary --only-section=.guest build/reference build/guest.bin
powerpc-linux-gnu-objdump -d build/reference > build/reference.asm
python3 recompiler/lift.py build/guest.bin --base "$(python3 -c 'import json;print(json.load(open("config/demo.json"))["base"])')" --output build
