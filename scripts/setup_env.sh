#!/usr/bin/env bash
set -euo pipefail

CROSS_DIR="thirdparty/cross"
LLVM_MINGW_TAG="20250305"
LLVM_MINGW_DIST="llvm-mingw-${LLVM_MINGW_TAG}-ucrt-ubuntu-20.04-x86_64"
MSYS2_BASE="https://repo.msys2.org/mingw"
CURL_OPTS=(-fsSL --retry 3 --retry-delay 2 -A "Mozilla/5.0 (X11; Linux x86_64)")
JOBS="$(nproc 2>/dev/null || echo 4)"

# --- Clean mode (NEVER touches V toolchain, dave, or ffmpeg) ---
clean_env() {
    echo "=== Cleaning MoonVine Cross-Compilation Artifacts (V, dave, ffmpeg untouched) ==="
    rm -rf "${CROSS_DIR}"
    rm -f lib/linux_arm64/libpq.so lib/linux_arm64/libmariadb.so lib/linux_arm64/libmysqlclient.so lib/linux_arm64/libz.so
    rm -f lib/linux_x86/libpq.so lib/linux_x86/libmariadb.so lib/linux_x86/libmysqlclient.so lib/linux_x86/libz.so

    for arch in windows_x86_64 windows_x86 windows_arm64; do
        rm -rf "lib/${arch}/include" "lib/${arch}/bin" "lib/${arch}/cmake" "lib/${arch}/pkgconfig"
        rm -f "lib/${arch}"/lib*.a "lib/${arch}"/*.lib "lib/${arch}/.pg17_static_ok" "lib/${arch}/.mariadb34_static_ok"
    done

    echo "[✓] Cleaned cross-compilation sysroots and downloaded DB/TLS libraries."
    echo "    (V compiler at '$(command -v v || echo "PATH")', dave, and ffmpeg were NOT touched.)"
}

if [[ "${1:-}" == "--clean" || "${1:-}" == "clean" ]]; then
    clean_env
    exit 0
fi

echo "=== MoonVine Cross-Compilation Environment Setup (All 6 Targets) ==="

# 1. Verify V compiler exists
if ! command -v v &> /dev/null; then
    echo "[!] V compiler ('v') not found in PATH."
    echo "    Please install V first: https://github.com/vlang/v#installing-v-from-source"
    exit 1
else
    echo "[✓] Found V: $(v version)"
fi

if [[ "$(uname -s)" != "Linux" ]]; then
    echo "[!] This setup script targets a Linux x86_64 build host."
    exit 1
fi

# 2. Install host toolchains + Debian multiarch libraries (SQLite3, PostgreSQL, MariaDB, OpenSSL, zlib)
ensure_linux_symlinks() {
    mkdir -p lib/linux_arm64 lib/linux_x86 lib/linux_x86_64

    ln -sf /usr/lib/aarch64-linux-gnu/libpq.so.5 lib/linux_arm64/libpq.so
    ln -sf /usr/lib/aarch64-linux-gnu/libmariadb.so.3 lib/linux_arm64/libmariadb.so
    ln -sf /usr/lib/aarch64-linux-gnu/libmariadb.so.3 lib/linux_arm64/libmysqlclient.so
    ln -sf /usr/lib/aarch64-linux-gnu/libz.so.1 lib/linux_arm64/libz.so

    ln -sf /usr/lib/i386-linux-gnu/libpq.so.5 lib/linux_x86/libpq.so
    ln -sf /usr/lib/i386-linux-gnu/libmariadb.so.3 lib/linux_x86/libmariadb.so
    ln -sf /usr/lib/i386-linux-gnu/libmariadb.so.3 lib/linux_x86/libmysqlclient.so
    ln -sf /usr/lib/i386-linux-gnu/libz.so.1 lib/linux_x86/libz.so
}

install_linux_packages() {
    local need_apt=false
    for cmd in gcc i686-linux-gnu-gcc aarch64-linux-gnu-gcc x86_64-w64-mingw32-gcc i686-w64-mingw32-gcc cmake meson ninja pkg-config curl unzip xz zstd python3; do
        if ! command -v "${cmd}" &> /dev/null; then
            need_apt=true
            break
        fi
    done
    for f in \
        /usr/include/sqlite3.h \
        /usr/include/postgresql/libpq-fe.h \
        /usr/include/mariadb/mysql.h \
        /usr/include/openssl/ssl.h \
        /usr/lib/aarch64-linux-gnu/libpq.so.5 \
        /usr/lib/aarch64-linux-gnu/libmariadb.so.3 \
        /usr/lib/aarch64-linux-gnu/libz.so.1 \
        /usr/lib/i386-linux-gnu/libpq.so.5 \
        /usr/lib/i386-linux-gnu/libmariadb.so.3 \
        /usr/lib/i386-linux-gnu/libz.so.1; do
        if [[ ! -e "${f}" ]]; then
            need_apt=true
            break
        fi
    done

    if [[ "${need_apt}" == false ]]; then
        echo "[✓] Host toolchains and Linux multiarch libraries already installed"
        ensure_linux_symlinks
        return
    fi

    if command -v apt-get &> /dev/null; then
        echo "[*] Detected Debian/Ubuntu (apt). Enabling multiarch (arm64, i386)..."
        sudo dpkg --add-architecture arm64
        sudo dpkg --add-architecture i386
        sudo apt-get update

        sudo apt-get install -y \
            build-essential \
            cmake \
            meson \
            ninja-build \
            pkg-config \
            curl \
            unzip \
            xz-utils \
            zstd \
            tar \
            python3 \
            gcc-i686-linux-gnu \
            binutils-i686-linux-gnu \
            gcc-aarch64-linux-gnu \
            binutils-aarch64-linux-gnu \
            mingw-w64 \
            clang \
            lld \
            llvm \
            libsqlite3-dev \
            libpq-dev \
            libmariadb-dev-compat \
            libssl-dev \
            zlib1g-dev \
            libsqlite3-dev:arm64 \
            libssl-dev:arm64 \
            zlib1g:arm64 \
            libpq5:arm64 \
            libmariadb3:arm64 \
            libsqlite3-dev:i386 \
            libssl-dev:i386 \
            zlib1g:i386 \
            libpq5:i386 \
            libmariadb3:i386

        ensure_linux_symlinks
    else
        echo "[!] Currently automated multiarch + Windows sysroot provisioning supports Debian/Ubuntu (apt-get)."
        exit 1
    fi
}

# 3. Ensure struct C.FILETIME has @[typedef] in V stdlib & project files
patch_vlib_windows_typedefs() {
    python3 -c '
import glob, os, re, subprocess

v_bin = subprocess.check_output(["which", "v"]).decode().strip()
v_root = os.path.dirname(os.path.realpath(v_bin))
pattern = re.compile(r"(?<!@\[typedef\]\n)(^[ \t]*(?:pub[ \t]+)?struct[ \t]+C\.FILETIME\b)", re.M)

patched = 0
for root in [os.path.join(v_root, "vlib"), os.getcwd()]:
    for path in glob.glob(os.path.join(root, "**", "*.v"), recursive=True):
        if "/thirdparty/cross/" in path:
            continue
        try:
            txt = open(path, "r", encoding="utf-8").read()
        except Exception:
            continue
        new_txt, n = pattern.subn(r"@[typedef]\n\1", txt)
        if n > 0:
            open(path, "w", encoding="utf-8").write(new_txt)
            print(f"[✓] Patched @[typedef] on struct C.FILETIME in {path}")
            patched += 1

if patched == 0:
    print("[✓] struct C.FILETIME @[typedef] annotations already up to date")
'
}

# 4. Download llvm-mingw for windows-arm64 (aarch64-w64-mingw32 CRT + headers)
setup_llvm_mingw() {
    local dest="${CROSS_DIR}/llvm-mingw"
    if [[ -x "${dest}/bin/aarch64-w64-mingw32-clang" ]]; then
        echo "[✓] llvm-mingw already present at ${dest}"
        return
    fi

    echo ""
    echo "=== Installing llvm-mingw (${LLVM_MINGW_TAG}) for windows-arm64 ==="
    mkdir -p "${CROSS_DIR}"
    local archive="${CROSS_DIR}/${LLVM_MINGW_DIST}.tar.xz"
    curl "${CURL_OPTS[@]}" "https://github.com/mstorsjo/llvm-mingw/releases/download/${LLVM_MINGW_TAG}/${LLVM_MINGW_DIST}.tar.xz" -o "${archive}"
    rm -rf "${dest}"
    tar -xJf "${archive}" -C "${CROSS_DIR}"
    mv "${CROSS_DIR}/${LLVM_MINGW_DIST}" "${dest}"
    rm -f "${archive}"
    echo "[✓] Installed llvm-mingw to ${dest}"
}

# 5. Build static SQLite3 from official amalgamation for all 3 Windows targets (in parallel)
setup_windows_sqlite() {
    if [[ -f "lib/windows_x86_64/libsqlite3.a" && -f "lib/windows_x86/libsqlite3.a" && -f "lib/windows_arm64/libsqlite3.a" ]]; then
        echo "[✓] Windows static SQLite3 already built"
        return
    fi

    local sqlite_ver="3490100"
    local sqlite_year="2025"
    local tmp_dir
    tmp_dir="$(mktemp -d)"

    echo ""
    echo "=== Building Static SQLite3 for Windows Targets ==="
    curl "${CURL_OPTS[@]}" "https://www.sqlite.org/${sqlite_year}/sqlite-amalgamation-${sqlite_ver}.zip" -o "${tmp_dir}/sqlite.zip"
    unzip -q "${tmp_dir}/sqlite.zip" -d "${tmp_dir}"
    local src_dir="${tmp_dir}/sqlite-amalgamation-${sqlite_ver}"

    build_sqlite_arch() {
        local arch="$1" cc="$2" ar="$3" obj="$4"
        mkdir -p "lib/${arch}/include"
        cp "${src_dir}/sqlite3.h" "${src_dir}/sqlite3ext.h" "lib/${arch}/include/"
        "${cc}" -O3 -DSQLITE_THREADSAFE=1 -c "${src_dir}/sqlite3.c" -o "${tmp_dir}/${obj}"
        "${ar}" rcs "lib/${arch}/libsqlite3.a" "${tmp_dir}/${obj}"
        echo "  [✓] lib/${arch}/libsqlite3.a"
    }

    build_sqlite_arch "windows_x86_64" "x86_64-w64-mingw32-gcc" "x86_64-w64-mingw32-ar" "sqlite3_win64.o" &
    build_sqlite_arch "windows_x86" "i686-w64-mingw32-gcc" "i686-w64-mingw32-ar" "sqlite3_win32.o" &
    build_sqlite_arch "windows_arm64" "${CROSS_DIR}/llvm-mingw/bin/aarch64-w64-mingw32-clang" "${CROSS_DIR}/llvm-mingw/bin/llvm-ar" "sqlite3_winarm64.o" &
    wait

    rm -rf "${tmp_dir}"
}

# Normalize MSYS2 lib/include layout so -Ilib/<arch>/include and -lmariadb work out of the box
normalize_msys2_layout() {
    local out_dir="$1"
    if [[ -f "${out_dir}/libmariadbclient.a" && ! -f "${out_dir}/libmariadb.a" ]]; then
        cp -f "${out_dir}/libmariadbclient.a" "${out_dir}/libmariadb.a"
    fi
    if [[ -f "${out_dir}/libmariadb.a" && ! -f "${out_dir}/libmysqlclient.a" ]]; then
        cp -f "${out_dir}/libmariadb.a" "${out_dir}/libmysqlclient.a"
    fi
    if [[ -d "${out_dir}/include/mariadb" && ! -f "${out_dir}/include/mysql.h" ]]; then
        cp -rf "${out_dir}/include/mariadb/"* "${out_dir}/include/"
    fi
}

# 6. Fetch & extract MSYS2 packages (OpenSSL + compression/intl deps)
install_msys2_pkgs() {
    local repo="$1"       # ucrt64 | clangarm64
    local pkg_prefix="$2" # mingw-w64-ucrt-x86_64 | mingw-w64-clang-aarch64
    local out_dir="$3"    # lib/windows_x86_64 | lib/windows_arm64

    if [[ -f "${out_dir}/libssl.a" && -f "${out_dir}/libzstd.a" && -f "${out_dir}/libintl.a" ]]; then
        echo "[✓] MSYS2 (${repo}) libraries already installed in ${out_dir}"
        return
    fi

    echo "[*] Fetching MSYS2 (${repo}) package index from repo.msys2.org..."
    local tmp_dir
    tmp_dir="$(mktemp -d)"
    curl "${CURL_OPTS[@]}" "${MSYS2_BASE}/${repo}/${repo}.db.tar.zst" -o "${tmp_dir}/db.tar.zst"
    tar --zstd -xf "${tmp_dir}/db.tar.zst" -C "${tmp_dir}"

    local wanted=(
        "openssl"
        "zlib"
        "zstd"
        "lz4"
        "libiconv"
        "gettext-runtime"
        "libpsl"
        "nghttp2"
        "nghttp3"
        "ngtcp2"
        "brotli"
        "libidn2"
        "libunistring"
        "c-ares"
    )

    mkdir -p "${out_dir}/include" "${tmp_dir}/extract" "${tmp_dir}/pkgs"

    local filenames
    filenames="$(awk -v prefix="${pkg_prefix}-" -v pkgs="${wanted[*]}" '
        BEGIN {
            n = split(pkgs, arr, " ")
            for (i = 1; i <= n; i++) want[prefix arr[i]] = 1
        }
        FNR == 1 { name = ""; fname = "" }
        /%NAME%/ { getline name; next }
        /%FILENAME%/ { getline fname; if (name in want) print fname; next }
    ' "${tmp_dir}"/*/desc)"

    echo "[*] Downloading & extracting MSYS2 (${repo}) packages in parallel..."
    printf '%s\n' "${filenames}" | xargs -r -P 8 -I{} bash -c '
        fname="$1"; url="$2"; tmp="$3"
        echo "  [+] Downloading ${fname}..."
        curl -fsSL --retry 3 --retry-delay 2 -A "Mozilla/5.0 (X11; Linux x86_64)" "${url}/${fname}" -o "${tmp}/pkgs/${fname}"
    ' _ "{}" "${MSYS2_BASE}/${repo}" "${tmp_dir}"

    for pkg_file in "${tmp_dir}/pkgs/"*.pkg.tar.zst; do
        [[ -f "${pkg_file}" ]] || continue
        tar --zstd -xf "${pkg_file}" -C "${tmp_dir}/extract"
    done

    local subroot="${tmp_dir}/extract/${repo}"
    if [[ -d "${subroot}/include" ]]; then
        cp -rf "${subroot}/include/"* "${out_dir}/include/"
    fi
    if [[ -d "${subroot}/lib" ]]; then
        find "${subroot}/lib" -maxdepth 1 -name "*.a" ! -name "*.dll.a" -exec cp -f {} "${out_dir}/" \;
    fi

    rm -rf "${tmp_dir}"
}

# 7. Build static libva (libva.a + libva_win32.a) for all 3 Windows targets so -static FFmpeg links cleanly
setup_windows_libva() {
    for arch in windows_arm64 windows_x86_64 windows_x86; do
        [[ -f "lib/${arch}/va.lib" ]] && cp -f "lib/${arch}/va.lib" "lib/${arch}/libva.a"
        [[ -f "lib/${arch}/va_win32.lib" ]] && cp -f "lib/${arch}/va_win32.lib" "lib/${arch}/libva_win32.a"
    done

    if [[ -f "lib/windows_arm64/libva.a" && -f "lib/windows_arm64/libva_win32.a" && \
          -f "lib/windows_x86_64/libva.a" && -f "lib/windows_x86_64/libva_win32.a" && \
          -f "lib/windows_x86/libva.a" && -f "lib/windows_x86/libva_win32.a" ]]; then
        echo "[✓] Static libva already built for all Windows targets"
        return
    fi

    if ! command -v meson &> /dev/null; then
        sudo apt-get install -y meson ninja-build
    fi

    local tmp_dir
    tmp_dir="$(mktemp -d)"

    echo ""
    echo "=== Building Static libva (libva.a + libva_win32.a) for Windows Targets ==="
    curl "${CURL_OPTS[@]}" "https://github.com/intel/libva/archive/refs/tags/2.22.0.tar.gz" -o "${tmp_dir}/libva.tar.gz"
    tar -xzf "${tmp_dir}/libva.tar.gz" -C "${tmp_dir}"

    build_libva_arch() {
        local arch="$1" cpu_family="$2" cpu="$3" cc="$4" ar="$5" strip_bin="$6" windres="$7"
        local out_dir
        out_dir="$(pwd)/lib/${arch}"
        if [[ -f "${out_dir}/libva.a" && -f "${out_dir}/libva_win32.a" ]]; then
            echo "  [✓] libva (${arch}) already built"
            return
        fi

        echo "  [+] Building libva 2.22.0 (${arch})..."
        cat > "${tmp_dir}/cross_${arch}.txt" <<EOF
[binaries]
c = '${cc}'
ar = '${ar}'
strip = '${strip_bin}'
windres = '${windres}'

[host_machine]
system = 'windows'
cpu_family = '${cpu_family}'
cpu = '${cpu}'
endian = 'little'
EOF
        meson setup "${tmp_dir}/build_${arch}" "${tmp_dir}/libva-2.22.0" \
            --cross-file "${tmp_dir}/cross_${arch}.txt" \
            --prefix="${out_dir}" \
            --libdir=. \
            --includedir=include \
            --default-library=static \
            -Denable_docs=false \
            -Dwith_win32=yes \
            -Dwith_x11=no \
            -Dwith_glx=no \
            -Dwith_wayland=no > "${tmp_dir}/libva_${arch}.log" 2>&1 || { tail -n 30 "${tmp_dir}/libva_${arch}.log"; exit 1; }

        ninja -C "${tmp_dir}/build_${arch}" -j"${JOBS}" install > "${tmp_dir}/libva_${arch}_install.log" 2>&1 || { tail -n 30 "${tmp_dir}/libva_${arch}_install.log"; exit 1; }
        find "${tmp_dir}/build_${arch}" -name "*va*.a" -o -name "*va*.lib" | while read -r f; do
            base="$(basename "${f}")"
            case "${base}" in
                *va_win32*) cp -f "${f}" "${out_dir}/libva_win32.a" ;;
                *va*)       cp -f "${f}" "${out_dir}/libva.a" ;;
            esac
        done
        echo "  [✓] Built lib/${arch}/libva.a & libva_win32.a"
    }

    local llvm_bin
    llvm_bin="$(pwd)/${CROSS_DIR}/llvm-mingw/bin"

    build_libva_arch "windows_x86_64" "x86_64" "x86_64" \
        "x86_64-w64-mingw32-gcc" "x86_64-w64-mingw32-ar" "x86_64-w64-mingw32-strip" "x86_64-w64-mingw32-windres"

    build_libva_arch "windows_x86" "x86" "i686" \
        "i686-w64-mingw32-gcc" "i686-w64-mingw32-ar" "i686-w64-mingw32-strip" "i686-w64-mingw32-windres"

    build_libva_arch "windows_arm64" "aarch64" "aarch64" \
        "${llvm_bin}/aarch64-w64-mingw32-clang" "${llvm_bin}/llvm-ar" "${llvm_bin}/llvm-strip" "${llvm_bin}/aarch64-w64-mingw32-windres"

    rm -rf "${tmp_dir}"
}

# 8. Build clean static PostgreSQL 17.4 libpq (libpq.a + libpgcommon.a + libpgport.a) for all 3 Windows targets
setup_windows_libpq_all() {
    local need_pg=false
    for arch in windows_x86_64 windows_x86 windows_arm64; do
        if [[ ! -f "lib/${arch}/.pg17_static_ok" ]]; then
            need_pg=true
            break
        fi
    done

    if [[ "${need_pg}" == false ]]; then
        echo "[✓] Clean static PostgreSQL 17.4 libpq already built for all Windows targets"
        return
    fi

    local tmp_dir
    tmp_dir="$(mktemp -d)"

    echo ""
    echo "=== Building Clean Static PostgreSQL 17.4 libpq for Windows Targets ==="
    curl "${CURL_OPTS[@]}" "https://ftp.postgresql.org/pub/source/v17.4/postgresql-17.4.tar.bz2" -o "${tmp_dir}/pg.tar.bz2"
    tar -xjf "${tmp_dir}/pg.tar.bz2" -C "${tmp_dir}"

    sed -i 's/#define sigsetjmp(x,y) __builtin_setjmp(x)/#define sigsetjmp(x,y) setjmp(x)/g; s/#define siglongjmp __builtin_longjmp/#define siglongjmp longjmp/g' \
        "${tmp_dir}/postgresql-17.4/src/include/c.h"

    build_pg_target() {
        local arch="$1" host="$2" cc="$3" ar="$4" ranlib="$5" windres="$6"
        local out_dir
        out_dir="$(pwd)/lib/${arch}"
        if [[ -f "${out_dir}/.pg17_static_ok" ]]; then
            echo "  [✓] PostgreSQL libpq (${arch}) already built"
            return
        fi

        echo "  [+] Building PostgreSQL 17.4 libpq (${arch})..."
        local bdir="${tmp_dir}/build_${arch}"
        mkdir -p "${bdir}" "${out_dir}/include"
        (
            cd "${bdir}"
            "${tmp_dir}/postgresql-17.4/configure" \
                --host="${host}" \
                --prefix="${out_dir}" \
                --libdir="${out_dir}" \
                --includedir="${out_dir}/include" \
                --without-icu --without-readline --with-zlib --with-ssl=openssl \
                --with-system-tzdata=/usr/share/zoneinfo \
                CC="${cc}" AR="${ar}" RANLIB="${ranlib}" WINDRES="${windres}" \
                CPPFLAGS="-I${out_dir}/include" \
                LDFLAGS="-L${out_dir}" \
                LIBS="-lcrypt32 -lws2_32 -lgdi32"
            make -C src/backend generated-headers -j"${JOBS}"
            make -C src/include -j"${JOBS}" install
            make -C src/common -j"${JOBS}" install
            make -C src/port -j"${JOBS}" install
            make -C src/interfaces/libpq -j"${JOBS}" install
        ) > "${tmp_dir}/pg_${arch}.log" 2>&1 || { tail -n 40 "${tmp_dir}/pg_${arch}.log"; exit 1; }

        touch "${out_dir}/.pg17_static_ok"
        echo "  [✓] Built lib/${arch}/libpq.a (+ libpgcommon.a, libpgport.a)"
    }

    local llvm_bin
    llvm_bin="$(pwd)/${CROSS_DIR}/llvm-mingw/bin"

    build_pg_target "windows_x86_64" "x86_64-w64-mingw32" \
        "x86_64-w64-mingw32-gcc" "x86_64-w64-mingw32-ar" "x86_64-w64-mingw32-ranlib" "x86_64-w64-mingw32-windres"

    build_pg_target "windows_x86" "i686-w64-mingw32" \
        "i686-w64-mingw32-gcc" "i686-w64-mingw32-ar" "i686-w64-mingw32-ranlib" "i686-w64-mingw32-windres"

    build_pg_target "windows_arm64" "aarch64-w64-mingw32" \
        "${llvm_bin}/aarch64-w64-mingw32-clang" "${llvm_bin}/llvm-ar" "${llvm_bin}/llvm-ranlib" "${llvm_bin}/aarch64-w64-mingw32-windres"

    rm -rf "${tmp_dir}"
}

# 9. Build static zlib + OpenSSL for windows-x86 (i686)
setup_windows_x86_ssl() {
    local out_dir
    out_dir="$(pwd)/lib/windows_x86"

    if [[ -f "${out_dir}/libz.a" && -f "${out_dir}/libssl.a" && -f "${out_dir}/libcrypto.a" ]]; then
        echo "[✓] Static zlib & OpenSSL for windows-x86 already built"
        return
    fi

    local tmp_dir
    tmp_dir="$(mktemp -d)"

    echo ""
    echo "=== Building Static zlib & OpenSSL for windows-x86 (i686) ==="
    mkdir -p "${out_dir}/include"

    if [[ ! -f "${out_dir}/libz.a" ]]; then
        echo "  [+] Building zlib (i686-w64-mingw32)..."
        curl "${CURL_OPTS[@]}" "https://github.com/madler/zlib/releases/download/v1.3.1/zlib-1.3.1.tar.gz" -o "${tmp_dir}/zlib.tar.gz"
        tar -xzf "${tmp_dir}/zlib.tar.gz" -C "${tmp_dir}"
        make -C "${tmp_dir}/zlib-1.3.1" -f win32/Makefile.gcc \
            PREFIX=i686-w64-mingw32- \
            DESTDIR="${out_dir}/" \
            INCLUDE_PATH=include \
            LIBRARY_PATH=. \
            BINARY_PATH=bin \
            install -j"${JOBS}" > "${tmp_dir}/zlib.log" 2>&1 || { tail -n 30 "${tmp_dir}/zlib.log"; exit 1; }
        rm -rf "${out_dir}/bin"
    fi

    if [[ ! -f "${out_dir}/libssl.a" || ! -f "${out_dir}/libcrypto.a" ]]; then
        echo "  [+] Building OpenSSL 3.4.1 (i686-w64-mingw32)..."
        curl "${CURL_OPTS[@]}" "https://github.com/openssl/openssl/releases/download/openssl-3.4.1/openssl-3.4.1.tar.gz" -o "${tmp_dir}/openssl.tar.gz"
        tar -xzf "${tmp_dir}/openssl.tar.gz" -C "${tmp_dir}"
        (
            cd "${tmp_dir}/openssl-3.4.1"
            ./Configure mingw --cross-compile-prefix=i686-w64-mingw32- \
                --prefix="${out_dir}" --libdir=. --openssldir="${out_dir}/ssl" \
                no-shared no-tests no-apps no-docs
            make -j"${JOBS}" build_libs
            make install_dev
        ) > "${tmp_dir}/openssl.log" 2>&1 || { tail -n 40 "${tmp_dir}/openssl.log"; exit 1; }
        rm -rf "${out_dir}/ssl"
    fi

    rm -rf "${tmp_dir}"
}

# 10. Build clean static MariaDB Connector/C 3.4.4 (-DWITH_CURL=OFF) for all 3 Windows targets
setup_windows_mariadb_all() {
    local need_mdb=false
    for arch in windows_x86_64 windows_x86 windows_arm64; do
        if [[ ! -f "lib/${arch}/.mariadb34_static_ok" ]]; then
            need_mdb=true
            break
        fi
    done

    if [[ "${need_mdb}" == false ]]; then
        echo "[✓] Clean static MariaDB Connector/C 3.4.4 already built for all Windows targets"
        return
    fi

    local tmp_dir
    tmp_dir="$(mktemp -d)"

    echo ""
    echo "=== Building Clean Static MariaDB Connector/C 3.4.4 for Windows Targets ==="
    curl "${CURL_OPTS[@]}" "https://github.com/mariadb-corporation/mariadb-connector-c/archive/refs/tags/v3.4.4.tar.gz" -o "${tmp_dir}/mariadb.tar.gz"
    tar -xzf "${tmp_dir}/mariadb.tar.gz" -C "${tmp_dir}"

    python3 -c '
p = "'"${tmp_dir}"'/mariadb-connector-c-3.4.4/libmariadb/ma_client_plugin.c.in"
s = open(p).read().replace("struct st_mysql_client_plugin * STDCALL\nmysql_load_plugin(", "struct st_mysql_client_plugin *\nmysql_load_plugin(")
open(p, "w").write(s)
'

    build_mariadb_target() {
        local arch="$1" proc="$2" cc="$3" rc="$4"
        local out_dir
        out_dir="$(pwd)/lib/${arch}"
        if [[ -f "${out_dir}/.mariadb34_static_ok" ]]; then
            echo "  [✓] MariaDB Connector/C (${arch}) already built"
            return
        fi

        echo "  [+] Building MariaDB Connector/C 3.4.4 (${arch})..."
        rm -rf "${out_dir}/include/mariadb" \
               "${out_dir}/include"/mysql*.h \
               "${out_dir}/include"/mariadb*.h \
               "${out_dir}/include"/ma_*.h \
               "${out_dir}/include/errmsg.h"

        local bdir="${tmp_dir}/build_${arch}"
        cat > "${tmp_dir}/toolchain_${arch}.cmake" <<EOF
set(CMAKE_SYSTEM_NAME Windows)
set(CMAKE_SYSTEM_PROCESSOR ${proc})
set(CMAKE_C_COMPILER ${cc})
set(CMAKE_RC_COMPILER ${rc})
set(CMAKE_FIND_ROOT_PATH "${out_dir}")
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
EOF
        (
            cmake -S "${tmp_dir}/mariadb-connector-c-3.4.4" -B "${bdir}" \
                -DCMAKE_TOOLCHAIN_FILE="${tmp_dir}/toolchain_${arch}.cmake" \
                -DCMAKE_INSTALL_PREFIX="${out_dir}" \
                -DCMAKE_C_FLAGS="-O3 -std=gnu11 -Wno-incompatible-pointer-types -Wno-int-conversion -Wno-implicit-function-declaration" \
                -DINSTALL_LIBDIR=. \
                -DINSTALL_INCLUDEDIR=include \
                -DWITH_EXTERNAL_ZLIB=ON \
                -DZLIB_INCLUDE_DIR="${out_dir}/include" \
                -DZLIB_LIBRARY="${out_dir}/libz.a" \
                -DWITH_SSL=OPENSSL \
                -DOPENSSL_INCLUDE_DIR="${out_dir}/include" \
                -DOPENSSL_SSL_LIBRARY="${out_dir}/libssl.a" \
                -DOPENSSL_CRYPTO_LIBRARY="${out_dir}/libcrypto.a" \
                -DWITH_MYSQLCOMPAT=ON \
                -DWITH_CURL=OFF \
                -DWITH_UNIT_TESTS=OFF &&
            cmake --build "${bdir}" --target mariadbclient -j"${JOBS}" &&
            cp -f "${bdir}/libmariadb/libmariadbclient.a" "${out_dir}/libmariadbclient.a" &&
            cp -f "${bdir}/libmariadb/libmariadbclient.a" "${out_dir}/libmariadb.a" &&
            cp -f "${bdir}/libmariadb/libmariadbclient.a" "${out_dir}/libmysqlclient.a" &&
            cp -rf "${tmp_dir}/mariadb-connector-c-3.4.4/include/"* "${out_dir}/include/" &&
            cp -rf "${bdir}/include/"* "${out_dir}/include/"
        ) > "${tmp_dir}/mariadb_${arch}.log" 2>&1 || { grep -n -A 6 "error:" "${tmp_dir}/mariadb_${arch}.log" | head -n 40; exit 1; }

        normalize_msys2_layout "${out_dir}"
        touch "${out_dir}/.mariadb34_static_ok"
        echo "  [✓] Built lib/${arch}/libmariadb.a"
    }

    local llvm_bin
    llvm_bin="$(pwd)/${CROSS_DIR}/llvm-mingw/bin"

    build_mariadb_target "windows_x86_64" "x86_64" "x86_64-w64-mingw32-gcc" "x86_64-w64-mingw32-windres"
    build_mariadb_target "windows_x86"    "i686"   "i686-w64-mingw32-gcc"   "i686-w64-mingw32-windres"
    build_mariadb_target "windows_arm64"  "ARM64"  "${llvm_bin}/aarch64-w64-mingw32-clang" "${llvm_bin}/aarch64-w64-mingw32-windres"

    rm -rf "${tmp_dir}"
}

setup_windows_libs() {
    echo ""
    echo "=== Installing Windows Target Libraries (PostgreSQL, MariaDB, OpenSSL, libva) ==="
    install_msys2_pkgs "ucrt64"     "mingw-w64-ucrt-x86_64"   "lib/windows_x86_64"
    install_msys2_pkgs "clangarm64" "mingw-w64-clang-aarch64" "lib/windows_arm64"
    setup_windows_libva
    setup_windows_x86_ssl
    setup_windows_libpq_all
    setup_windows_mariadb_all
}

# 11. Build Boehm GC static lib for windows-arm64 from V's thirdparty/libgc source
setup_windows_arm64_gc() {
    local v_exe v_root gc_dir out_lib
    v_exe="$(command -v v)"
    v_root="$(dirname "$(readlink -f "${v_exe}")")"
    gc_dir="${v_root}/thirdparty/libgc"
    out_lib="lib/windows_arm64/libgc.a"

    if [[ -f "${out_lib}" ]]; then
        echo "[✓] ${out_lib} already built"
        return
    fi

    if [[ ! -f "${gc_dir}/gc.c" ]]; then
        echo "[!] Could not locate V's libgc source at ${gc_dir}/gc.c"
        return
    fi

    echo ""
    echo "=== Building Boehm GC (libgc.a) for windows-arm64 ==="
    mkdir -p "${CROSS_DIR}/tmp_gc" lib/windows_arm64/include
    cp -rf "${gc_dir}/include/"* lib/windows_arm64/include/ 2>/dev/null || true
    "${CROSS_DIR}/llvm-mingw/bin/aarch64-w64-mingw32-clang" \
        -O3 -DGC_THREADS -DALL_INTERIOR_POINTERS -DNO_EXECUTE_PERMISSION -DGC_BUILTIN_ATOMIC \
        -Wno-implicit-function-declaration \
        -I"${gc_dir}" \
        -I"${gc_dir}/include" \
        -c "${gc_dir}/gc.c" -o "${CROSS_DIR}/tmp_gc/gc.o"
    "${CROSS_DIR}/llvm-mingw/bin/llvm-ar" rcs "${out_lib}" "${CROSS_DIR}/tmp_gc/gc.o"
    rm -rf "${CROSS_DIR}/tmp_gc"
    echo "[✓] Built ${out_lib}"
}

# 12. Build clock_gettime64 / nanosleep64 shim for MSYS2-built FFmpeg archives across all 3 Windows targets
setup_windows_winpthread_shim() {
    local tmp_dir
    tmp_dir="$(mktemp -d)"
    cat << 'EOF' > "${tmp_dir}/winpthread_shim.c"
#include <windows.h>
#include <stdint.h>
#include <time.h>

int clock_gettime64(int clk_id, struct timespec *tp) {
    (void)clk_id;
    if (!tp) return -1;
    LARGE_INTEGER freq, count;
    QueryPerformanceFrequency(&freq);
    QueryPerformanceCounter(&count);
    tp->tv_sec = (time_t)(count.QuadPart / freq.QuadPart);
    tp->tv_nsec = (long)(((count.QuadPart % freq.QuadPart) * 1000000000LL) / freq.QuadPart);
    return 0;
}

int nanosleep64(const struct timespec *req, struct timespec *rem) {
    (void)rem;
    if (!req) return -1;
    DWORD ms = (DWORD)(req->tv_sec * 1000 + (req->tv_nsec + 999999) / 1000000);
    Sleep(ms);
    return 0;
}
EOF

    if [[ ! -f "lib/windows_arm64/libwinpthread.a" ]]; then
        "${CROSS_DIR}/llvm-mingw/bin/aarch64-w64-mingw32-clang" -O3 -c "${tmp_dir}/winpthread_shim.c" -o "${tmp_dir}/shim_arm64.o"
        "${CROSS_DIR}/llvm-mingw/bin/llvm-ar" rcs "lib/windows_arm64/libwinpthread.a" "${tmp_dir}/shim_arm64.o"
        echo "[✓] Built lib/windows_arm64/libwinpthread.a"
    fi

    if [[ ! -f "lib/windows_x86_64/libwinpthread.a" ]]; then
        x86_64-w64-mingw32-gcc -O3 -c "${tmp_dir}/winpthread_shim.c" -o "${tmp_dir}/shim_x64.o"
        x86_64-w64-mingw32-ar rcs "lib/windows_x86_64/libwinpthread.a" "${tmp_dir}/shim_x64.o"
        echo "[✓] Built lib/windows_x86_64/libwinpthread.a"
    fi

    if [[ ! -f "lib/windows_x86/libwinpthread.a" ]]; then
        i686-w64-mingw32-gcc -O3 -c "${tmp_dir}/winpthread_shim.c" -o "${tmp_dir}/shim_x86.o"
        i686-w64-mingw32-ar rcs "lib/windows_x86/libwinpthread.a" "${tmp_dir}/shim_x86.o"
        echo "[✓] Built lib/windows_x86/libwinpthread.a"
    fi

    rm -rf "${tmp_dir}"
}

install_linux_packages
patch_vlib_windows_typedefs
setup_llvm_mingw
setup_windows_sqlite
setup_windows_libs
setup_windows_arm64_gc
setup_windows_winpthread_shim

# 13. Verify all 6 targets
echo ""
echo "=== Verifying Toolchains & Target Libraries ==="
ALL_OK=true

check_cmd() {
    if command -v "$1" &> /dev/null || [[ -x "$1" ]]; then
        echo "  [✓] $1 ($2)"
    else
        echo "  [✗] MISSING: $1 ($2)"
        ALL_OK=false
    fi
}

check_file() {
    if [[ -e "$1" ]]; then
        echo "  [✓] $2 ($1)"
    else
        echo "  [✗] MISSING: $2 ($1)"
        ALL_OK=false
    fi
}

check_cmd "gcc" "linux_x86_64"
check_cmd "i686-linux-gnu-gcc" "linux_x86"
check_cmd "aarch64-linux-gnu-gcc" "linux_arm64"
check_cmd "x86_64-w64-mingw32-gcc" "windows_x86_64"
check_cmd "i686-w64-mingw32-gcc" "windows_x86"
check_cmd "${CROSS_DIR}/llvm-mingw/bin/aarch64-w64-mingw32-clang" "windows_arm64"

for arch in linux_arm64 linux_x86; do
    check_file "lib/${arch}/libpq.so" "${arch} libpq"
    check_file "lib/${arch}/libmariadb.so" "${arch} libmariadb"
    check_file "lib/${arch}/libz.so" "${arch} libz"
done

for arch in windows_x86_64 windows_x86 windows_arm64; do
    check_file "lib/${arch}/include/sqlite3.h" "${arch} sqlite3.h"
    check_file "lib/${arch}/include/libpq-fe.h" "${arch} libpq-fe.h"
    check_file "lib/${arch}/include/mysql.h" "${arch} mysql.h"
    check_file "lib/${arch}/libsqlite3.a" "${arch} libsqlite3.a"
    check_file "lib/${arch}/libpq.a" "${arch} libpq.a"
    check_file "lib/${arch}/libmariadb.a" "${arch} libmariadb.a"
    check_file "lib/${arch}/libssl.a" "${arch} libssl.a"
    check_file "lib/${arch}/libcrypto.a" "${arch} libcrypto.a"
    check_file "lib/${arch}/libva.a" "${arch} libva.a"
    check_file "lib/${arch}/libva_win32.a" "${arch} libva_win32.a"
    check_file "lib/${arch}/libwinpthread.a" "${arch} libwinpthread.a"
done

check_file "lib/windows_arm64/libgc.a" "windows_arm64 libgc.a"

echo ""
if [[ "${ALL_OK}" == true ]]; then
    echo "=== Setup Complete! Run 'make build-all' (or 'make clean-env' to remove cross-env later) ==="
else
    echo "=== Setup finished with warnings above. ==="
    exit 1
fi
