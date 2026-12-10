#!/bin/sh
set -eu

root=$(cd "$(dirname "$0")/../.." && pwd)
build="$root/build/demo"
mkdir -p "$build"

swiftc -O -swift-version 5 -module-name VoltieDemo \
    "$root"/Voltie/Config/*.swift \
    "$root"/Voltie/Overlay/*.swift \
    "$root"/Voltie/Overlay/Styles/*.swift \
    "$root"/Voltie/Sound/SoundLibrary.swift \
    "$root"/scripts/demo/Sources/*.swift \
    "$root"/scripts/demo/Sources/*/*.swift \
    -o "$build/voltie-demo"

"$build/voltie-demo" --root "$root" "$@"
