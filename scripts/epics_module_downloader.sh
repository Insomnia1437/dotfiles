#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=epics_versions.sh
source "${SCRIPT_DIR}/epics_versions.sh"

usage() {
    cat <<EOF
Usage: $0 [options]

Interactive mode (default when no options are given):
  $0

Non-interactive options:
  --list                     List supported modules and versions
  --module <name>            Module name to download
  --version <tag>            Version tag to download
  -h, --help                 Show this help message
EOF
}

list_modules() {
    local mod
    for mod in "${EPICS_DOWNLOAD_MODULES[@]}"; do
        printf '%-12s %s\n' "$mod" "$(epics_module_versions "$mod")"
    done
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

SELECTED_MODULE=""
SELECTED_VER=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --list)
            list_modules
            exit 0
            ;;
        --module)
            if [[ $# -lt 2 ]]; then
                echo "ERROR: --module requires a value." >&2
                exit 2
            fi
            SELECTED_MODULE="$2"
            shift 2
            ;;
        --version)
            if [[ $# -lt 2 ]]; then
                echo "ERROR: --version requires a value." >&2
                exit 2
            fi
            SELECTED_VER="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "ERROR: Unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

if [[ -n "$SELECTED_MODULE" ]]; then
    if ! epics_module_repo "$SELECTED_MODULE" >/dev/null 2>&1; then
        echo "ERROR: Unknown module '$SELECTED_MODULE'." >&2
        echo "Run '$0 --list' to see available modules." >&2
        exit 2
    fi
    if [[ -z "$SELECTED_VER" ]]; then
        echo "ERROR: --version is required when --module is specified." >&2
        exit 2
    fi
else
    echo "========================================"
    echo "      EPICS Module Downloader"
    echo "========================================"
    echo ""

    ############################################
    # Step 1: Select Module
    ############################################
    PS3="Select a module (or 'Quit'): "
    COLUMNS=1
    select mod in "${EPICS_DOWNLOAD_MODULES[@]}" "Quit"; do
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
    read -r -a versions <<< "$(epics_module_versions "$SELECTED_MODULE")"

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
fi

############################################
# Step 3: Check and Download
############################################
REPO_URL="$(epics_module_repo "$SELECTED_MODULE")"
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
