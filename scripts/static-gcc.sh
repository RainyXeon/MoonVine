#!/usr/bin/env bash
set -euo pipefail

CC_BIN="${REAL_CC:-gcc}"

if [[ -n "${MV_ARCH:-}" ]]; then
    TARGET_ARCH="${MV_ARCH}"
else
    case "${CC_BIN}" in
        *aarch64*)     TARGET_ARCH="linux_arm64" ;;
        *i686*|*i386*) TARGET_ARCH="linux_x86" ;;
        *)
            case "$(uname -m)" in
                x86_64)        TARGET_ARCH="linux_x86_64" ;;
                aarch64|arm64) TARGET_ARCH="linux_arm64" ;;
                i386|i686)     TARGET_ARCH="linux_x86" ;;
                *)             TARGET_ARCH="linux_x86_64" ;;
            esac
            ;;
    esac
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
CLEAN_PG_DIR="${REPO_ROOT}/lib/${TARGET_ARCH}"

args=()
has_pq=false

for arg in "$@"; do
    case "${arg}" in
        -lpq)
            args+=("-Wl,-l:libpq.a")
            has_pq=true
            ;;
        -lsqlite3)
            args+=("-Wl,-l:libsqlite3.a")
            ;;
        -lmariadb|-lmysqlclient)
            args+=("-Wl,-l:libmariadbclient.a")
            ;;
        -lz)
            args+=("-Wl,-l:libz.a")
            ;;
        -lzstd)
            args+=("-Wl,-l:libzstd.a")
            ;;
        -lssl)
            args+=("-Wl,-l:libssl.a")
            ;;
        -lcrypto)
            args+=("-Wl,-l:libcrypto.a")
            ;;
        *)
            args+=("${arg}")
            ;;
    esac
done

if [[ "${has_pq}" == true ]]; then
    if [[ -f "${CLEAN_PG_DIR}/libpq.a" ]]; then
        args=("-L${CLEAN_PG_DIR}" "${args[@]}")
        args+=("-Wl,--start-group,-l:libpq.a,-l:libpgcommon_shlib.a,-l:libpgport_shlib.a,-l:libssl.a,-l:libcrypto.a,-l:libz.a,-l:libzstd.a,--end-group")
    else
        echo "[!] Missing ${CLEAN_PG_DIR}/libpq.a — run setup_env.sh first." >&2
        exit 1
    fi
fi

exec "${CC_BIN}" "${args[@]}"
