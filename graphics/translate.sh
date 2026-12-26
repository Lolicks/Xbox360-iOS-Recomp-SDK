#!/usr/bin/env bash
set -euo pipefail
out=build/shaders
mkdir -p "$out"
for stage in vert frag; do
    src="${1:-shaders/triangle}.$stage"
    file="$out/triangle.$stage"
    glslangValidator -V --target-env vulkan1.1 "$src" -o "$file.spv"
    spirv-val --target-env vulkan1.1 "$file.spv"
    spirv-dis "$file.spv" -o "$file.spvasm"
    spirv-cross "$file.spv" --reflect --output "$file.json"
    spirv-cross "$file.spv" --msl --msl-ios --msl-version 20100 \
        --rename-entry-point main "sdk_$stage" "$stage" --output "$file.metal"
    grep -Eq "sdk_${stage}[[:space:]]*\(" "$file.metal"
done
