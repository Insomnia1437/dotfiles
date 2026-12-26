#!/bin/bash
# set -e # Keep commented out to attempt all selected installations
set -o pipefail
#### Colorized output ##############
red='\033[31m'
yellow='\033[33m'
green='\033[92m'
blue='\033[94m'
magenta='\033[95m'
cyan='\033[96m'
none='\033[0m'

red_bg='\033[41m'
green_bg='\033[42m'
reset_bgcolor='\033[49m'

_red() { printf '%b%s%b\n' "${red}" "$*" "${none}"; }
_blue() { printf '%b%s%b\n' "${blue}" "$*" "${none}"; }
_cyan() { printf '%b%s%b\n' "${cyan}" "$*" "${none}"; }
_green() { printf '%b%s%b\n' "${green}" "$*" "${none}"; }
_yellow() { printf '%b%s%b\n' "${yellow}" "$*" "${none}"; }
_magenta() { printf '%b%s%b\n' "${magenta}" "$*" "${none}"; }

_green_bg() { printf '%b%s%b\n' "${green_bg}" "$*" "${reset_bgcolor}"; }
_red_bg() { printf '%b%s%b\n' "${red_bg}" "$*" "${reset_bgcolor}"; }
#### Colorize output ##############



#### Global Variables ##############
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=epics_versions.sh
source "${SCRIPT_DIR}/epics_versions.sh"

EPICS_ROOT_DIR=""
EPICS_ROOT_DIR_DEFAULT="${HOME}" # Default installation path (user's home)

# procServ related variables
PROCSERV_NAME="procServ"
PROCSERV_ARCHIVE_NAME="${PROCSERV_NAME}-${PROCSERV_VERSION}.tar.gz"
PROCSERV_FOLDER_NAME="${PROCSERV_NAME}-${PROCSERV_VERSION}"
# tar file from procServ's tag page needs autoconf to generate configure script
# so we use release page to download
PROCSERV_DOWNLOAD_URL="https://github.com/ralphlange/${PROCSERV_NAME}/releases/download/v${PROCSERV_VERSION}/${PROCSERV_NAME}-${PROCSERV_VERSION}.tar.gz"

EXTENSIONS_TOP_ARCHIVE_NAME="extensionsTop_20120904.tar.gz"
EXTENSIONS_TOP_DOWNLOAD_URL="https://epics.anl.gov/download/extensions/${EXTENSIONS_TOP_ARCHIVE_NAME}"

# devlib2 related variables
DEVLIB2_NAME="devlib2"
DEVLIB2_ARCHIVE_NAME="${DEVLIB2_NAME}-${DEVLIB2_VERSION}.tar.gz"
DEVLIB2_FOLDER_NAME="${DEVLIB2_NAME}-${DEVLIB2_VERSION}"
DEVLIB2_DOWNLOAD_URL="https://github.com/epics-modules/${DEVLIB2_NAME}/archive/refs/tags/${DEVLIB2_VERSION}.tar.gz"

# mrfioc2 related variables
MRFIOC2_NAME="mrfioc2"
MRFIOC2_ARCHIVE_NAME="${MRFIOC2_NAME}-${MRFIOC2_VERSION}.tar.gz"
MRFIOC2_FOLDER_NAME="${MRFIOC2_NAME}-${MRFIOC2_VERSION}"
MRFIOC2_DOWNLOAD_URL="https://github.com/epics-modules/${MRFIOC2_NAME}/archive/refs/tags/${MRFIOC2_VERSION}.tar.gz"

# iocStats related variables
IOCSTATS_NAME="iocStats"
IOCSTATS_ARCHIVE_NAME="${IOCSTATS_NAME}-${IOCSTATS_VERSION}.tar.gz"
IOCSTATS_FOLDER_NAME="${IOCSTATS_NAME}-${IOCSTATS_VERSION}"
IOCSTATS_DOWNLOAD_URL="https://github.com/epics-modules/${IOCSTATS_NAME}/archive/refs/tags/${IOCSTATS_VERSION}.tar.gz"

# asyn related variables
ASYN_NAME="asyn"
ASYN_ARCHIVE_NAME="${ASYN_NAME}-R${ASYN_VERSION}.tar.gz"
ASYN_FOLDER_NAME="${ASYN_NAME}-R${ASYN_VERSION}"
ASYN_DOWNLOAD_URL="https://github.com/epics-modules/${ASYN_NAME}/archive/refs/tags/R${ASYN_VERSION}.tar.gz"

# sequencer related variables
SEQUENCER_NAME="sequencer"
SEQUENCER_ARCHIVE_NAME="${SEQUENCER_NAME}-R${SEQUENCER_VERSION}.tar.gz"
SEQUENCER_FOLDER_NAME="${SEQUENCER_NAME}-R${SEQUENCER_VERSION}"
SEQUENCER_DOWNLOAD_URL="https://github.com/epics-modules/${SEQUENCER_NAME}/archive/refs/tags/R${SEQUENCER_VERSION}.tar.gz"


# for module selection
MODULE_KEYS=("${DEVLIB2_NAME}" "${MRFIOC2_NAME}" "${SEQUENCER_NAME}" "${IOCSTATS_NAME}" "${ASYN_NAME}")
MODULE_DESC=(
    "devlib2 ${DEVLIB2_VERSION} (EPICS Device/Driver Library)"
    "mrfioc2 ${MRFIOC2_VERSION} (MRF Timing System Support)"
    "sequencer ${SEQUENCER_VERSION} (State Notation Language Sequencer)"
    "iocstats ${IOCSTATS_VERSION} (ioc status and host statistics)"
    "asyn ${ASYN_VERSION} (Asyn Support)"
)
MODULE_SELECTIONS=() # Array to store Y/N choices, parallel to MODULE_KEYS

BASE_DOWNLOAD_URL_PREFIXES="https://epics.anl.gov/download/base/base-"
BASE_DOWNLOAD_URL_SUFFIXES=".tar.gz"
EPICS_VERSION="" # Will be set based on user selection or --version
BASE_DOWNLOAD_URL="" # Will be set based on user selection
BASE_ARCHIVE_NAME="" # Will be set based on user selection
BASE_PATH_NAME_RAW="" # Will be set based on user selection

# epics path structure
EPICS_TOP_DIR="" # Will be set based on user selection
EPICS_DOWNLOADS_DIR="" # Will be set based on user selection
EPICS_BASE_DIR="" # Will be set based on user selection
EPICS_MODULE_DIR="" # Will be set based on user selection
EPICS_IOC_DIR="" # Will be set based on user selection
EPICS_EXTENSIONS_DIR="" # Will be set based on user selection

# CLI overrides for non-interactive builds
CLI_VERSION=""
CLI_MODULES=""
SKIP_ENV_PROMPT=false
AUTO_YES=false
BUILD_IN_RAM=false

# others
NOW=""
CPU_CORES=""
RAM_BUILD_DIR=""
RAM_BUILD_ACTIVE=false
#### Global Variables ##############

# Check if a command exists
check_cmd() {
    if ! [ -x "$(command -v "$1")" ]; then
        _red "Command $1 is required but not found. Please install $1."
        exit 1
    fi
    return 0
}

# Function to ask for reboot (not called by default in this script flow)
confirm_and_reboot() {
    read -p "It seems everything works fine. Ready to reboot? (Y/N): " user_input
    user_input=$(echo "${user_input}" | tr '[:lower:]' '[:upper:]')
    if [ "$user_input" == "Y" ]; then
        _red_bg "Rebooting..."
        sudo reboot now
    else
        _cyan "Exiting without reboot."
    fi
}

get_cpu_cores() {
    local raw_cores
    local jobs
    if command -v nproc > /dev/null 2>&1; then
        raw_cores=$(nproc) # Linux
    elif command -v sysctl > /dev/null 2>&1; then
        raw_cores=$(sysctl -n hw.ncpu) # macOS
    else
        raw_cores=1 # default to 1 if command not found
    fi

    # let's reserve 2 cores for system responsiveness
    jobs=$(( raw_cores > 8 ? 8 : raw_cores-2 ))
    if [ "$jobs" -lt 1 ]; then
        echo 1
    else
        echo "$jobs"
    fi
}

set_epics_host_arch() {
    local os_type
    local arch_type
    os_type=$(uname -s)
    arch_type=$(uname -m)

    EPICS_HOST_ARCH="unknown"
    if [ -r "${SCRIPT_DIR}/epics_host_arch.sh" ]; then
        EPICS_HOST_ARCH=$(bash "${SCRIPT_DIR}/epics_host_arch.sh" 2>/dev/null || echo "unknown")
    else
        case "$os_type" in
            "Linux")
                case "$arch_type" in
                    x86_64)
                        EPICS_HOST_ARCH="linux-x86_64"
                        ;;
                    i*86)
                        EPICS_HOST_ARCH="linux-x86"
                        ;;
                    arm*)
                        EPICS_HOST_ARCH="linux-arm"
                        ;;
                    aarch64*)
                        EPICS_HOST_ARCH="linux-aarch64"
                        ;;
                    *)
                        EPICS_HOST_ARCH="linux-unknown_arch"
                        ;;
                esac
                ;;
            "Darwin")
                case "$arch_type" in
                    x86_64|i386)
                        EPICS_HOST_ARCH="darwin-x86" # Intel Mac
                        ;;
                    arm*|aarch64*)
                        EPICS_HOST_ARCH="darwin-aarch64" # Apple Silicon
                        ;;
                    *)
                        EPICS_HOST_ARCH="darwin-unknown_arch"
                        ;;
                esac
                ;;
            *)
                _red "Warning: Neither Linux nor Darwin detected ($os_type). EPICS_HOST_ARCH remains 'unknown'."
                ;;
        esac
    fi

    export EPICS_HOST_ARCH
    _magenta "==============================================="
    _cyan "Detected OS Type: $os_type, Architecture Type: $arch_type"
    _cyan "EPICS_HOST_ARCH set to: $EPICS_HOST_ARCH"
    _magenta "==============================================="
    printf '\n'
}

get_module_selection() {
    local key_to_find="$1"
    for i in "${!MODULE_KEYS[@]}"; do
        if [[ "${MODULE_KEYS[$i]}" == "$key_to_find" ]]; then
            echo "${MODULE_SELECTIONS[$i]}"
            return
        fi
    done
    echo "N" # Default to N if not found, though should not happen
}

is_module_installed() {
    local module_name="$1"
    local module_path="$2"
    local check_file="$3"  # File to check for module completion (e.g., /path/to/lib/libxxx.a)

    if [ -d "${module_path}" ] && [ -f "${check_file}" ]; then
        _green "${module_name} is already installed at ${module_path}"
        _green "Found ${check_file}"
        _green "Skipping ${module_name} installation."
        printf '\n'
        return 0  # Module is installed
    else
        return 1  # Module is not installed
    fi
}

# Helper function: idempotently set KEY=VALUE in an EPICS configure/*.local file
set_config_var() {
    local file="$1"
    local key="$2"
    local value="$3"
    local tmp_file="${file}.tmp.$$"

    if [ -f "$file" ]; then
        grep -v "^${key}=" "$file" > "$tmp_file" || true
        mv -f "$tmp_file" "$file"
    fi
    printf '%s=%s\n' "$key" "$value" >> "$file"
}

cleanup_ram_build() {
    if [ "${RAM_BUILD_ACTIVE:-false}" = true ]; then
        if [ -n "${EPICS_TOP_DIR:-}" ] && [ -L "${EPICS_TOP_DIR}" ]; then
            rm -f "${EPICS_TOP_DIR}"
        fi
        if [ -n "${RAM_BUILD_DIR:-}" ] && [ -d "${RAM_BUILD_DIR}" ]; then
            rm -rf "${RAM_BUILD_DIR}"
        fi
        RAM_BUILD_ACTIVE=false
        _red "Cleaned up temporary RAM build directory."
    fi
}

# Helper function: download file atomically via .part if not already present
download_file() {
    local url="$1"
    local filename="$2"
    local download_dir="$3"
    local part_file="${filename}.part"

    cd "${download_dir}" || { _red "Failed to cd to ${download_dir}"; return 1; }

    if [ -f "${filename}" ]; then
        _yellow "${filename} already exists. Skipping download."
        return 0
    fi

    _cyan "Downloading ${filename} from ${url} to ${download_dir}..."
    if ! wget -c --timeout=30 "${url}" -O "${part_file}"; then
        _red "Failed to download ${filename}"
        return 1
    fi
    mv -f "${part_file}" "${filename}"
    return 0
}

# Helper function: extract archive
extract_archive() {
    local filename="$1"
    local target_dir="$2"

    _cyan "Extracting ${filename} to ${target_dir}"
    tar -zxf "${filename}" -C "${target_dir}"
    if [ $? -ne 0 ]; then
        _red "Failed to extract ${filename}"
        return 1
    fi
    return 0
}

install_base() {
    # --- Install EPICS Base ---
    _cyan "=== Installing EPICS base ===\n"
    download_file "${BASE_DOWNLOAD_URL}" "${BASE_ARCHIVE_NAME}" "${EPICS_DOWNLOADS_DIR}" || return 1

    extract_archive "${BASE_ARCHIVE_NAME}" "${EPICS_TOP_DIR}" || return 1

    _yellow "Changing to EPICS TOP directory: ${EPICS_TOP_DIR}"
    cd "${EPICS_TOP_DIR}" || { _red "Failed to cd to ${EPICS_TOP_DIR}"; return 1; }

    if [ -d "${BASE_PATH_NAME_RAW}" ]; then
        _cyan "Found extracted base at ${BASE_PATH_NAME_RAW}, renaming to 'base'."
        # Remove existing 'base' directory if it's a symlink or an old non-compiled directory to avoid mv issues
        if [ -L "base" ] || [ -d "base" ]; then
            _yellow "Removing existing 'base' directory/symlink before renaming."
            mv "${EPICS_BASE_DIR}" "${EPICS_BASE_DIR}-old-${NOW}"
        fi
        mv "${BASE_PATH_NAME_RAW}" "${EPICS_BASE_DIR}"
        if [ $? -ne 0 ]; then
            _red "Failed to rename extracted base directory to 'base'."
            return 1
        fi
    else
        _red "Could not find extracted EPICS base directory (expected: ${BASE_PATH_NAME_RAW}). Please check archive content and extraction path."
        # List contents of EPICS_TOP_DIR for debugging
        ls -l "${EPICS_TOP_DIR}"
        return 1
    fi

    _yellow "Changing to EPICS Base directory: ${EPICS_BASE_DIR}"
    cd "${EPICS_BASE_DIR}" || return 1
    _cyan "=== Building EPICS Base (${EPICS_VERSION}) This may take a while ===\n"
    make -j ${CPU_CORES} 2>&1 | tee "${EPICS_BASE_DIR}/make-base-${EPICS_VERSION}-${NOW}.log"
    if [ $? -ne 0 ]; then
        _red "EPICS Base build failed!"
        return 1
    fi
    _green "=== EPICS base installed successfully ===\n"
    return 0
}

# procServ installation function
install_procserv() {

    _cyan "=== Installing ${PROCSERV_NAME} (${PROCSERV_VERSION}) ===\n"
    # Download and extract extensionsTop first
    download_file "${EXTENSIONS_TOP_DOWNLOAD_URL}" "${EXTENSIONS_TOP_ARCHIVE_NAME}" "${EPICS_DOWNLOADS_DIR}" || return 1
    extract_archive "${EXTENSIONS_TOP_ARCHIVE_NAME}" "${EPICS_TOP_DIR}" || return 1

    # Download procServ
    download_file "${PROCSERV_DOWNLOAD_URL}" "${PROCSERV_ARCHIVE_NAME}" "${EPICS_DOWNLOADS_DIR}" || return 1
    # Extract procServ
    mkdir -p "${EPICS_EXTENSIONS_DIR}/src"
    extract_archive "${PROCSERV_ARCHIVE_NAME}" "${EPICS_EXTENSIONS_DIR}/src" || return 1

    local PROCSERV_SRC_PATH="${EPICS_EXTENSIONS_DIR}/src/${PROCSERV_FOLDER_NAME}"
    if [ ! -d "${PROCSERV_SRC_PATH}" ]; then
        _red "Extracted ${PROCSERV_NAME} directory ${PROCSERV_SRC_PATH} not found."
        ls -l "${EPICS_EXTENSIONS_DIR}/src/"
        return 1
    fi

    # Configure
    cd "${PROCSERV_SRC_PATH}" || { _red "Failed to cd to ${PROCSERV_NAME} source."; return 1; }
    _cyan "Configuring ${PROCSERV_NAME}..."
    ./configure --enable-access-from-anywhere --with-epics-top="../.." 2>&1 | tee "${PROCSERV_SRC_PATH}/configure-${PROCSERV_FOLDER_NAME}-${NOW}.log"
    if [ $? -ne 0 ]; then
        _red "Failed to configure ${PROCSERV_NAME}."
        return 1
    fi

    # Build
    _cyan "=== Building ${PROCSERV_NAME} ===\n"
    make 2>&1 | tee "${EPICS_EXTENSIONS_DIR}/make-${PROCSERV_FOLDER_NAME}-${NOW}.log"
    if [ $? -ne 0 ]; then
        _red "${PROCSERV_NAME} build failed. Check log for details."
        return 1
    fi

    _green "=== ${PROCSERV_NAME} installed successfully ===\n"
    return 0
}

# common module installation function
module_src_prep() {
    local module_name="$1"
    local module_archive_name="$2"
    local module_folder_name="$3"
    local module_download_url="$4"

    local module_src_path="${EPICS_MODULE_DIR}/${module_folder_name}"

    _cyan "=== Installing ${module_name} ==="
    download_file "${module_download_url}" "${module_archive_name}" "${EPICS_DOWNLOADS_DIR}" || return 1
    extract_archive "${module_archive_name}" "${EPICS_MODULE_DIR}" || return 1

    if [ ! -d "${module_src_path}" ]; then
        _red "Extracted ${module_name} directory ${module_src_path} not found."
        ls -l "${EPICS_MODULE_DIR}"
        return 1
    fi

    cd "${module_src_path}" || { _red "Failed to cd to ${module_name} source."; return 1; }
    return 0
}
module_src_build() {
    local module_name="$1"
    local module_src_path="$2"

    cd "${module_src_path}" || { _red "Failed to cd to ${module_name} source."; return 1; }
    _cyan "Set EPICS_BASE to configure/RELEASE.local..."
    if ! set_config_var "configure/RELEASE.local" "EPICS_BASE" "${EPICS_BASE_DIR}"; then
        _red "Failed to write ${module_name} RELEASE.local"
        return 1
    fi

    _cyan "=== Building ${module_name} ==="
    if ! make 2>&1 | tee "${module_src_path}/make-${module_name}-${NOW}.log"; then
        _red "${module_name} build failed. Check log for details."
        return 1
    fi
    _green "=== ${module_name} installed successfully ==="
    return 0
}


append_env_line() {
    local target_file="$1"
    local line="$2"
    printf '%s\n' "$line" >> "$target_file"
}

install_epics() {
    EPICS_ROOT_DIR="$1"
    CPU_CORES=$(get_cpu_cores)
    NOW=$(date '+%Y%m%d_%H%M%S')

    # --- Check required commands ---
    _cyan "Checking prerequisite commands..."
    check_cmd make
    check_cmd tee
    check_cmd perl
    check_cmd git
    check_cmd wget
    _cyan "All prerequisite commands found."

    set_epics_host_arch

    local choice
    local yn_choice
    local file_after_make=""

    if [[ -n "$CLI_VERSION" ]]; then
        EPICS_VERSION="${CLI_VERSION#R}"
    else
        _cyan "EPICS Version Selection:"
        for i in "${!EPICS_VERSIONS_LIST[@]}"; do
            printf "  %d) %s\n" "$((i+1))" "${EPICS_VERSIONS_LIST[$i]}"
        done

        while true; do
            read -r -p "Select EPICS version to install (1-${#EPICS_VERSIONS_LIST[@]}): " choice
            if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "${#EPICS_VERSIONS_LIST[@]}" ]; then
                EPICS_VERSION="${EPICS_VERSIONS_LIST[$((choice-1))]}"
                break
            else
                _yellow "Invalid selection. Please enter a number between 1 and ${#EPICS_VERSIONS_LIST[@]}."
            fi
        done
    fi

    EPICS_TOP_DIR="${EPICS_ROOT_DIR}/epics/R${EPICS_VERSION}"
    EPICS_DOWNLOADS_DIR="${EPICS_ROOT_DIR}/epics/downloads"
    EPICS_BASE_DIR="${EPICS_TOP_DIR}/base"
    EPICS_MODULE_DIR="${EPICS_TOP_DIR}/modules"
    EPICS_IOC_DIR="${EPICS_TOP_DIR}/ioc"
    EPICS_EXTENSIONS_DIR="${EPICS_TOP_DIR}/extensions"

    BASE_DOWNLOAD_URL="${BASE_DOWNLOAD_URL_PREFIXES}${EPICS_VERSION}${BASE_DOWNLOAD_URL_SUFFIXES}"
    BASE_ARCHIVE_NAME="base-${EPICS_VERSION}.tar.gz"
    BASE_PATH_NAME_RAW="${EPICS_BASE_DIR}-${EPICS_VERSION}"
    _magenta "==============================================="
    _cyan "Selected EPICS version: ${EPICS_VERSION}"
    _cyan "Download URL: ${BASE_DOWNLOAD_URL}"
    _cyan "Archive name for download: ${BASE_ARCHIVE_NAME}"
    _magenta "==============================================="
    printf '\n'

    _magenta "==============================================="
    _cyan "EPICS ROOT set to: ${EPICS_ROOT_DIR}"
    _cyan "EPICS TOP set to: ${EPICS_TOP_DIR}"
    _cyan "EPICS base set to: ${EPICS_BASE_DIR}"
    _cyan "EPICS modules set to: ${EPICS_MODULE_DIR}"
    _cyan "EPICS ioc set to: ${EPICS_IOC_DIR}"
    _cyan "EPICS extensions set at: ${EPICS_EXTENSIONS_DIR}"
    _cyan "Downloads will be in: ${EPICS_DOWNLOADS_DIR}"
    _magenta "===============================================\n"

    if [ "${BUILD_IN_RAM:-false}" = true ]; then
        RAM_BUILD_DIR="/dev/shm/epics_build_R${EPICS_VERSION}_${NOW}"
        _cyan "Setting up RAM build directory: ${RAM_BUILD_DIR}"
        mkdir -p "${RAM_BUILD_DIR}"
        mkdir -p "${EPICS_ROOT_DIR}/epics"

        if [ -e "${EPICS_TOP_DIR}" ] || [ -L "${EPICS_TOP_DIR}" ]; then
            _yellow "Existing ${EPICS_TOP_DIR} found. Backing up to ${EPICS_TOP_DIR}-old-${NOW}..."
            mv "${EPICS_TOP_DIR}" "${EPICS_TOP_DIR}-old-${NOW}"
        fi

        ln -sfn "${RAM_BUILD_DIR}" "${EPICS_TOP_DIR}"
        RAM_BUILD_ACTIVE=true
        _green "Linked ${EPICS_TOP_DIR} -> ${RAM_BUILD_DIR} (all build I/O routed to RAM)"

        # Clean up symlink and temporary directory on failure or interruption
        trap 'cleanup_ram_build' EXIT
        trap 'cleanup_ram_build; exit 130' INT TERM
    fi

    # create necessary directories
    # donot create base and extensions here, they will be renamed after extraction
    mkdir -p "${EPICS_TOP_DIR}"
    mkdir -p "${EPICS_MODULE_DIR}"
    mkdir -p "${EPICS_IOC_DIR}"
    mkdir -p "${EPICS_DOWNLOADS_DIR}"

    # --- Module Selection ---
    _cyan "=== EPICS Module Selection ==="

    if [[ -n "$CLI_MODULES" ]]; then
        for i in "${!MODULE_KEYS[@]}"; do
            MODULE_SELECTIONS[$i]="N"
        done
        if [[ "$CLI_MODULES" == "all" ]]; then
            for i in "${!MODULE_KEYS[@]}"; do
                MODULE_SELECTIONS[$i]="Y"
            done
        elif [[ "$CLI_MODULES" != "none" ]]; then
            local req_mod matched
            local -a req_list
            IFS=',' read -r -a req_list <<< "$CLI_MODULES"
            for req_mod in "${req_list[@]}"; do
                matched=false
                for i in "${!MODULE_KEYS[@]}"; do
                    if [[ "${MODULE_KEYS[$i]}" == "$req_mod" ]]; then
                        MODULE_SELECTIONS[$i]="Y"
                        matched=true
                        break
                    fi
                done
                if [[ "$matched" != true ]]; then
                    _red "Unknown module in --modules: ${req_mod}"
                    _yellow "Available modules: ${MODULE_KEYS[*]}"
                    exit 2
                fi
            done
        fi
        for i in "${!MODULE_KEYS[@]}"; do
            if [[ "${MODULE_SELECTIONS[$i]}" == "Y" ]]; then
                _cyan "${MODULE_KEYS[$i]} will be installed."
            else
                _yellow "${MODULE_KEYS[$i]} will NOT be installed."
            fi
        done
    else
        for i in "${!MODULE_KEYS[@]}"; do
            local m_key="${MODULE_KEYS[$i]}"
            local m_desc="${MODULE_DESC[$i]}"

            while true; do
                read -r -p "Install module: ${m_desc}? (Y/N): " yn_choice
                yn_choice=$(echo "${yn_choice}" | tr '[:lower:]' '[:upper:]')
                if [[ "$yn_choice" == "Y" || "$yn_choice" == "N" ]]; then
                    MODULE_SELECTIONS[$i]=$yn_choice # Store selection
                    if [[ "$yn_choice" == "Y" ]]; then
                        _cyan "${m_key} will be installed."
                    else
                        _yellow "${m_key} will NOT be installed."
                    fi
                    break
                else
                    _red "Invalid input. Please enter Y or N."
                fi
            done
        done
    fi

    # --- Handle mrfioc2 dependencies ---
    # If mrfioc2 is selected but devlib2 is not, auto-select devlib2
    if [[ "$(get_module_selection "${MRFIOC2_NAME}")" == "Y" && "$(get_module_selection "${DEVLIB2_NAME}")" == "N" ]]; then
        _cyan "mrfioc2 depends on devlib2. Auto-enabling devlib2 installation."
        for i in "${!MODULE_KEYS[@]}"; do
            if [[ "${MODULE_KEYS[$i]}" == "${DEVLIB2_NAME}" ]]; then
                MODULE_SELECTIONS[$i]="Y"
                break
            fi
        done
    fi
    if [[ "$(get_module_selection "${SEQUENCER_NAME}")" == "Y" ]]; then
        _cyan "Sequencer requires re2c for building. Checking for re2c..."
        check_cmd re2c # sequencer build dependency
        _green "re2c found. sequencer build should work fine.\n"
    fi

    if [[ "$(get_module_selection "${ASYN_NAME}")" == "Y" && "${EPICS_HOST_ARCH}" == linux* ]]; then
        _cyan "asyn requires TIRPC for building on Linux. Checking for TIRPC..."
        if [[ -f "/usr/include/tirpc/rpc/rpc.h" ]]; then
            _green "TIRPC header file found. asyn build should work fine.\n"
        else
            _yellow "TIRPC header file not found in /usr/include/tirpc/rpc/rpc.h."
            _yellow "Please install TIRPC development package and re-run this script."
            _yellow "  - Debian/Ubuntu: sudo apt install libtirpc-dev"
            _yellow "  - RHEL/CentOS/Fedora: sudo dnf install libtirpc-devel"
            exit 1
        fi
    fi

    # see asyn issue #223, hope this will be fixed soon so that we can remove this workaround
    # fixed in Asyn R4-46
    # if [[ "$(get_module_selection "${ASYN_NAME}")" == "Y" && ${EPICS_VERSION} == "3.15.9"]]; then
    #     _cyan "EPICS version ${EPICS_VERSION} and asyn version ${ASYN_VERSION} are selected"
    #     _cyan "But asyn-R4-44 and later have compatibility issues with EPICS 3.15.9"
    #     _yellow "Change asyn version to ${ASYN_VERSION} for compatibility with EPICS 3.15.9\n"
    #     # asyn related variables
    #     ASYN_NAME="asyn"
    #     ASYN_VERSION="4-43"
    #     ASYN_ARCHIVE_NAME="${ASYN_NAME}-R${ASYN_VERSION}.tar.gz"
    #     ASYN_FOLDER_NAME="${ASYN_NAME}-R${ASYN_VERSION}"
    #     ASYN_DOWNLOAD_URL="https://github.com/epics-modules/${ASYN_NAME}/archive/refs/tags/R${ASYN_VERSION}.tar.gz"
    # fi


    file_after_make="${EPICS_BASE_DIR}/bin/${EPICS_HOST_ARCH}/softIoc"
    # Check if EPICS Base is already installed
    if ! is_module_installed "EPICS Base" "${EPICS_BASE_DIR}" "${file_after_make}"; then
        install_base || { _red "Failed to install EPICS Base. Aborting."; exit 1; }
    fi

    # --- Install Optional Modules ---
    _cyan "=== Installing Optional Modules ===\n"

    # Check if procServ is already installed
    file_after_make="${EPICS_EXTENSIONS_DIR}/bin/${EPICS_HOST_ARCH}/${PROCSERV_NAME}"
    if ! is_module_installed "${PROCSERV_NAME}"  "${EPICS_EXTENSIONS_DIR}" "${file_after_make}"; then
        install_procserv || { _red "Failed to install ${PROCSERV_NAME}. Aborting."; exit 1; }
    fi


    # Install devlib2 if selected
    local DEVLIB2_SRC_PATH="${EPICS_MODULE_DIR}/${DEVLIB2_FOLDER_NAME}"
    if [[ "$(get_module_selection "${DEVLIB2_NAME}")" == "Y" ]]; then
        # Check if devlib2 is already installed
        file_after_make="${DEVLIB2_SRC_PATH}/dbd/epicspci.dbd"
        if ! is_module_installed "${DEVLIB2_NAME}"  "${DEVLIB2_SRC_PATH}" "${file_after_make}"; then
            module_src_prep "${DEVLIB2_NAME}" "${DEVLIB2_ARCHIVE_NAME}" "${DEVLIB2_FOLDER_NAME}" "${DEVLIB2_DOWNLOAD_URL}" || { _red "Failed to prepare ${DEVLIB2_NAME} source. Aborting."; exit 1; }
            module_src_build "${DEVLIB2_NAME}" "${DEVLIB2_SRC_PATH}" || { _red "Failed to build ${DEVLIB2_NAME}. Aborting."; exit 1; }
        fi
    fi


    # Install mrfioc2 if selected
    if [[ "$(get_module_selection "${MRFIOC2_NAME}")" == "Y" ]]; then
        # Check if mrfioc2 is already installed
        local MRFIOC2_SRC_PATH="${EPICS_MODULE_DIR}/${MRFIOC2_FOLDER_NAME}"
        file_after_make="${MRFIOC2_SRC_PATH}/dbd/mrf.dbd"
        if ! is_module_installed "${MRFIOC2_NAME}"  "${MRFIOC2_SRC_PATH}" "${file_after_make}"; then
            module_src_prep "${MRFIOC2_NAME}" "${MRFIOC2_ARCHIVE_NAME}" "${MRFIOC2_FOLDER_NAME}" "${MRFIOC2_DOWNLOAD_URL}" || { _red "Failed to prepare ${MRFIOC2_NAME} source. Aborting."; exit 1; }
            # extra setup
            cd "${MRFIOC2_SRC_PATH}" || { _red "Failed to cd to ${MRFIOC2_NAME} source."; exit 1; }
            set_config_var "configure/RELEASE.local" "DEVLIB2" "${DEVLIB2_SRC_PATH}"
            module_src_build "${MRFIOC2_NAME}" "${MRFIOC2_SRC_PATH}" || { _red "Failed to build ${MRFIOC2_NAME}. Aborting."; exit 1; }
        fi
    fi


    # Install sequencer if selected
    if [[ "$(get_module_selection "${SEQUENCER_NAME}")" == "Y" ]]; then
        # Check if sequencer is already installed
        local SEQUENCER_SRC_PATH="${EPICS_MODULE_DIR}/${SEQUENCER_FOLDER_NAME}"
        file_after_make="${SEQUENCER_SRC_PATH}/lib/${EPICS_HOST_ARCH}/libseq.a"
        if ! is_module_installed "${SEQUENCER_NAME}"  "${SEQUENCER_SRC_PATH}" "${file_after_make}"; then
            module_src_prep "${SEQUENCER_NAME}" "${SEQUENCER_ARCHIVE_NAME}" "${SEQUENCER_FOLDER_NAME}" "${SEQUENCER_DOWNLOAD_URL}" || { _red "Failed to prepare ${SEQUENCER_NAME} source. Aborting."; exit 1; }
            module_src_build "${SEQUENCER_NAME}" "${SEQUENCER_SRC_PATH}" || { _red "Failed to build ${SEQUENCER_NAME}. Aborting."; exit 1; }
        fi
    fi

    # Install iocStats if selected
    if [[ "$(get_module_selection "${IOCSTATS_NAME}")" == "Y" ]]; then
        # Check if iocStats is already installed
        local IOCSTATS_SRC_PATH="${EPICS_MODULE_DIR}/${IOCSTATS_FOLDER_NAME}"
        file_after_make="${IOCSTATS_SRC_PATH}/lib/${EPICS_HOST_ARCH}/libdevIocStats.a"
        if ! is_module_installed "${IOCSTATS_NAME}"  "${IOCSTATS_SRC_PATH}" "${file_after_make}"; then
            module_src_prep "${IOCSTATS_NAME}" "${IOCSTATS_ARCHIVE_NAME}" "${IOCSTATS_FOLDER_NAME}" "${IOCSTATS_DOWNLOAD_URL}" || { _red "Failed to prepare ${IOCSTATS_NAME} source. Aborting."; exit 1; }
            # extra setup
            cd "${IOCSTATS_SRC_PATH}" || { _red "Failed to cd to ${IOCSTATS_NAME} source."; exit 1; }
            set_config_var "configure/RELEASE.local" "MAKE_TEST_IOC_APP" "NO"
            module_src_build "${IOCSTATS_NAME}" "${IOCSTATS_SRC_PATH}" || { _red "Failed to build ${IOCSTATS_NAME}. Aborting."; exit 1; }
        fi
    fi

    # Install asyn if selected
    if [[ "$(get_module_selection "${ASYN_NAME}")" == "Y" ]]; then
        # Check if asyn is already installed
        local ASYN_SRC_PATH="${EPICS_MODULE_DIR}/${ASYN_FOLDER_NAME}"
        file_after_make="${ASYN_SRC_PATH}/lib/${EPICS_HOST_ARCH}/libasyn.a"
        if ! is_module_installed "${ASYN_NAME}"  "${ASYN_SRC_PATH}" "${file_after_make}"; then
            module_src_prep "${ASYN_NAME}" "${ASYN_ARCHIVE_NAME}" "${ASYN_FOLDER_NAME}" "${ASYN_DOWNLOAD_URL}" || { _red "Failed to prepare ${ASYN_NAME} source. Aborting."; exit 1; }
            # extra setup
            cd "${ASYN_SRC_PATH}" || { _red "Failed to cd to ${ASYN_NAME} source."; exit 1; }
            set_config_var "configure/RELEASE.local" "SUPPORT" "${EPICS_MODULE_DIR}"
            case ${EPICS_HOST_ARCH} in
                linux*)
                    _cyan "Enabling TIRPC on Linux..."
                    set_config_var "configure/CONFIG_SITE.local" "TIRPC" "YES"
                ;;
            esac
            module_src_build "${ASYN_NAME}" "${ASYN_SRC_PATH}" || { _red "Failed to build ${ASYN_NAME}. Aborting."; exit 1; }
        fi
    fi

    if [ "${BUILD_IN_RAM:-false}" = true ] && [ -n "${RAM_BUILD_DIR}" ]; then
        local staging_dir="${EPICS_TOP_DIR}.staging-${NOW}"
        _magenta "==============================================="
        _cyan "=== Syncing EPICS build from RAM (/dev/shm) to disk ==="
        _yellow "Copying compiled files to ${staging_dir}..."
        if ! cp -a "${RAM_BUILD_DIR}" "${staging_dir}"; then
            rm -rf "${staging_dir}"
            _red "Failed to copy RAM build to disk. Keeping ${RAM_BUILD_DIR} intact for manual recovery."
            RAM_BUILD_ACTIVE=false
            trap - EXIT INT TERM
            exit 1
        fi
        rm -f "${EPICS_TOP_DIR}"
        if ! mv "${staging_dir}" "${EPICS_TOP_DIR}"; then
            _red "Failed to move ${staging_dir} into ${EPICS_TOP_DIR}. Keeping ${RAM_BUILD_DIR} intact."
            RAM_BUILD_ACTIVE=false
            trap - EXIT INT TERM
            exit 1
        fi
        _green "Build files successfully saved to disk."
        _yellow "Cleaning up RAM disk directory ${RAM_BUILD_DIR}..."
        RAM_BUILD_ACTIVE=false
        trap - EXIT INT TERM
        rm -rf "${RAM_BUILD_DIR}"
        _green "RAM disk cleaned up successfully."
        _magenta "==============================================="
        printf '\n'
    fi

    _cyan "=== EPICS Installation Script Finished ==="
    _cyan "EPICS Base Version: ${EPICS_VERSION}"
    _cyan "Installed to: ${EPICS_TOP_DIR}"
    _cyan "Remember to set up your environment variables to use this EPICS installation."

    if [[ "$SKIP_ENV_PROMPT" == true ]]; then
        return 0
    fi

    local env_target_file="${HOME}/.bashrc"
    if [ -d "${HOME}/.config/common" ]; then
        env_target_file="${HOME}/.config/common/local.sh"
    fi

    read -r -e -p "Do you want to append EPICS ENVs to ${env_target_file}? (Y/N): " yn_choice
    yn_choice=$(echo "${yn_choice}" | tr '[:lower:]' '[:upper:]')
    if [[ "$yn_choice" == "Y" ]]; then
        if [ -f "${env_target_file}" ] && grep -q "EPICS_BASE_DIR" "${env_target_file}"; then
            _yellow "EPICS environment variables already exist in ${env_target_file}, skipping."
        else
            _cyan "Adding EPICS env to ${env_target_file}"
            append_env_line "${env_target_file}" ""
            append_env_line "${env_target_file}" "export EPICS_BASE_DIR=${EPICS_BASE_DIR}"
            append_env_line "${env_target_file}" "export EPICS_HOST_ARCH=${EPICS_HOST_ARCH}"
            append_env_line "${env_target_file}" "export EPICS_IOCSH_HISTFILE=''"
            append_env_line "${env_target_file}" "alias cdb='cd ${EPICS_BASE_DIR}'"
            append_env_line "${env_target_file}" "alias cdm='cd ${EPICS_MODULE_DIR}'"
            append_env_line "${env_target_file}" "alias cdi='cd ${EPICS_IOC_DIR}'"
            append_env_line "${env_target_file}" "export PATH=${EPICS_EXTENSIONS_DIR}/bin/${EPICS_HOST_ARCH}:${EPICS_BASE_DIR}/bin/${EPICS_HOST_ARCH}:\${PATH}"
            append_env_line "${env_target_file}" ""
        fi
    fi
}

check_ram_disk() {
    if [ ! -d /dev/shm ]; then
        _red "Error: /dev/shm is not available on this system (RAM build requires /dev/shm)."
        return 1
    fi
    local avail_kb
    avail_kb=$(df -Pk /dev/shm 2>/dev/null | awk 'NR==2 {print $4}')
    if [ -n "$avail_kb" ]; then
        local avail_mb=$((avail_kb / 1024))
        _cyan "Available memory in /dev/shm: ${avail_mb} MB"
        if [ "$avail_mb" -lt 1000 ]; then
            _yellow "Warning: /dev/shm has less than 1000 MB free space."
            _yellow "EPICS Base + modules build might run out of memory."
            if [[ "$AUTO_YES" != true ]]; then
                read -r -p "Do you want to continue anyway? (y/N): " cont
                if [[ ! "$cont" =~ ^[Yy]$ ]]; then
                    _red "Build aborted."
                    return 1
                fi
            fi
        fi
    fi
    return 0
}

list_supported() {
    _cyan "Supported EPICS Base versions:"
    local v
    for v in "${EPICS_VERSIONS_LIST[@]}"; do
        printf '  %s\n' "$v"
    done
    _cyan "Supported optional modules:"
    local i
    for i in "${!MODULE_KEYS[@]}"; do
        printf '  %-12s %s\n' "${MODULE_KEYS[$i]}" "${MODULE_DESC[$i]}"
    done
}

help() {
    local exit_code="${1:-1}"
    _cyan "Usage: $0 [1|2|3|h] | [options]"
    _cyan "Interactive presets:"
    _cyan "  1 - Install EPICS to a user-defined path (default: ${EPICS_ROOT_DIR_DEFAULT})"
    _cyan "  2 - Install EPICS to /tmp (for testing)"
    _cyan "  3 - Build in RAM (/dev/shm) and install to target path (SD-card friendly)"
    _cyan "  h - Display this help message"
    _cyan ""
    _cyan "Non-interactive / CLI options:"
    _cyan "  --root <dir>              Target root directory (default: ${EPICS_ROOT_DIR_DEFAULT})"
    _cyan "  --version <ver>           EPICS Base version (e.g. 7.0.11 or R7.0.11)"
    _cyan "  --modules <list|all|none> Comma-separated modules (${MODULE_KEYS[*]})"
    _cyan "  --ram                     Build in RAM (/dev/shm) and sync atomically to disk"
    _cyan "  --skip-env                Do not prompt to append shell environment variables"
    _cyan "  --yes                     Auto-confirm warnings (e.g. low /dev/shm space)"
    _cyan "  --list                    List supported EPICS Base versions and modules"
    _cyan "  -h, --help                Display this help message"
    exit "$exit_code"
}

if [ "$#" -eq 0 ]; then
    help 1
fi

# Preserve legacy single-argument interactive presets (1, 2, 3, h).
if [ "$#" -eq 1 ]; then
    case "$1" in
        1)
            read -r -e -p "Enter the target installation path [default: ${EPICS_ROOT_DIR_DEFAULT}]: " user_path
            EPICS_ROOT_DIR="${user_path:-${EPICS_ROOT_DIR_DEFAULT}}"
            if [[ ! -d "$EPICS_ROOT_DIR" ]]; then
                _red "Error: ${EPICS_ROOT_DIR} is not a valid path"
                exit 1
            fi
            _green "Selected installation path: ${EPICS_ROOT_DIR}"
            install_epics "${EPICS_ROOT_DIR}"
            exit 0
            ;;
        2)
            _green "Selected installation path: /tmp"
            install_epics "/tmp"
            exit 0
            ;;
        3)
            check_ram_disk || exit 1
            read -r -e -p "Enter the final target installation path [default: ${EPICS_ROOT_DIR_DEFAULT}]: " user_path
            EPICS_ROOT_DIR="${user_path:-${EPICS_ROOT_DIR_DEFAULT}}"
            if [[ ! -d "$EPICS_ROOT_DIR" ]]; then
                _red "Error: ${EPICS_ROOT_DIR} is not a valid path"
                exit 1
            fi
            BUILD_IN_RAM=true
            _green "Selected installation path: ${EPICS_ROOT_DIR} (Build mode: in-RAM)"
            install_epics "${EPICS_ROOT_DIR}"
            exit 0
            ;;
        h|--help|-h)
            help 0
            ;;
        --list)
            list_supported
            exit 0
            ;;
    esac
fi

# Parse CLI flags for scripted / non-interactive installations.
EPICS_ROOT_DIR="${EPICS_ROOT_DIR_DEFAULT}"
while [ "$#" -gt 0 ]; do
    case "$1" in
        --root)
            [ "$#" -ge 2 ] || { _red "--root requires a directory argument."; exit 2; }
            EPICS_ROOT_DIR="$2"
            shift 2
            ;;
        --version)
            [ "$#" -ge 2 ] || { _red "--version requires a version argument."; exit 2; }
            CLI_VERSION="${2#R}"
            shift 2
            ;;
        --modules)
            [ "$#" -ge 2 ] || { _red "--modules requires a module list (or all/none)."; exit 2; }
            CLI_MODULES="$2"
            shift 2
            ;;
        --ram)
            BUILD_IN_RAM=true
            shift
            ;;
        --skip-env)
            SKIP_ENV_PROMPT=true
            shift
            ;;
        --yes)
            AUTO_YES=true
            shift
            ;;
        --list)
            list_supported
            exit 0
            ;;
        -h|--help)
            help 0
            ;;
        *)
            _red "Invalid option: $1"
            help 2
            ;;
    esac
done

if [[ ! -d "$EPICS_ROOT_DIR" ]]; then
    _red "Error: ${EPICS_ROOT_DIR} is not a valid path"
    exit 1
fi

if [[ "$BUILD_IN_RAM" == true ]]; then
    check_ram_disk || exit 1
    _green "Selected installation path: ${EPICS_ROOT_DIR} (Build mode: in-RAM)"
else
    _green "Selected installation path: ${EPICS_ROOT_DIR}"
fi
install_epics "${EPICS_ROOT_DIR}"

