#!/usr/bin/env bash
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && ${RUNNER_OS:-} == Linux ]]
export JAVA_HOME="${JAVA_HOME:?JDK 25 required}"
export PATH="$JAVA_HOME/bin:$PATH"
java -version
mkdir -p third_party/dist build/dist
archive() {
  local file="third_party/dist/${1##*/}"
  if [[ ! -f $file ]]; then
    curl -fLsS --retry 3 -o "$file.part" "https://github.com/$1"
    mv "$file.part" "$file"
  fi
  echo "$2  $file" | sha256sum --check
  unzip -qo "$file" -d build/dist
}
archive rexglue/rexglue-sdk/releases/download/v0.16.0/rexglue-sdk-0.16.0-linux-amd64.zip \
  4a7ac93541ddfbd3b74f3f47d1407c93c67798f2b3fe685e70f5c7623502cb45
rex=$(find build/dist -type f -name rexglue -print -quit)
chmod +x "$rex"
"$rex" --version
archive NationalSecurityAgency/ghidra/releases/download/Ghidra_12.2_build/ghidra_12.2_PUBLIC_20261016.zip \
  2c2cd776db3c1f6a097ba418922378ac3649cadd5e844a6f5f088ae628a7be67
headless=build/dist/ghidra_12.2_PUBLIC/support/analyzeHeadless
mkdir -p build/ghidra
printf '\x38\x60\x00\x2a\x4e\x80\x00\x20' > build/sample.ppc
"$headless" "$PWD/build/ghidra" Smoke -import "$PWD/build/sample.ppc" \
  -loader BinaryLoader -processor PowerPC:BE:32:default -deleteProject
