#!/usr/bin/env bash
set -euo pipefail

OUT_DIR="/tmp/vdave_cross_test"
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

build_target() {
    local label="$1" os="$2" arch="$3" cc="$4" out="$5" runner="${6:-}"
    echo "=== $label ==="
    if ! command -v "$cc" >/dev/null 2>&1; then
        echo "SKIP: $cc not found"
        return 0
    fi
    v -os "$os" -arch "$arch" -cc "$cc" -o "$out" libs/dave/dave_test.v
    echo "OK: compiled $out"
    if [[ -n "$runner" ]] && command -v "$runner" >/dev/null 2>&1; then
        WINEDEBUG=-all "$runner" "$out"
    fi
}

echo "=== 1. Native Linux x86_64 ==="
v -cc gcc test libs/dave/dave_test.v

build_target "2. Linux x86 (32-bit)"   linux   i386  i686-linux-gnu-gcc     "$OUT_DIR/test_linux_x86"       qemu-i386-static
build_target "3. Linux ARM64"          linux   arm64 aarch64-linux-gnu-gcc  "$OUT_DIR/test_linux_arm64"     qemu-aarch64-static
build_target "4. Windows x86 (32-bit)" windows i386  i686-w64-mingw32-gcc   "$OUT_DIR/test_win_x86.exe"     wine
build_target "5. Windows x86_64"       windows amd64 x86_64-w64-mingw32-gcc "$OUT_DIR/test_win_x86_64.exe"  wine64
build_target "6. Windows ARM64"        windows arm64 aarch64-w64-mingw32-gcc "$OUT_DIR/test_win_arm64.exe" ""

echo "=== Built Binaries ==="
file "$OUT_DIR"/*
