#!/usr/bin/env bash
set -euo pipefail
bash tools/install.sh
python3 tools/fetch.py XenonRecomp XenosRecomp
export CC=clang-18 CXX=clang++-18
for name in XenonRecomp XenosRecomp; do
  dir=build/$name
  cmake -G Ninja -B "$dir" -S "third_party/src/$name" -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_CXX_COMPILER_LAUNCHER=ccache \
    -DCMAKE_CXX_STANDARD_LIBRARIES="-ltbb -pthread"
  targets=("$name")
  if [[ $name == XenonRecomp ]]; then targets+=(XenonAnalyse); fi
  cmake --build "$dir" --parallel 2 --target "${targets[@]}"
  for binary in "${targets[@]}"; do
    "$dir/$binary/$binary" | grep -F "Usage: $binary"
  done
done
dxc="$PWD/third_party/src/XenosRecomp/thirdparty/dxc-bin"
install -m755 "$dxc/bin/x64/dxc-linux" build/dxc
LD_LIBRARY_PATH="$dxc/lib/x64" build/dxc --version
bash tools/distributions.sh
