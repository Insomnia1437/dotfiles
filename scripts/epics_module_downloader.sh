#!/usr/bin/env bash

set -euo pipefail

MODULES=(
    MCoreUtils
    asyn
    autosave
    base
    busy
    caPutLog
    calc
    devlib2
    iocStats
    motor
    mrfioc2
    procServ
    sequencer
    stream
)

get_module_repo() {
    case "$1" in
        asyn)       echo "https://github.com/epics-modules/asyn" ;;
        stream)     echo "https://github.com/paulscherrerinstitute/StreamDevice" ;;
        calc)       echo "https://github.com/epics-modules/calc" ;;
        sequencer)  echo "https://github.com/epics-modules/sequencer" ;;
        iocStats)   echo "https://github.com/epics-modules/iocStats" ;;
        procServ)   echo "https://github.com/ralphlange/procServ" ;;
        base)       echo "https://github.com/epics-base/epics-base" ;;
        motor)      echo "https://github.com/epics-modules/motor" ;;
        busy)       echo "https://github.com/epics-modules/busy" ;;
        caPutLog)   echo "https://github.com/epics-modules/caPutLog" ;;
        autosave)   echo "https://github.com/epics-modules/autosave" ;;
        devlib2)    echo "https://github.com/epics-modules/devlib2" ;;
        mrfioc2)    echo "https://github.com/epics-modules/mrfioc2" ;;
        MCoreUtils) echo "https://github.com/epics-modules/MCoreUtils" ;;
        *) return 1 ;;
    esac
}

get_module_versions() {
    case "$1" in
        asyn)       echo "R4-38 R4-44 R4-45 R4-46" ;;
        stream)     echo "2.8.22 2.8.24 2.8.26" ;;
        calc)       echo "R3-6-1 R3-7-4 R3-7-5 R3-8" ;;
        sequencer)  echo "R2-2-2 R2-2-8 R2-2-9" ;;
        iocStats)   echo "3.1.16 3.2.0 4.0.0 4.0.1" ;;
        procServ)   echo "v2.6.0 v2.7.0 v2.8.0" ;;
        base)       echo "R3.15.9 R7.0.7 R7.0.8 R7.0.9 R7.0.10 R7.0.11" ;;
        motor)      echo "R7-0 R7-3-1 R7-4" ;;
        busy)       echo "R1-7 R1-7-3 R1-7-4" ;;
        caPutLog)   echo "R3.5 R3.7 R4.0 R4.2" ;;
        autosave)   echo "R5-7-1 R5-8 R5-10 R5-11 R6-0" ;;
        devlib2)    echo "2.5 2.9 2.11 2.12 2.13 2.14" ;;
        mrfioc2)    echo "2.0.2 2.1.0 2.2.0 2.6.0 2.7.2" ;;
        MCoreUtils) echo "1.2 1.2.2 1.2.3" ;;
        *) return 1 ;;
    esac
}

check_url() {
    local url="$1"
    if command -v wget >/dev/null 2>&1; then
        wget --spider -q "$url"
    elif command -v curl >/dev/null 2>&1; then
        curl -fsSLI "$url" >/dev/null
    else
        echo "ERROR: Neither wget nor curl is installed." >&2
        exit 1
    fi
}

download_url() {
    local url="$1"
    local output="$2"
    local part="${output}.part"
    if command -v wget >/dev/null 2>&1; then
        wget -O "$part" "$url"
    elif command -v curl >/dev/null 2>&1; then
        curl -fL -o "$part" "$url"
    else
        echo "ERROR: Neither wget nor curl is installed." >&2
        exit 1
    fi
    mv -f "$part" "$output"
}

echo "========================================"
echo "      EPICS Module Downloader"
echo "========================================"
echo ""

############################################
# Step 1: Select Module
############################################
SELECTED_MODULE=""
PS3="Select a module (or 'Quit'): "
COLUMNS=1
select mod in "${MODULES[@]}" "Quit"; do
    if [[ "$mod" == "Quit" ]]; then
        exit 0
    elif [[ -n "$mod" ]]; then
        SELECTED_MODULE="$mod"
        break
    else
        echo "Invalid selection."
    fi
done

if [[ -z "$SELECTED_MODULE" ]]; then
    exit 0
fi

############################################
# Step 2: Select Version
############################################
printf '\nModule: %s\n' "$SELECTED_MODULE"
read -r -a versions <<< "$(get_module_versions "$SELECTED_MODULE")"

SELECTED_VER=""
PS3="Select a version for $SELECTED_MODULE: "
select ver in "${versions[@]}" "Manual Input" "Back"; do
    case "$ver" in
        "Back")
            exec "$0"
            ;;
        "Manual Input")
            if ! read -r -p "Enter custom version (e.g., R4-38): " SELECTED_VER; then
                exit 0
            fi
            if [[ -n "$SELECTED_VER" ]]; then
                break
            fi
            echo "Version cannot be empty."
            ;;
        "")
            echo "Invalid selection."
            ;;
        *)
            SELECTED_VER="$ver"
            break
            ;;
    esac
done

if [[ -z "$SELECTED_VER" ]]; then
    exit 0
fi

############################################
# Step 3: Check and Download
############################################
REPO_URL="$(get_module_repo "$SELECTED_MODULE")"
if [[ "$SELECTED_MODULE" == "procServ" ]]; then
    # procServ tag tarballs lack a pre-generated configure script; use release assets.
    procserv_tag="v${SELECTED_VER#v}"
    procserv_ver="${SELECTED_VER#v}"
    DOWNLOAD_URL="${REPO_URL}/releases/download/${procserv_tag}/procServ-${procserv_ver}.tar.gz"
    OUTPUT_FILE="procServ-${procserv_ver}.tar.gz"
else
    DOWNLOAD_URL="${REPO_URL}/archive/refs/tags/${SELECTED_VER}.tar.gz"
    OUTPUT_FILE="${SELECTED_MODULE}-${SELECTED_VER}.tar.gz"
fi

printf '\nTarget: %s\nURL:    %s\nChecking availability...\n\n' "$OUTPUT_FILE" "$DOWNLOAD_URL"

if check_url "$DOWNLOAD_URL"; then
    echo "URL verified. Starting download..."
    download_url "$DOWNLOAD_URL" "$OUTPUT_FILE"
    printf '\nSuccess: %s saved.\n' "$OUTPUT_FILE"
else
    echo "ERROR: The version '$SELECTED_VER' was not found on the server." >&2
    echo "Please check if the tag/release exists at: ${REPO_URL}/tags" >&2
    exit 1
fi
