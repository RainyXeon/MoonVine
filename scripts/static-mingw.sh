#!/usr/bin/env bash
set -euo pipefail

CC_BIN="${REAL_CC:-x86_64-w64-mingw32-gcc}"

args=()
for arg in "$@"; do
    case "${arg}" in
        -lpq)                    args+=("-Wl,-l:libpq.a") ;;
        -lsqlite3)               args+=("-Wl,-l:libsqlite3.a") ;;
        -lmariadb|-lmysqlclient) args+=("-Wl,-l:libmariadb.a") ;;
        -lssl)                   args+=("-Wl,-l:libssl.a") ;;
        -lcrypto)                args+=("-Wl,-l:libcrypto.a") ;;
        -lz)                     args+=("-Wl,-l:libz.a") ;;
        *)                       args+=("${arg}") ;;
    esac
done

exec "${CC_BIN}" "${args[@]}"
