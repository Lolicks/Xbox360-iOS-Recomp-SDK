set -euo pipefail
sudo apt-get update -qq
sudo apt-get install -y --no-install-recommends binutils-powerpc-linux-gnu qemu-user clang glslang-tools spirv-tools spirv-cross
mkdir -p build
dpkg-query -W > build/linux-packages.tsv
