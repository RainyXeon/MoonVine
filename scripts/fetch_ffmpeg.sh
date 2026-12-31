#!/usr/bin/env bash
set -euo pipefail

REPO="DeepLunaria/FFmpeg-Builds"
TAG="latest"
FFMPEG_DIR="libs/ffmpeg"
CURL_OPTS=(-fsSL --retry 3 --retry-delay 2 -A "Mozilla/5.0 (X11; Linux x86_64)")

# Map BtbN / DeepLunaria archive target token -> libs/ffmpeg/c/lib/<target>
declare -A ARCH_MAP=(
    ["linux64"]="linux_x86_64"
    ["linux32"]="linux_x86"
    ["linuxarm64"]="linux_arm64"
    ["win64"]="windows_x86_64"
    ["win32"]="windows_x86"
    ["winarm64"]="windows_arm64"
)

if [[ ! -d "${FFMPEG_DIR}/c" ]]; then
    echo "[!] Expected ${FFMPEG_DIR}/c to exist. Run this script from the MoonVine repository root."
    exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

echo "=== Fetching Release Metadata (${REPO} @ ${TAG}) ==="
RELEASE_JSON="${TMP_DIR}/release.json"
curl "${CURL_OPTS[@]}" \
    -H "Accept: application/vnd.github+json" \
    "https://api.github.com/repos/${REPO}/releases/tags/${TAG}" \
    -o "${RELEASE_JSON}"

# Parse browser_download_url entries for *-lgpl.* archives (excluding shared builds)
mapfile -t ASSET_URLS < <(python3 -c '
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
for asset in data.get("assets", []):
    name = asset.get("name", "")
    url = asset.get("browser_download_url", "")
    if "-lgpl" in name and "-shared" not in name and (name.endswith(".tar.xz") or name.endswith(".zip")):
        print(f"{name}|{url}")
' "${RELEASE_JSON}")

if [[ ${#ASSET_URLS[@]} -eq 0 ]]; then
    echo "[!] No matching *-lgpl static archives found in ${REPO} release '${TAG}'."
    exit 1
fi

echo "=== Downloading & Extracting Archives ==="
mkdir -p "${TMP_DIR}/archives" "${TMP_DIR}/extracted"

HEADERS_UPDATED=false
UPDATED_COUNT=0

for entry in "${ASSET_URLS[@]}"; do
    name="${entry%%|*}"
    url="${entry##*|}"

    target_dir=""
    for key in "${!ARCH_MAP[@]}"; do
        if [[ "${name}" == *"-${key}-"* ]]; then
            target_dir="${ARCH_MAP[${key}]}"
            break
        fi
    done

    if [[ -z "${target_dir}" ]]; then
        echo "  [~] Skipping unrecognized target archive: ${name}"
        continue
    fi

    echo "  [+] Downloading ${name} -> ${FFMPEG_DIR}/c/lib/${target_dir}/"
    archive_path="${TMP_DIR}/archives/${name}"
    extract_dir="${TMP_DIR}/extracted/${target_dir}"
    mkdir -p "${extract_dir}"

    curl "${CURL_OPTS[@]}" "${url}" -o "${archive_path}"

    if [[ "${name}" == *.tar.xz ]]; then
        tar -xJf "${archive_path}" -C "${extract_dir}"
    elif [[ "${name}" == *.zip ]]; then
        unzip -q "${archive_path}" -d "${extract_dir}"
    fi

    # Locate the top-level extracted directory (e.g., ffmpeg-master-latest-linux32-lgpl)
    root_folder="$(find "${extract_dir}" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
    if [[ -z "${root_folder}" || ! -d "${root_folder}/lib" ]]; then
        echo "  [!] Invalid archive structure in ${name} (missing lib/)"
        exit 1
    fi

    # Sync C headers once (preserving c/include/vhelpers)
    if [[ "${HEADERS_UPDATED}" == false && -d "${root_folder}/include" ]]; then
        echo "  [*] Updating C headers in ${FFMPEG_DIR}/c/include/ (preserving vhelpers/)..."
        for subdir in libavcodec libavfilter libavformat libavutil libswresample; do
            if [[ -d "${root_folder}/include/${subdir}" ]]; then
                rm -rf "${FFMPEG_DIR}/c/include/${subdir}"
                cp -r "${root_folder}/include/${subdir}" "${FFMPEG_DIR}/c/include/"
            fi
        done
        HEADERS_UPDATED=true
    fi

    # Replace static .a archives in libs/ffmpeg/c/lib/<target_dir>
    dest_lib="${FFMPEG_DIR}/c/lib/${target_dir}"
    mkdir -p "${dest_lib}"
    rm -f "${dest_lib}"/*.a
    cp -f "${root_folder}/lib/"*.a "${dest_lib}/"

    echo "  [✓] Updated ${target_dir}: $(ls -1 "${dest_lib}"/*.a | xargs -n1 basename | tr '\n' ' ')"
    UPDATED_COUNT=$((UPDATED_COUNT + 1))
done

echo ""
echo "=== Summary ==="
if [[ ${UPDATED_COUNT} -eq 6 ]]; then
    echo "[✓] Successfully updated all 6 targets in ${FFMPEG_DIR}/c/lib/!"
else
    echo "[!] Updated ${UPDATED_COUNT}/6 targets. Check release assets if any target was missing."
    exit 1
fi
