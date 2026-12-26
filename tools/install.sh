#!/usr/bin/env bash
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && ${RUNNER_OS:-} == Linux ]]
sudo apt-get update -qq
sudo apt-get install -y --no-install-recommends git git-lfs curl unzip cmake ninja-build ccache \
  clang-18 llvm-18 lld-18 g++ binutils-powerpc-linux-gnu qemu-user \
  glslang-tools spirv-tools spirv-cross python3-venv libtbb-dev libvulkan1 libsdl2-2.0-0
mkdir -p build
dpkg-query -W > build/packages.tsv
python3 -m venv build/analysis
build/analysis/bin/pip install --only-binary=:all: capstone==5.0.6 unicorn==2.1.4 keystone-engine==0.9.2
build/analysis/bin/python - <<'PY'
from capstone import Cs, CS_ARCH_PPC, CS_MODE_BIG_ENDIAN, CS_MODE_32
from keystone import Ks, KS_ARCH_PPC, KS_MODE_PPC32, KS_MODE_BIG_ENDIAN
from unicorn import Uc, UC_ARCH_PPC, UC_MODE_PPC32, UC_MODE_BIG_ENDIAN
from unicorn.ppc_const import UC_PPC_REG_3
code = bytes(Ks(KS_ARCH_PPC,KS_MODE_PPC32 | KS_MODE_BIG_ENDIAN).asm("li 3, 42")[0])
if code != bytes.fromhex("3860002a"): raise ValueError(code)
print(next(Cs(CS_ARCH_PPC, CS_MODE_BIG_ENDIAN | CS_MODE_32).disasm(code, 0x1000)))
vm = Uc(UC_ARCH_PPC, UC_MODE_PPC32 | UC_MODE_BIG_ENDIAN)
vm.mem_map(0x1000, 4096)
vm.mem_write(0x1000, code)
vm.emu_start(0x1000, 0x1004, count=1)
if vm.reg_read(UC_PPC_REG_3) != 42: raise ValueError("PPC mismatch")
PY
