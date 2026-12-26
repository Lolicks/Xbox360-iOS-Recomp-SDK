#!/usr/bin/env bash
# After tools/build.sh. Usage: bash graphics/hlsl.sh vertex.hlsl vs_6_0 main
set -euo pipefail
src=${1:?HLSL source}
profile=${2:?DXC profile}
entry=${3:-main}
out=build/hlsl/$profile
mkdir -p "$out"
export LD_LIBRARY_PATH="$PWD/third_party/src/XenosRecomp/thirdparty/dxc-bin/lib/x64"
build/dxc -spirv -fspv-target-env=vulkan1.1 -T "$profile" -E "$entry" "$src" -Fo "$out/shader.spv"
spirv-val --target-env vulkan1.1 "$out/shader.spv"
spirv-cross "$out/shader.spv" --reflect --output "$out/resources.json"
spirv-cross "$out/shader.spv" --msl --msl-ios --msl-version 20100 --output "$out/shader.metal"
