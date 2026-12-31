#!/usr/bin/env bash
set -euo pipefail

CROSS_DIR="thirdparty/cross"
LLVM_MINGW_TAG="20250305"
LLVM_MINGW_DIST="llvm-mingw-${LLVM_MINGW_TAG}-ucrt-ubuntu-20.04-x86_64"
DL_CACHE="${MOONVINE_DL_CACHE:-/var/cache/moonvine-dl}"
CURL_OPTS=(-fsSL --retry 3 --retry-delay 2 -A "Mozilla/5.0 (X11; Linux x86_64)")
JOBS="$(nproc 2>/dev/null || echo 4)"

mkdir -p "${DL_CACHE}"

fetch_cached() {
    local url="$1" fname="$2" dest="$3"
    if [[ ! -s "${DL_CACHE}/${fname}" ]]; then
        local tmp_part
        tmp_part="$(mktemp "${DL_CACHE}/${fname}.part.XXXXXX")"
        curl "${CURL_OPTS[@]}" "${url}" -o "${tmp_part}"
        mv -f "${tmp_part}" "${DL_CACHE}/${fname}"
    fi
    cp -f "${DL_CACHE}/${fname}" "${dest}"
}


run_parallel() {
    local pids=()
    for fn in "$@"; do
        "${fn}" &
        pids+=($!)
    done
    for pid in "${pids[@]}"; do
        wait "${pid}"
    done
}

# --- Clean mode (NEVER touches V toolchain, dave, or ffmpeg) ---
clean_env() {
    echo "=== Cleaning MoonVine Cross-Compilation Artifacts (V, dave, ffmpeg untouched) ==="
    rm -rf "${CROSS_DIR}"
    for arch in linux_x86_64 linux_x86 linux_arm64; do
        rm -rf "lib/${arch}/include" "lib/${arch}/pkgconfig"
        rm -f "lib/${arch}/libpq.a" "lib/${arch}/libpgcommon.a" "lib/${arch}/libpgport.a" \
              "lib/${arch}/libpgcommon_shlib.a" "lib/${arch}/libpgport_shlib.a" \
              "lib/${arch}/.pg17_static_ok"
    done
    for arch in windows_x86_64 windows_x86 windows_arm64; do
        rm -rf "lib/${arch}/include" "lib/${arch}/bin" "lib/${arch}/cmake" "lib/${arch}/pkgconfig"
        rm -f "lib/${arch}"/lib*.a "lib/${arch}"/*.lib "lib/${arch}/.pg17_static_ok" "lib/${arch}/.mariadb34_static_ok"
    done
    echo "[✓] Cleaned cross-compilation sysroots and downloaded DB/TLS libraries."
}

if [[ "${1:-}" == "--clean" || "${1:-}" == "clean" ]]; then
    clean_env
    exit 0
fi

# Install native static .a dev packages for local Linux builds
install_linux_local_packages() {
    local need_apt=false
    if [[ ! -f /usr/include/sqlite3.h || ! -f /usr/include/mariadb/mysql.h || ! -f /usr/include/openssl/ssl.h ]]; then
        need_apt=true
    elif ! command -v bison &> /dev/null || ! command -v flex &> /dev/null; then
        need_apt=true
    fi

    if [[ "${need_apt}" == true ]] && command -v apt-get &> /dev/null; then
        echo "[*] Installing native Linux static development libraries..."
        sudo apt-get update
        sudo apt-get install -y --no-install-recommends \
            build-essential curl pkg-config tar xz-utils bzip2 bison flex \
            libsqlite3-dev libmariadb-dev libssl-dev zlib1g-dev libzstd-dev
    fi
}

# Build clean static PostgreSQL 17.4 libpq (--without-gssapi --without-ldap) for Linux targets
setup_linux_libpq_target() {
    local arch="$1" host_flag="$2" cc_bin="$3"
    local out_dir
    out_dir="$(pwd)/lib/${arch}"
    if [[ -f "${out_dir}/.pg17_static_ok" && -f "${out_dir}/libpq.a" ]]; then
        echo "[✓] Clean static PostgreSQL 17.4 libpq already built for ${arch}"
        return
    fi

    local tmp_dir
    tmp_dir="$(mktemp -d)"

    echo "  [+] Building static PostgreSQL 17.4 libpq (${arch})..."
    fetch_cached "https://ftp.postgresql.org/pub/source/v17.4/postgresql-17.4.tar.bz2" "postgresql-17.4.tar.bz2" "${tmp_dir}/pg.tar.bz2"
    tar -xjf "${tmp_dir}/pg.tar.bz2" -C "${tmp_dir}"

    mkdir -p "${tmp_dir}/build" "${out_dir}/include"
    local per_jobs=$(( JOBS / 3 > 1 ? JOBS / 3 : 1 ))
    (
        cd "${tmp_dir}/build"
        "${tmp_dir}/postgresql-17.4/configure" \
            ${host_flag} \
            --prefix="${out_dir}" \
            --libdir="${out_dir}" \
            --includedir="${out_dir}/include" \
            --without-icu --without-readline --without-gssapi --without-ldap \
            --with-zlib --with-ssl=openssl \
            CC="${cc_bin}" CFLAGS="-O3 -fPIC"
        make -C src/backend generated-headers -j"${per_jobs}"
        make -C src/include -j"${per_jobs}" install
        make -C src/common -j"${per_jobs}" install
        make -C src/port -j"${per_jobs}" install
        make -C src/interfaces/libpq -j"${per_jobs}" install
    ) > "${tmp_dir}/pg_${arch}.log" 2>&1 || { tail -n 40 "${tmp_dir}/pg_${arch}.log"; exit 1; }

    touch "${out_dir}/.pg17_static_ok"
    rm -rf "${tmp_dir}"
    echo "  [✓] Built clean ${out_dir}/libpq.a (+ libpgcommon_shlib.a, libpgport_shlib.a)"
}

setup_linux_libpq() {
    if [[ "${1:-}" == "--local-only" ]]; then
        case "$(uname -m)" in
            x86_64)        setup_linux_libpq_target "linux_x86_64" "" "gcc" ;;
            aarch64|arm64) setup_linux_libpq_target "linux_arm64"  "" "gcc" ;;
            i386|i686)     setup_linux_libpq_target "linux_x86"    "" "gcc" ;;
            *)             echo "[!] Unsupported Linux arch: $(uname -m)"; exit 1 ;;
        esac
        return
    fi

    echo ""
    echo "=== Building Clean Static PostgreSQL 17.4 libpq for Linux Targets (Parallel) ==="
    _pg_lin_x64()   { setup_linux_libpq_target "linux_x86_64" "" "gcc"; }
    _pg_lin_arm64() { setup_linux_libpq_target "linux_arm64"  "--host=aarch64-linux-gnu" "aarch64-linux-gnu-gcc"; }
    _pg_lin_x86()   { setup_linux_libpq_target "linux_x86"    "--host=i686-linux-gnu"    "i686-linux-gnu-gcc"; }
    run_parallel _pg_lin_x64 _pg_lin_arm64 _pg_lin_x86
}

if [[ "${1:-}" == "--linux-only" ]]; then
    install_linux_local_packages
    setup_linux_libpq --local-only
    exit 0
fi

ensure_linux_symlinks() {
    mkdir -p lib/linux_arm64 lib/linux_x86 lib/linux_x86_64
}

install_linux_packages() {
    local need_apt=false
    for cmd in gcc g++ i686-linux-gnu-gcc i686-linux-gnu-g++ aarch64-linux-gnu-gcc aarch64-linux-gnu-g++ x86_64-w64-mingw32-gcc i686-w64-mingw32-gcc cmake meson ninja pkg-config bison flex curl unzip xz zstd python3; do
        if ! command -v "${cmd}" &> /dev/null; then
            need_apt=true
            break
        fi
    done
    for f in \
        /usr/include/sqlite3.h \
        /usr/include/mariadb/mysql.h \
        /usr/include/openssl/ssl.h \
        /usr/lib/aarch64-linux-gnu/libzstd.a \
        /usr/lib/i386-linux-gnu/libzstd.a \
        lib/linux_arm64/libmariadbclient.a \
        lib/linux_x86/libmariadbclient.a; do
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
            build-essential cmake meson ninja-build pkg-config \
            bison flex curl unzip xz-utils zstd bzip2 tar python3 \
            gcc-i686-linux-gnu g++-i686-linux-gnu binutils-i686-linux-gnu \
            gcc-aarch64-linux-gnu g++-aarch64-linux-gnu binutils-aarch64-linux-gnu \
            mingw-w64 clang lld llvm \
            libsqlite3-dev libmariadb-dev libssl-dev zlib1g-dev libzstd-dev \
            libsqlite3-dev:arm64 libssl-dev:arm64 zlib1g-dev:arm64 libzstd-dev:arm64 \
            libsqlite3-dev:i386 libssl-dev:i386 zlib1g-dev:i386 libzstd-dev:i386

        ensure_linux_symlinks
        local tmp_mdb
        tmp_mdb="$(mktemp -d)"
        (
            cd "${tmp_mdb}"
            apt-get download libmariadb-dev:arm64 libmariadb-dev:i386
            dpkg-deb -x libmariadb-dev_*_arm64.deb arm64
            dpkg-deb -x libmariadb-dev_*_i386.deb i386
        )
        cp -a "${tmp_mdb}/arm64/usr/lib/aarch64-linux-gnu/"* lib/linux_arm64/
        cp -a "${tmp_mdb}/i386/usr/lib/i386-linux-gnu/"* lib/linux_x86/
        rm -rf "${tmp_mdb}"
    else
        echo "[!] Currently automated multiarch + Windows sysroot provisioning supports Debian/Ubuntu (apt-get)."
        exit 1
    fi
}

patch_vlib_windows_typedefs() {
    python3 -c '
import glob, os, re, subprocess

v_bin = subprocess.check_output(["which", "v"]).decode().strip()
v_root = os.path.dirname(os.path.realpath(v_bin))
pattern = re.compile(r"(^[ \t]*)((?:pub[ \t]+)?struct[ \t]+C\.FILETIME\b)")

patched = 0
for root in [os.path.join(v_root, "vlib"), os.getcwd()]:
    for path in glob.glob(os.path.join(root, "**", "*.v"), recursive=True):
        if "/thirdparty/cross/" in path:
            continue
        try:
            lines = open(path, "r", encoding="utf-8").readlines()
        except Exception:
            continue
        out = []
        changed = False
        for i, line in enumerate(lines):
            m = pattern.match(line)
            if m and (i == 0 or "@[typedef]" not in lines[i - 1]):
                out.append(f"{m.group(1)}@[typedef]\n")
                changed = True
            out.append(line)
        if changed:
            open(path, "w", encoding="utf-8").writelines(out)
            print(f"[✓] Patched @[typedef] on struct C.FILETIME in {path}")
            patched += 1

if patched == 0:
    print("[✓] struct C.FILETIME @[typedef] annotations already up to date")
'
}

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
    fetch_cached "https://github.com/mstorsjo/llvm-mingw/releases/download/${LLVM_MINGW_TAG}/${LLVM_MINGW_DIST}.tar.xz" "${LLVM_MINGW_DIST}.tar.xz" "${archive}"
    rm -rf "${dest}"
    tar -xJf "${archive}" -C "${CROSS_DIR}"
    mv "${CROSS_DIR}/${LLVM_MINGW_DIST}" "${dest}"
    rm -f "${archive}"
    echo "[✓] Installed llvm-mingw to ${dest}"
}

setup_windows_sqlite() {
    if [[ -s "lib/windows_x86_64/libsqlite3.a" && -s "lib/windows_x86/libsqlite3.a" && -s "lib/windows_arm64/libsqlite3.a" ]]; then
        echo "[✓] Windows static SQLite3 already built"
        return
    fi

    local sqlite_ver="3490100"
    local sqlite_year="2025"
    local tmp_dir
    tmp_dir="$(mktemp -d)"

    echo ""
    echo "=== Building Static SQLite3 for Windows Targets ==="
    fetch_cached "https://www.sqlite.org/${sqlite_year}/sqlite-amalgamation-${sqlite_ver}.zip" "sqlite-amalgamation-${sqlite_ver}.zip" "${tmp_dir}/sqlite.zip"
    unzip -q "${tmp_dir}/sqlite.zip" -d "${tmp_dir}"
    local src_dir="${tmp_dir}/sqlite-amalgamation-${sqlite_ver}"

    build_sqlite_arch() {
        local arch="$1" cc="$2" ar="$3" obj="$4"
        mkdir -p "lib/${arch}/include"
        cp -f "${src_dir}/sqlite3.h" "${src_dir}/sqlite3ext.h" "lib/${arch}/include/"
        "${cc}" -O3 -DSQLITE_THREADSAFE=1 -c "${src_dir}/sqlite3.c" -o "${tmp_dir}/${obj}"
        rm -f "lib/${arch}/libsqlite3.a"
        "${ar}" rcs "lib/${arch}/libsqlite3.a" "${tmp_dir}/${obj}"
        [[ -s "lib/${arch}/libsqlite3.a" ]]
        echo "  [✓] lib/${arch}/libsqlite3.a"
    }

    _sq_x64()   { build_sqlite_arch "windows_x86_64" "x86_64-w64-mingw32-gcc" "x86_64-w64-mingw32-ar" "sqlite3_win64.o"; }
    _sq_x86()   { build_sqlite_arch "windows_x86" "i686-w64-mingw32-gcc" "i686-w64-mingw32-ar" "sqlite3_win32.o"; }
    _sq_arm64() { build_sqlite_arch "windows_arm64" "${CROSS_DIR}/llvm-mingw/bin/aarch64-w64-mingw32-clang" "${CROSS_DIR}/llvm-mingw/bin/llvm-ar" "sqlite3_winarm64.o"; }
    run_parallel _sq_x64 _sq_x86 _sq_arm64

    rm -rf "${tmp_dir}"
}

normalize_win_layout() {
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

setup_windows_zlib_and_ssl() {
    local tmp_dir
    tmp_dir="$(mktemp -d)"
    local llvm_bin
    llvm_bin="$(pwd)/${CROSS_DIR}/llvm-mingw/bin"
    local per_jobs=$(( JOBS / 3 > 1 ? JOBS / 3 : 1 ))

    build_win_zlib() {
        local arch="$1" prefix="$2" cc_override="${3:-}" ar_override="${4:-}"
        local out_dir
        out_dir="$(pwd)/lib/${arch}"
        if [[ -s "${out_dir}/libz.a" && -f "${out_dir}/include/zlib.h" ]]; then
            echo "  [✓] Static zlib (${arch}) already present"
            return
        fi

        local zsrc="${tmp_dir}/zlib_${arch}"
        mkdir -p "${zsrc}" "${out_dir}/include"
        fetch_cached "https://github.com/madler/zlib/releases/download/v1.3.1/zlib-1.3.1.tar.gz" "zlib-1.3.1.tar.gz" "${zsrc}/zlib.tar.gz"
        tar -xzf "${zsrc}/zlib.tar.gz" -C "${zsrc}"

        echo "  [+] Building static zlib 1.3.1 (${arch})..."
        if [[ -n "${cc_override}" ]]; then
            make -C "${zsrc}/zlib-1.3.1" -f win32/Makefile.gcc \
                CC="${cc_override}" AR="${ar_override}" RC="${llvm_bin}/${prefix}windres" STRIP="${llvm_bin}/llvm-strip" \
                libz.a -j"${per_jobs}" > "${tmp_dir}/zlib_${arch}.log" 2>&1 || { tail -n 30 "${tmp_dir}/zlib_${arch}.log"; exit 1; }
            cp -f "${zsrc}/zlib-1.3.1/libz.a" "${out_dir}/libz.a"
            cp -f "${zsrc}/zlib-1.3.1/zlib.h" "${zsrc}/zlib-1.3.1/zconf.h" "${out_dir}/include/"
        else
            make -C "${zsrc}/zlib-1.3.1" -f win32/Makefile.gcc \
                PREFIX="${prefix}" \
                DESTDIR="${out_dir}/" INCLUDE_PATH=include LIBRARY_PATH=. BINARY_PATH=bin \
                install -j"${per_jobs}" > "${tmp_dir}/zlib_${arch}.log" 2>&1 || { tail -n 30 "${tmp_dir}/zlib_${arch}.log"; exit 1; }
        fi
        rm -rf "${out_dir}/bin"
        echo "  [✓] Built lib/${arch}/libz.a"
    }

    build_win_openssl() {
        local arch="$1" target="$2" cross_prefix="$3" extra_env="${4:-}" extra_cfg="${5:-}"
        local out_dir
        out_dir="$(pwd)/lib/${arch}"
        if [[ -s "${out_dir}/libssl.a" && -s "${out_dir}/libcrypto.a" && -f "${out_dir}/include/openssl/ssl.h" ]]; then
            echo "  [✓] Static OpenSSL (${arch}) already present"
            return
        fi

        local ssrc="${tmp_dir}/ssl_src_${arch}"
        local sbld="${tmp_dir}/ssl_bld_${arch}"
        mkdir -p "${ssrc}" "${sbld}"
        fetch_cached "https://github.com/openssl/openssl/releases/download/openssl-3.4.1/openssl-3.4.1.tar.gz" "openssl-3.4.1.tar.gz" "${ssrc}/openssl.tar.gz"
        tar -xzf "${ssrc}/openssl.tar.gz" -C "${ssrc}"

        echo "  [+] Building OpenSSL 3.4.1 (${arch})..."
        (
            cd "${sbld}"
            env ${extra_env} "${ssrc}/openssl-3.4.1/Configure" "${target}" \
                --cross-compile-prefix="${cross_prefix}" \
                --prefix="${out_dir}" --libdir=. --openssldir="${out_dir}/ssl" \
                no-shared no-tests no-apps no-docs ${extra_cfg}
            env ${extra_env} make -j"${per_jobs}" build_libs
            env ${extra_env} make install_dev
        ) > "${tmp_dir}/openssl_${arch}.log" 2>&1 || { tail -n 40 "${tmp_dir}/openssl_${arch}.log"; exit 1; }
        rm -rf "${out_dir}/ssl"
        echo "  [✓] Built lib/${arch}/libssl.a & libcrypto.a"
    }

    echo ""
    echo "=== Building Static zlib 1.3.1 & OpenSSL 3.4.1 for Windows Targets (Parallel) ==="
    _z_x64()   { build_win_zlib "windows_x86_64" "x86_64-w64-mingw32-"; }
    _z_x86()   { build_win_zlib "windows_x86"    "i686-w64-mingw32-"; }
    _z_arm64() { build_win_zlib "windows_arm64"  "aarch64-w64-mingw32-" "${llvm_bin}/aarch64-w64-mingw32-clang" "${llvm_bin}/llvm-ar"; }
    run_parallel _z_x64 _z_x86 _z_arm64

    _ssl_x64()   { build_win_openssl "windows_x86_64" "mingw64" "x86_64-w64-mingw32-"; }
    _ssl_x86()   { build_win_openssl "windows_x86"    "mingw"   "i686-w64-mingw32-"; }
    _ssl_arm64() { build_win_openssl "windows_arm64"  "mingw64" "aarch64-w64-mingw32-" "PATH=${llvm_bin}:${PATH} CC=clang" "no-asm"; }
    run_parallel _ssl_x64 _ssl_x86 _ssl_arm64

    rm -rf "${tmp_dir}"
}

setup_windows_libpq_all() {
    local need_pg=false
    for arch in windows_x86_64 windows_x86 windows_arm64; do
        if [[ ! -f "lib/${arch}/.pg17_static_ok" || ! -s "lib/${arch}/libpq.a" ]]; then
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
    local per_jobs=$(( JOBS / 3 > 1 ? JOBS / 3 : 1 ))

    echo ""
    echo "=== Building Clean Static PostgreSQL 17.4 libpq for Windows Targets (Parallel) ==="
    fetch_cached "https://ftp.postgresql.org/pub/source/v17.4/postgresql-17.4.tar.bz2" "postgresql-17.4.tar.bz2" "${tmp_dir}/pg.tar.bz2"
    tar -xjf "${tmp_dir}/pg.tar.bz2" -C "${tmp_dir}"

    sed -i 's/#define sigsetjmp(x,y) __builtin_setjmp(x)/#define sigsetjmp(x,y) setjmp(x)/g; s/#define siglongjmp __builtin_longjmp/#define siglongjmp longjmp/g' \
        "${tmp_dir}/postgresql-17.4/src/include/c.h"

    build_pg_target() {
        local arch="$1" host="$2" cc="$3" ar="$4" ranlib="$5" windres="$6"
        local out_dir
        out_dir="$(pwd)/lib/${arch}"
        if [[ -f "${out_dir}/.pg17_static_ok" && -s "${out_dir}/libpq.a" ]]; then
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
                CFLAGS="-O2 -Wno-incompatible-pointer-types" \
                CPPFLAGS="-I${out_dir}/include" \
                LDFLAGS="-L${out_dir}" \
                LIBS="-lcrypt32 -lws2_32 -lgdi32"
            make -C src/backend generated-headers -j"${per_jobs}"
            make -C src/include -j"${per_jobs}" install
            make -C src/common -j"${per_jobs}" install
            make -C src/port -j"${per_jobs}" install
            make -C src/interfaces/libpq -j"${per_jobs}" install
            rm -f "${out_dir}/libpq.a" "${out_dir}/libpq.dll" "${out_dir}/bin/libpq.dll"
            "${ar}" rcs "${out_dir}/libpq.a" src/interfaces/libpq/*.o
        ) > "${tmp_dir}/pg_${arch}.log" 2>&1 || { tail -n 40 "${tmp_dir}/pg_${arch}.log"; exit 1; }

        touch "${out_dir}/.pg17_static_ok"
        echo "  [✓] Built lib/${arch}/libpq.a (+ libpgcommon.a, libpgport.a)"
    }

    local llvm_bin
    llvm_bin="$(pwd)/${CROSS_DIR}/llvm-mingw/bin"

    _pg_win_x64()   { build_pg_target "windows_x86_64" "x86_64-w64-mingw32" "x86_64-w64-mingw32-gcc" "x86_64-w64-mingw32-ar" "x86_64-w64-mingw32-ranlib" "x86_64-w64-mingw32-windres"; }
    _pg_win_x86()   { build_pg_target "windows_x86" "i686-w64-mingw32" "i686-w64-mingw32-gcc" "i686-w64-mingw32-ar" "i686-w64-mingw32-ranlib" "i686-w64-mingw32-windres"; }
    _pg_win_arm64() { build_pg_target "windows_arm64" "aarch64-w64-mingw32" "${llvm_bin}/aarch64-w64-mingw32-clang" "${llvm_bin}/llvm-ar" "${llvm_bin}/llvm-ranlib" "${llvm_bin}/aarch64-w64-mingw32-windres"; }
    run_parallel _pg_win_x64 _pg_win_x86 _pg_win_arm64

    rm -rf "${tmp_dir}"
}

setup_windows_mariadb_all() {
    local need_mdb=false
    for arch in windows_x86_64 windows_x86 windows_arm64; do
        if [[ ! -f "lib/${arch}/.mariadb34_static_ok" || ! -s "lib/${arch}/libmariadb.a" ]]; then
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
    local per_jobs=$(( JOBS / 3 > 1 ? JOBS / 3 : 1 ))

    echo ""
    echo "=== Building Clean Static MariaDB Connector/C 3.4.4 for Windows Targets (Parallel) ==="
    fetch_cached "https://github.com/mariadb-corporation/mariadb-connector-c/archive/refs/tags/v3.4.4.tar.gz" "mariadb-connector-c-3.4.4.tar.gz" "${tmp_dir}/mariadb.tar.gz"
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
        if [[ -f "${out_dir}/.mariadb34_static_ok" && -s "${out_dir}/libmariadb.a" ]]; then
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
            cmake --build "${bdir}" --target mariadbclient -j"${per_jobs}" &&
            cp -f "${bdir}/libmariadb/libmariadbclient.a" "${out_dir}/libmariadbclient.a" &&
            cp -f "${bdir}/libmariadb/libmariadbclient.a" "${out_dir}/libmariadb.a" &&
            cp -f "${bdir}/libmariadb/libmariadbclient.a" "${out_dir}/libmysqlclient.a" &&
            cp -rf "${tmp_dir}/mariadb-connector-c-3.4.4/include/"* "${out_dir}/include/" &&
            cp -rf "${bdir}/include/"* "${out_dir}/include/"
        ) > "${tmp_dir}/mariadb_${arch}.log" 2>&1 || { grep -n -A 6 "error:" "${tmp_dir}/mariadb_${arch}.log" | head -n 40; exit 1; }

        normalize_win_layout "${out_dir}"
        touch "${out_dir}/.mariadb34_static_ok"
        echo "  [✓] Built lib/${arch}/libmariadb.a"
    }

    local llvm_bin
    llvm_bin="$(pwd)/${CROSS_DIR}/llvm-mingw/bin"

    _mdb_x64()   { build_mariadb_target "windows_x86_64" "x86_64" "x86_64-w64-mingw32-gcc" "x86_64-w64-mingw32-windres"; }
    _mdb_x86()   { build_mariadb_target "windows_x86"    "i686"   "i686-w64-mingw32-gcc"   "i686-w64-mingw32-windres"; }
    _mdb_arm64() { build_mariadb_target "windows_arm64"  "ARM64"  "${llvm_bin}/aarch64-w64-mingw32-clang" "${llvm_bin}/aarch64-w64-mingw32-windres"; }
    run_parallel _mdb_x64 _mdb_x86 _mdb_arm64

    rm -rf "${tmp_dir}"
}

setup_windows_arm64_gc() {
    local v_exe v_root gc_dir out_lib
    v_exe="$(command -v v)"
    v_root="$(dirname "$(readlink -f "${v_exe}")")"
    gc_dir="${v_root}/thirdparty/libgc"
    out_lib="lib/windows_arm64/libgc.a"

    if [[ -s "${out_lib}" ]]; then
        echo "[✓] ${out_lib} already built"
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

    if [[ ! -s "lib/windows_arm64/libwinpthread.a" ]]; then
        "${CROSS_DIR}/llvm-mingw/bin/aarch64-w64-mingw32-clang" -O3 -c "${tmp_dir}/winpthread_shim.c" -o "${tmp_dir}/shim_arm64.o"
        "${CROSS_DIR}/llvm-mingw/bin/llvm-ar" rcs "lib/windows_arm64/libwinpthread.a" "${tmp_dir}/shim_arm64.o"
        echo "[✓] Built lib/windows_arm64/libwinpthread.a"
    fi

    if [[ ! -s "lib/windows_x86_64/libwinpthread.a" ]]; then
        x86_64-w64-mingw32-gcc -O3 -c "${tmp_dir}/winpthread_shim.c" -o "${tmp_dir}/shim_x64.o"
        x86_64-w64-mingw32-ar rcs "lib/windows_x86_64/libwinpthread.a" "${tmp_dir}/shim_x64.o"
        echo "[✓] Built lib/windows_x86_64/libwinpthread.a"
    fi

    if [[ ! -s "lib/windows_x86/libwinpthread.a" ]]; then
        i686-w64-mingw32-gcc -O3 -c "${tmp_dir}/winpthread_shim.c" -o "${tmp_dir}/shim_x86.o"
        i686-w64-mingw32-ar rcs "lib/windows_x86/libwinpthread.a" "${tmp_dir}/shim_x86.o"
        echo "[✓] Built lib/windows_x86/libwinpthread.a"
    fi

    rm -rf "${tmp_dir}"
}

verify_all() {
    echo ""
    echo "=== Verifying Toolchains & Target Libraries ==="
    local ALL_OK=true

    check_cmd() {
        if command -v "$1" &> /dev/null || [[ -x "$1" ]]; then
            echo "  [✓] $1 ($2)"
        else
            echo "  [✗] MISSING: $1 ($2)"
            ALL_OK=false
        fi
    }

    check_file() {
        if [[ -s "$1" ]]; then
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

    for arch in linux_x86_64 linux_arm64 linux_x86; do
        check_file "lib/${arch}/include/libpq-fe.h" "${arch} libpq-fe.h"
        check_file "lib/${arch}/libpq.a" "${arch} libpq.a"
    done

    for arch in windows_x86_64 windows_x86 windows_arm64; do
        check_file "lib/${arch}/include/sqlite3.h" "${arch} sqlite3.h"
        check_file "lib/${arch}/include/libpq-fe.h" "${arch} libpq-fe.h"
        check_file "lib/${arch}/include/mysql.h" "${arch} mysql.h"
        check_file "lib/${arch}/libsqlite3.a" "${arch} libsqlite3.a"
        check_file "lib/${arch}/libz.a" "${arch} libz.a"
        check_file "lib/${arch}/libpq.a" "${arch} libpq.a"
        check_file "lib/${arch}/libmariadb.a" "${arch} libmariadb.a"
        check_file "lib/${arch}/libssl.a" "${arch} libssl.a"
        check_file "lib/${arch}/libcrypto.a" "${arch} libcrypto.a"
        check_file "lib/${arch}/libwinpthread.a" "${arch} libwinpthread.a"
    done

    check_file "lib/windows_arm64/libgc.a" "windows_arm64 libgc.a"

    if [[ "${ALL_OK}" != true ]]; then
        exit 1
    fi
}

case "${1:-}" in
    --step-toolchain-ssl)
        install_linux_packages
        setup_llvm_mingw
        setup_windows_sqlite
        setup_windows_zlib_and_ssl
        ;;
    --step-db-and-gc)
        setup_linux_libpq
        setup_windows_libpq_all
        setup_windows_mariadb_all
        setup_windows_arm64_gc
        setup_windows_winpthread_shim
        patch_vlib_windows_typedefs
        verify_all
        ;;
    *)
        install_linux_packages
        setup_llvm_mingw
        setup_windows_sqlite
        setup_windows_zlib_and_ssl
        setup_linux_libpq
        setup_windows_libpq_all
        setup_windows_mariadb_all
        setup_windows_arm64_gc
        setup_windows_winpthread_shim
        patch_vlib_windows_typedefs
        verify_all
        ;;
esac
