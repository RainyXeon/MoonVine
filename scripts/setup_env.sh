#!/usr/bin/env bash
set -euo pipefail

echo "=== Moonvine Cross-Compilation Environment Setup ==="

# 1. Check for V compiler
if ! command -v v &> /dev/null; then
    echo "[!] V compiler ('v') not found in PATH."
    echo "    Please install V first: https://github.com/vlang/v#installing-v-from-source"
    exit 1
else
    echo "[✓] Found V: $(v version)"
fi

# 2. Detect OS / Package Manager and install toolchains
install_packages() {
    if command -v apt-get &> /dev/null; then
        echo "[*] Detected Debian/Ubuntu (apt). Installing cross-compilers..."
        sudo apt-get update
        sudo apt-get install -y \
            build-essential \
            gcc-i686-linux-gnu \
            binutils-i686-linux-gnu \
            gcc-aarch64-linux-gnu \
            binutils-aarch64-linux-gnu \
            mingw-w64 \
            clang \
            lld \
            llvm

    elif command -v dnf &> /dev/null; then
        echo "[*] Detected Fedora/RHEL (dnf). Installing cross-compilers..."
        sudo dnf install -y \
            gcc \
            gcc-c++ \
            glibc-devel.i686 \
            libgcc.i686 \
            gcc-aarch64-linux-gnu \
            binutils-aarch64-linux-gnu \
            mingw64-gcc \
            mingw32-gcc \
            clang \
            lld

    elif command -v pacman &> /dev/null; then
        echo "[*] Detected Arch Linux (pacman). Installing cross-compilers..."
        sudo pacman -Syu --needed --noconfirm \
            base-devel \
            gcc-multilib \
            aarch64-linux-gnu-gcc \
            aarch64-linux-gnu-binutils \
            mingw-w64-gcc \
            clang \
            lld

    else
        echo "[!] Unsupported package manager."
        echo "    Please manually install: gcc, i686-linux-gnu-gcc, aarch64-linux-gnu-gcc, mingw-w64, clang, and lld."
        exit 1
    fi
}

if [[ "$(uname -s)" == "Linux" ]]; then
    install_packages
else
    echo "[!] Non-Linux host detected ($(uname -s))."
    echo "    Please install mingw-w64, clang/lld, and Linux cross-compilers via your OS package manager."
    exit 1
fi

# 3. Verify all target compilers are available
echo ""
echo "=== Verifying Toolchains ==="
COMPILERS=(
    "gcc:linux_x86_64"
    "i686-linux-gnu-gcc:linux_x86"
    "aarch64-linux-gnu-gcc:linux_arm64"
    "x86_64-w64-mingw32-gcc:windows_x86_64"
    "i686-w64-mingw32-gcc:windows_x86"
    "clang:windows_arm64"
    "lld:windows_arm64 linker"
)

ALL_OK=true
for entry in "${COMPILERS[@]}"; do
    cmd="${entry%%:*}"
    target="${entry##*:}"
    if command -v "$cmd" &> /dev/null; then
        echo "  [✓] $cmd ($target)"
    else
        echo "  [✗] MISSING: $cmd ($target)"
        ALL_OK=false
    fi
done

echo ""
if [ "$ALL_OK" = true ]; then
    echo "=== Setup Complete! You can now run 'make build-all' ==="
else
    echo "=== Setup finished with missing toolchains. Check warnings above. ==="
    exit 1
fi
