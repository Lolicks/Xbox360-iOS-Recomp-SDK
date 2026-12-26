#!/usr/bin/env bash
# Run from repository root on the macOS runner.
set -euo pipefail
case "${1:-Release}" in
    Debug) flags=(-O0 -DDEBUG=1) ;;
    Release) flags=(-O2 -DNDEBUG) ;;
    *) echo "Use Debug or Release" >&2; exit 2 ;;
esac
test -s build/guest.cpp
xcodebuild -version
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
xcrun --sdk iphoneos --show-sdk-version
if ! xcrun --sdk iphoneos metal --version >/dev/null 2>&1; then
    xcodebuild -downloadComponent MetalToolchain
fi
stage=$(mktemp -d build/stage.XXXXXXXX)
app="$stage/Payload/Recomp.app"
mkdir -p "$app"
cp platform/ios/Info.plist "$app/Info.plist"
plutil -lint "$app/Info.plist"
for stage_name in vert frag; do
    xcrun --sdk iphoneos metal -target air64-apple-ios16.0 \
        -c "build/shaders/triangle.$stage_name.metal" -o "$stage/$stage_name.air"
done
xcrun --sdk iphoneos metallib "$stage/vert.air" "$stage/frag.air" -o "$app/default.metallib"
common=(-target arm64-apple-ios16.0 -isysroot "$sdk" -std=c++20 -g -Iruntime -I. "${flags[@]}")
xcrun --sdk iphoneos clang++ "${common[@]}" -c build/guest.cpp -o "$stage/guest.o"
xcrun --sdk iphoneos clang++ "${common[@]}" -fobjc-arc -c platform/ios/main.mm -o "$stage/main.o"
xcrun --sdk iphoneos clang++ "${common[@]}" "$stage/main.o" "$stage/guest.o" \
    -framework UIKit -framework Foundation -framework Metal -framework MetalKit \
    -framework QuartzCore -framework AudioToolbox -framework GameController \
    -Wl,-no_adhoc_codesign -o "$app/Recomp"
xcrun dsymutil "$app/Recomp" -o build/Recomp.app.dSYM
xcrun lipo "$app/Recomp" -verify_arch arm64
xcrun vtool -show-build "$app/Recomp" | grep -E 'platform +IOS$'
if codesign -d "$app/Recomp" 2>/dev/null; then echo 'Unexpected signature' >&2; exit 1; fi
test -s "$app/default.metallib"
(cd "$stage" && zip -q -r Recomp.ipa Payload)
unzip -t "$stage/Recomp.ipa"
mv "$stage/Recomp.ipa" build/Recomp.ipa
shasum -a 256 build/Recomp.ipa
