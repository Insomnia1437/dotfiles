#!/usr/bin/env bash
set -euo pipefail

#### Colorized Output ##############
red='\033[31m'
yellow='\033[33m'
green='\033[92m'
blue='\033[94m'
magenta='\033[95m'
cyan='\033[96m'
none='\033[0m'

_red() { printf '%b%s%b\n' "${red}" "$*" "${none}" >&2; }
_blue() { printf '%b%s%b\n' "${blue}" "$*" "${none}"; }
_cyan() { printf '%b%s%b\n' "${cyan}" "$*" "${none}"; }
_green() { printf '%b%s%b\n' "${green}" "$*" "${none}"; }
_yellow() { printf '%b%s%b\n' "${yellow}" "$*" "${none}"; }
_magenta() { printf '%b%s%b\n' "${magenta}" "$*" "${none}"; }
#### Colorized Output ##############

#### Global Constants & State ##############
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=epics_versions.sh
source "${SCRIPT_DIR}/epics_versions.sh"

EPICS_ROOT_DIR_DEFAULT="${HOME}"
BASE_DOWNLOAD_URL_PREFIX="https://epics.anl.gov/download/base/base-"
BASE_DOWNLOAD_URL_SUFFIX=".tar.gz"
EXTENSIONS_TOP_ARCHIVE_NAME="extensionsTop_20120904.tar.gz"
EXTENSIONS_TOP_DOWNLOAD_URL="https://epics.anl.gov/download/extensions/${EXTENSIONS_TOP_ARCHIVE_NAME}"

# Selectable optional components (extensions + support modules) in build order
COMPONENT_KEYS=("procServ" "devlib2" "mrfioc2" "sequencer" "iocStats" "asyn" "calc" "stream")
COMPONENT_SELECTIONS=() # Parallel array of Y/N choices

# CLI & runtime configuration
EPICS_ROOT_DIR=""
ROOT_EXPLICIT=false
INTERACTIVE_MODE=false
CLI_VERSION=""
CLI_MODULES=""
CLI_BASE_DIR=""
CLI_JOBS=""
SKIP_BASE=false
SETUP_ENV=false
AUTO_YES=false
FORCE_REBUILD=false
KEEP_GOING=false
BUILD_IN_RAM=false
PROCSERV_REMOTE=true

# Derived paths & runtime state
EPICS_VERSION=""
EPICS_TOP_DIR=""
EPICS_DOWNLOADS_DIR=""
EPICS_BASE_DIR=""
EPICS_MODULE_DIR=""
EPICS_IOC_DIR=""
EPICS_EXTENSIONS_DIR=""
EPICS_LOGS_DIR=""
EPICS_HOST_ARCH=""
NOW=""
CPU_CORES=""
RAM_BUILD_DIR=""
RAM_BACKUP_DIR=""
RAM_BUILD_ACTIVE=false

# Summary tracking
SUMMARY_INSTALLED=()
SUMMARY_SKIPPED=()
SUMMARY_UNSUPPORTED=()
SUMMARY_FAILED=()
#### Global Constants & State ##############

#### Component Metadata Registry (Bash 3.2+ safe) ##############
normalize_component_key() {
    local raw
    raw=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
    case "$raw" in
        procserv)            echo "procServ" ;;
        devlib2)             echo "devlib2" ;;
        mrfioc2)             echo "mrfioc2" ;;
        sequencer)           echo "sequencer" ;;
        iocstats)            echo "iocStats" ;;
        asyn)                echo "asyn" ;;
        calc)                echo "calc" ;;
        stream|streamdevice) echo "stream" ;;
        *)                   return 1 ;;
    esac
}

component_desc() {
    case "$1" in
        procServ)  echo "procServ ${PROCSERV_VERSION} (IOC process wrapper extension)" ;;
        devlib2)   echo "devlib2 ${DEVLIB2_VERSION} (EPICS Device/Driver Library)" ;;
        mrfioc2)   echo "mrfioc2 ${MRFIOC2_VERSION} (MRF Timing System Support)" ;;
        sequencer) echo "sequencer ${SEQUENCER_VERSION} (State Notation Language Sequencer)" ;;
        iocStats)  echo "iocStats ${IOCSTATS_VERSION} (IOC status and host statistics)" ;;
        asyn)      echo "asyn ${ASYN_VERSION} (Asyn Support)" ;;
        calc)      echo "calc ${CALC_VERSION} (synApps Calculation / sCalcout Support)" ;;
        stream)    echo "stream ${STREAM_VERSION} (StreamDevice Protocol I/O Support)" ;;
        *)         return 1 ;;
    esac
}

component_archive() {
    case "$1" in
        procServ)  echo "procServ-${PROCSERV_VERSION}.tar.gz" ;;
        devlib2)   echo "devlib2-${DEVLIB2_VERSION}.tar.gz" ;;
        mrfioc2)   echo "mrfioc2-${MRFIOC2_VERSION}.tar.gz" ;;
        sequencer) echo "sequencer-R${SEQUENCER_VERSION}.tar.gz" ;;
        iocStats)  echo "iocStats-${IOCSTATS_VERSION}.tar.gz" ;;
        asyn)      echo "asyn-R${ASYN_VERSION}.tar.gz" ;;
        calc)      echo "calc-R${CALC_VERSION}.tar.gz" ;;
        stream)    echo "StreamDevice-${STREAM_VERSION}.tar.gz" ;;
        *)         return 1 ;;
    esac
}

component_folder() {
    case "$1" in
        procServ)  echo "procServ-${PROCSERV_VERSION}" ;;
        devlib2)   echo "devlib2-${DEVLIB2_VERSION}" ;;
        mrfioc2)   echo "mrfioc2-${MRFIOC2_VERSION}" ;;
        sequencer) echo "sequencer-R${SEQUENCER_VERSION}" ;;
        iocStats)  echo "iocStats-${IOCSTATS_VERSION}" ;;
        asyn)      echo "asyn-R${ASYN_VERSION}" ;;
        calc)      echo "calc-R${CALC_VERSION}" ;;
        stream)    echo "StreamDevice-${STREAM_VERSION}" ;;
        *)         return 1 ;;
    esac
}

component_url() {
    local key="$1"
    local repo
    repo="$(epics_module_repo "$key")"
    case "$key" in
        procServ)
            # procServ tag tarballs lack a pre-generated configure script; use release assets.
            echo "${repo}/releases/download/v${PROCSERV_VERSION}/procServ-${PROCSERV_VERSION}.tar.gz"
            ;;
        devlib2)
            echo "${repo}/archive/refs/tags/${DEVLIB2_VERSION}.tar.gz"
            ;;
        mrfioc2)
            echo "${repo}/archive/refs/tags/${MRFIOC2_VERSION}.tar.gz"
            ;;
        sequencer)
            echo "${repo}/archive/refs/tags/R${SEQUENCER_VERSION}.tar.gz"
            ;;
        iocStats)
            echo "${repo}/archive/refs/tags/${IOCSTATS_VERSION}.tar.gz"
            ;;
        asyn)
            echo "${repo}/archive/refs/tags/R${ASYN_VERSION}.tar.gz"
            ;;
        calc)
            echo "${repo}/archive/refs/tags/R${CALC_VERSION}.tar.gz"
            ;;
        stream)
            echo "${repo}/archive/refs/tags/${STREAM_VERSION}.tar.gz"
            ;;
        *)
            return 1
            ;;
    esac
}

component_check_file() {
    local key="$1"
    local folder
    folder="$(component_folder "$key")"
    case "$key" in
        procServ)  echo "${EPICS_EXTENSIONS_DIR}/bin/${EPICS_HOST_ARCH}/procServ" ;;
        devlib2)   echo "${EPICS_MODULE_DIR}/${folder}/dbd/epicspci.dbd" ;;
        mrfioc2)   echo "${EPICS_MODULE_DIR}/${folder}/dbd/mrf.dbd" ;;
        sequencer) echo "${EPICS_MODULE_DIR}/${folder}/lib/${EPICS_HOST_ARCH}/libseq.a" ;;
        iocStats)  echo "${EPICS_MODULE_DIR}/${folder}/lib/${EPICS_HOST_ARCH}/libdevIocStats.a" ;;
        asyn)      echo "${EPICS_MODULE_DIR}/${folder}/lib/${EPICS_HOST_ARCH}/libasyn.a" ;;
        calc)      echo "${EPICS_MODULE_DIR}/${folder}/lib/${EPICS_HOST_ARCH}/libcalc.a" ;;
        stream)    echo "${EPICS_MODULE_DIR}/${folder}/lib/${EPICS_HOST_ARCH}/libstream.a" ;;
        *)         return 1 ;;
    esac
}

component_parallel_safe() {
    case "$1" in
        # sequencer's lemon/re2c rules can race under high parallel make
        sequencer) return 1 ;;
        *)         return 0 ;;
    esac
}

component_supported_on_host() {
    case "$1" in
        devlib2|mrfioc2)
            if [[ "${EPICS_HOST_ARCH}" == darwin* ]]; then
                return 1
            fi
            ;;
    esac
    return 0
}
#### Component Metadata Registry ##############

#### Generic Helpers ##############
check_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        _red "Required command '$1' was not found. Please install it and retry."
        exit 1
    fi
}

check_downloader() {
    if ! command -v wget >/dev/null 2>&1 && ! command -v curl >/dev/null 2>&1; then
        _red "Either 'wget' or 'curl' is required for downloading archives."
        exit 1
    fi
}

check_compilers() {
    local has_cc=false
    local has_cxx=false
    local cc cxx
    for cc in "${CC:-}" gcc clang cc; do
        if [ -n "$cc" ] && command -v "$cc" >/dev/null 2>&1; then
            has_cc=true
            break
        fi
    done
    for cxx in "${CXX:-}" g++ clang++ c++; do
        if [ -n "$cxx" ] && command -v "$cxx" >/dev/null 2>&1; then
            has_cxx=true
            break
        fi
    done

    if [ "$has_cc" != true ] || [ "$has_cxx" != true ]; then
        _red "A working C and C++ compiler toolchain (gcc/g++ or clang/clang++) is required."
        exit 1
    fi
}

normalize_existing_dir() {
    local raw_dir="$1"
    if [ ! -d "$raw_dir" ]; then
        _red "Error: '${raw_dir}' is not an existing directory."
        return 1
    fi
    local abs_dir
    abs_dir="$(cd "$raw_dir" && pwd -P)"
    case "$abs_dir" in
        *[[:space:]]*)
            _red "Error: Path '${abs_dir}' contains whitespace, which breaks EPICS Makefiles."
            return 1
            ;;
    esac
    printf '%s\n' "$abs_dir"
}

prompt_read() {
    local prompt_text="$1"
    local var_name="$2"
    local use_readline="${3:-false}"
    local input=""

    if [ ! -t 0 ]; then
        _red "Interactive prompt required ('${prompt_text}'), but stdin is not a TTY."
        _yellow "Pass explicit CLI flags (e.g. --version, --modules) for non-interactive runs."
        exit 2
    fi

    if [ "$use_readline" = true ]; then
        if ! read -r -e -p "$prompt_text" input; then
            printf '\n'
            _red "Input stream closed (EOF). Aborting."
            exit 1
        fi
    else
        if ! read -r -p "$prompt_text" input; then
            printf '\n'
            _red "Input stream closed (EOF). Aborting."
            exit 1
        fi
    fi

    printf -v "$var_name" '%s' "$input"
}

get_cpu_cores() {
    if [ -n "$CLI_JOBS" ]; then
        echo "$CLI_JOBS"
        return 0
    fi

    local raw_cores=1
    if command -v nproc >/dev/null 2>&1; then
        raw_cores=$(nproc)
    elif command -v sysctl >/dev/null 2>&1; then
        raw_cores=$(sysctl -n hw.ncpu 2>/dev/null || echo 1)
    fi

    local jobs=$(( raw_cores - 2 ))
    if [ "$jobs" -lt 1 ]; then
        jobs=1
    fi
    echo "$jobs"
}

detect_base_version_from_dir() {
    local base_dir="$1"
    local cfg="${base_dir}/configure/CONFIG_BASE_VERSION"
    if [ ! -r "$cfg" ]; then
        return 1
    fi

    local ver rev mod
    ver=$(awk -F'=' '/^[[:space:]]*EPICS_VERSION[[:space:]]*=/{gsub(/[[:space:]]/, "", $2); print $2; exit}' "$cfg")
    rev=$(awk -F'=' '/^[[:space:]]*EPICS_REVISION[[:space:]]*=/{gsub(/[[:space:]]/, "", $2); print $2; exit}' "$cfg")
    mod=$(awk -F'=' '/^[[:space:]]*EPICS_MODIFICATION[[:space:]]*=/{gsub(/[[:space:]]/, "", $2); print $2; exit}' "$cfg")

    if [ -n "$ver" ] && [ -n "$rev" ] && [ -n "$mod" ]; then
        printf '%s.%s.%s\n' "$ver" "$rev" "$mod"
        return 0
    fi
    return 1
}

set_epics_host_arch() {
    local os_type arch_type
    os_type=$(uname -s)
    arch_type=$(uname -m)

    if [ ! -r "${SCRIPT_DIR}/epics_host_arch.sh" ]; then
        _red "Missing helper script: ${SCRIPT_DIR}/epics_host_arch.sh"
        exit 1
    fi

    if ! EPICS_HOST_ARCH=$(bash "${SCRIPT_DIR}/epics_host_arch.sh"); then
        _red "Failed to determine EPICS_HOST_ARCH for ${os_type}/${arch_type}."
        exit 1
    fi

    # Match dotfiles/common/epics.sh compatibility adjustment for EPICS 3.15
    if [[ "${EPICS_VERSION}" == 3.15* ]]; then
        if [ "${EPICS_HOST_ARCH}" = "linux-aarch64" ]; then
            _yellow "EPICS 3.15 does not support linux-aarch64; switching EPICS_HOST_ARCH to linux-arm."
            EPICS_HOST_ARCH="linux-arm"
        elif [ "${EPICS_HOST_ARCH}" = "darwin-aarch64" ]; then
            _yellow "Warning: EPICS 3.15 does not natively support darwin-aarch64 (Apple Silicon)."
        fi
    fi

    export EPICS_HOST_ARCH
    _magenta "==============================================="
    _cyan "Detected OS: ${os_type}, Arch: ${arch_type}"
    _cyan "EPICS_HOST_ARCH: ${EPICS_HOST_ARCH}"
    _magenta "==============================================="
    printf '\n'
}

get_component_selection() {
    local key_to_find="$1"
    local i
    for i in "${!COMPONENT_KEYS[@]}"; do
        if [ "${COMPONENT_KEYS[i]}" = "$key_to_find" ]; then
            echo "${COMPONENT_SELECTIONS[i]}"
            return 0
        fi
    done
    echo "N"
}

set_component_selection() {
    local key_to_set="$1"
    local val="$2"
    local i
    for i in "${!COMPONENT_KEYS[@]}"; do
        if [ "${COMPONENT_KEYS[i]}" = "$key_to_set" ]; then
            COMPONENT_SELECTIONS[i]="$val"
            return 0
        fi
    done
    return 1
}

is_component_installed() {
    local name="$1"
    local install_dir="$2"
    local check_file="$3"

    if [ "$FORCE_REBUILD" = true ]; then
        return 1
    fi

    if [ -d "$install_dir" ] && [ -f "$check_file" ] && [ ! -f "${install_dir}/.install_in_progress" ]; then
        _green "${name} is already installed at ${install_dir}"
        _green "Found ${check_file}; skipping."
        printf '\n'
        return 0
    fi
    return 1
}

# Idempotently set KEY=VALUE in an EPICS configure/* file (exact key match, Bash 3.2+ safe)
set_config_var() {
    local file="$1"
    local key="$2"
    local value="$3"
    local tmp_file="${file}.tmp.$$"

    if [ -f "$file" ]; then
        awk -v k="$key" '
            {
                line = $0
                sub(/^[[:space:]]+/, "", line)
                if (index(line, k) == 1) {
                    rest = substr(line, length(k) + 1)
                    if (rest ~ /^[[:space:]]*=/) next
                }
                print $0
            }
        ' "$file" > "$tmp_file"
        mv -f "$tmp_file" "$file"
    fi
    printf '%s=%s\n' "$key" "$value" >> "$file"
}

show_log_tail() {
    local log_file="$1"
    if [ -f "$log_file" ]; then
        _yellow "--- Last 30 lines of ${log_file} ---"
        tail -n 30 "$log_file" || true
        _yellow "--- Full log: ${log_file} ---"
    fi
}

verify_tar_gz() {
    local archive_path="$1"
    tar -tzf "$archive_path" >/dev/null 2>&1
}

download_file() {
    local url="$1"
    local filename="$2"
    local download_dir="$3"
    local dest="${download_dir}/${filename}"
    local part="${dest}.part"

    mkdir -p "$download_dir"

    if [ -f "$dest" ]; then
        if verify_tar_gz "$dest"; then
            _yellow "${filename} already exists and passed archive check. Skipping download."
            return 0
        fi
        _yellow "Existing ${filename} appears corrupted; removing and re-downloading."
        rm -f "$dest"
    fi

    rm -f "$part"
    _cyan "Downloading ${filename} from ${url}..."
    if command -v wget >/dev/null 2>&1; then
        if ! wget --timeout=30 --tries=3 -O "$part" "$url"; then
            rm -f "$part"
            _red "Failed to download ${filename} with wget."
            return 1
        fi
    else
        if ! curl -fSL --connect-timeout 30 --retry 3 -o "$part" "$url"; then
            rm -f "$part"
            _red "Failed to download ${filename} with curl."
            return 1
        fi
    fi

    if ! verify_tar_gz "$part"; then
        rm -f "$part"
        _red "Downloaded file ${filename} is not a valid gzip tar archive."
        return 1
    fi

    mv -f "$part" "$dest"
    return 0
}

extract_archive() {
    local archive_path="$1"
    local target_dir="$2"

    _cyan "Extracting $(basename "$archive_path") to ${target_dir}..."
    if ! tar -zxf "$archive_path" -C "$target_dir"; then
        _red "Failed to extract ${archive_path}."
        return 1
    fi
    return 0
}

run_make_logged() {
    local work_dir="$1"
    local log_file="$2"
    local jobs="$3"
    local label="$4"

    _cyan "=== Building ${label} (make -j ${jobs}) ==="
    if ! (cd "$work_dir" && make -j "${jobs}") 2>&1 | tee "$log_file"; then
        _red "${label} build failed."
        show_log_tail "$log_file"
        return 1
    fi
    return 0
}
#### Generic Helpers ##############

#### RAM Build Lifecycle ##############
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
            if [ "$AUTO_YES" != true ]; then
                local cont=""
                prompt_read "Do you want to continue anyway? (y/N): " cont
                if [[ ! "$cont" =~ ^[Yy]$ ]]; then
                    _red "Build aborted."
                    return 1
                fi
            fi
        fi
    fi
    return 0
}

cleanup_ram_build() {
    if [ "${RAM_BUILD_ACTIVE:-false}" = true ]; then
        if [ -n "${EPICS_TOP_DIR:-}" ] && [ -L "${EPICS_TOP_DIR}" ]; then
            rm -f "${EPICS_TOP_DIR}"
        fi
        if [ -n "${RAM_BACKUP_DIR:-}" ] && [ -e "${RAM_BACKUP_DIR}" ] && [ ! -e "${EPICS_TOP_DIR}" ]; then
            mv "${RAM_BACKUP_DIR}" "${EPICS_TOP_DIR}" && _yellow "Restored previous ${EPICS_TOP_DIR} from backup."
        fi
        if [ -n "${RAM_BUILD_DIR:-}" ] && [ -d "${RAM_BUILD_DIR}" ]; then
            rm -rf "${RAM_BUILD_DIR}"
        fi
        RAM_BUILD_ACTIVE=false
        _red "Cleaned up temporary RAM build directory."
    fi
}

setup_ram_build() {
    if [ -e "${EPICS_TOP_DIR}" ] || [ -L "${EPICS_TOP_DIR}" ]; then
        if [ "$FORCE_REBUILD" != true ]; then
            _red "Error: ${EPICS_TOP_DIR} already exists."
            _yellow "--ram is intended for clean builds. To add modules incrementally to an existing installation, omit --ram."
            _yellow "If you want to back up ${EPICS_TOP_DIR} and rebuild from scratch in RAM, pass --force as well."
            exit 1
        fi
        RAM_BACKUP_DIR="${EPICS_TOP_DIR}-old-${NOW}"
        _yellow "Existing ${EPICS_TOP_DIR} found (--force enabled). Backing up to ${RAM_BACKUP_DIR}..."
        mv "${EPICS_TOP_DIR}" "${RAM_BACKUP_DIR}"
    fi

    RAM_BUILD_DIR="/dev/shm/epics_build_R${EPICS_VERSION}_${NOW}"
    _cyan "Setting up RAM build directory: ${RAM_BUILD_DIR}"
    mkdir -p "${RAM_BUILD_DIR}"
    mkdir -p "$(dirname "${EPICS_TOP_DIR}")"

    ln -sfn "${RAM_BUILD_DIR}" "${EPICS_TOP_DIR}"
    RAM_BUILD_ACTIVE=true
    _green "Linked ${EPICS_TOP_DIR} -> ${RAM_BUILD_DIR} (build I/O routed to RAM)"

    trap 'cleanup_ram_build' EXIT
    trap 'cleanup_ram_build; exit 130' INT TERM
}

finalize_ram_build() {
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
}
#### RAM Build Lifecycle ##############

#### Installers ##############
install_base() {
    local archive_name="base-${EPICS_VERSION}.tar.gz"
    local download_url="${BASE_DOWNLOAD_URL_PREFIX}${EPICS_VERSION}${BASE_DOWNLOAD_URL_SUFFIX}"
    local raw_dir="${EPICS_TOP_DIR}/base-${EPICS_VERSION}"
    local log_file="${EPICS_LOGS_DIR}/make-base-${EPICS_VERSION}-${NOW}.log"

    _cyan "=== Installing EPICS Base (${EPICS_VERSION}) ==="
    download_file "$download_url" "$archive_name" "$EPICS_DOWNLOADS_DIR" || return 1

    # Clean any stale unrenamed extraction directory before extracting
    if [ -e "$raw_dir" ]; then
        rm -rf "$raw_dir"
    fi

    extract_archive "${EPICS_DOWNLOADS_DIR}/${archive_name}" "$EPICS_TOP_DIR" || return 1

    if [ ! -d "$raw_dir" ]; then
        _red "Expected extracted directory ${raw_dir} not found."
        ls -l "$EPICS_TOP_DIR"
        return 1
    fi

    if [ -L "$EPICS_BASE_DIR" ] || [ -d "$EPICS_BASE_DIR" ]; then
        _yellow "Backing up existing ${EPICS_BASE_DIR} to ${EPICS_BASE_DIR}-old-${NOW}..."
        mv "$EPICS_BASE_DIR" "${EPICS_BASE_DIR}-old-${NOW}"
    fi

    mv "$raw_dir" "$EPICS_BASE_DIR"
    touch "${EPICS_BASE_DIR}/.install_in_progress"
    rm -f "${EPICS_BASE_DIR}/.install_complete"

    if ! run_make_logged "$EPICS_BASE_DIR" "$log_file" "$CPU_CORES" "EPICS Base ${EPICS_VERSION}"; then
        return 1
    fi

    rm -f "${EPICS_BASE_DIR}/.install_in_progress"
    touch "${EPICS_BASE_DIR}/.install_complete"
    _green "=== EPICS Base (${EPICS_VERSION}) installed successfully ==="
    printf '\n'
    return 0
}

install_procserv() {
    local archive_name folder_name app_folder_name download_url src_path app_src_path build_dir configure_log make_log
    archive_name="$(component_archive procServ)"
    folder_name="$(component_folder procServ)"
    # procServ's ./configure --with-epics-top renames procServ-X.Y.Z -> procServ-X-Y-ZApp
    app_folder_name="${folder_name//./-}App"
    download_url="$(component_url procServ)"
    src_path="${EPICS_EXTENSIONS_DIR}/src/${folder_name}"
    app_src_path="${EPICS_EXTENSIONS_DIR}/src/${app_folder_name}"
    configure_log="${EPICS_LOGS_DIR}/configure-${folder_name}-${NOW}.log"
    make_log="${EPICS_LOGS_DIR}/make-${folder_name}-${NOW}.log"

    _cyan "=== Installing procServ (${PROCSERV_VERSION}) ==="

    # Only extract extensionsTop if extensions/configure/RELEASE does not exist yet (or --force)
    if [ ! -f "${EPICS_EXTENSIONS_DIR}/configure/RELEASE" ] || [ "$FORCE_REBUILD" = true ]; then
        download_file "$EXTENSIONS_TOP_DOWNLOAD_URL" "$EXTENSIONS_TOP_ARCHIVE_NAME" "$EPICS_DOWNLOADS_DIR" || return 1
        extract_archive "${EPICS_DOWNLOADS_DIR}/${EXTENSIONS_TOP_ARCHIVE_NAME}" "$EPICS_TOP_DIR" || return 1
    else
        _yellow "Existing ${EPICS_EXTENSIONS_DIR}/configure/RELEASE preserved."
    fi

    # Point extensions/configure/RELEASE to the active EPICS_BASE_DIR (needed for --base-dir)
    if [ -f "${EPICS_EXTENSIONS_DIR}/configure/RELEASE" ]; then
        set_config_var "${EPICS_EXTENSIONS_DIR}/configure/RELEASE" "EPICS_BASE" "${EPICS_BASE_DIR}"
    fi

    download_file "$download_url" "$archive_name" "$EPICS_DOWNLOADS_DIR" || return 1

    mkdir -p "${EPICS_EXTENSIONS_DIR}/src"
    rm -rf "$src_path" "$app_src_path"
    extract_archive "${EPICS_DOWNLOADS_DIR}/${archive_name}" "${EPICS_EXTENSIONS_DIR}/src" || return 1

    if [ ! -d "$src_path" ]; then
        _red "Extracted procServ directory ${src_path} not found."
        ls -l "${EPICS_EXTENSIONS_DIR}/src"
        return 1
    fi

    touch "${EPICS_EXTENSIONS_DIR}/.install_in_progress"
    rm -f "${EPICS_EXTENSIONS_DIR}/.install_complete"

    local -a cfg_args=("--with-epics-top=../..")
    if [ "$PROCSERV_REMOTE" = true ]; then
        cfg_args+=("--enable-access-from-anywhere")
    else
        _cyan "Configuring procServ for local-only access (--procserv-local-only)."
    fi

    _cyan "Configuring procServ..."
    if ! (cd "$src_path" && ./configure "${cfg_args[@]}") 2>&1 | tee "$configure_log"; then
        _red "Failed to configure procServ."
        show_log_tail "$configure_log"
        return 1
    fi

    # Detect directory renamed by procServ's ./configure --with-epics-top
    build_dir="$src_path"
    if [ -d "$app_src_path" ]; then
        build_dir="$app_src_path"
    elif [ ! -d "$src_path" ]; then
        local candidate
        for candidate in "${EPICS_EXTENSIONS_DIR}/src/${folder_name%%-*}"*; do
            if [ -d "$candidate" ] && [ -f "${candidate}/Makefile" ]; then
                build_dir="$candidate"
                break
            fi
        done
    fi

    if [ ! -d "$build_dir" ]; then
        _red "Could not locate procServ build directory after configure."
        ls -l "${EPICS_EXTENSIONS_DIR}/src"
        return 1
    fi

    if ! run_make_logged "$build_dir" "$make_log" "$CPU_CORES" "procServ ${PROCSERV_VERSION}"; then
        return 1
    fi

    rm -f "${EPICS_EXTENSIONS_DIR}/.install_in_progress"
    touch "${EPICS_EXTENSIONS_DIR}/.install_complete"
    _green "=== procServ installed successfully ==="
    printf '\n'
    return 0
}

detect_system_pcre() {
    local inc_dir="" lib_dir=""
    if command -v pkg-config >/dev/null 2>&1 && pkg-config --exists libpcre 2>/dev/null; then
        inc_dir="$(pkg-config --variable=includedir libpcre 2>/dev/null || true)"
        lib_dir="$(pkg-config --variable=libdir libpcre 2>/dev/null || true)"
        if [ -n "$inc_dir" ] && [ -f "${inc_dir}/pcre.h" ] && [ -n "$lib_dir" ] && [ -d "$lib_dir" ]; then
            printf '%s\t%s\n' "$inc_dir" "$lib_dir"
            return 0
        fi
    fi

    local prefix
    for prefix in /usr /opt/homebrew /usr/local; do
        if [ -f "${prefix}/include/pcre.h" ]; then
            local candidate_lib
            for candidate_lib in "${prefix}/lib/x86_64-linux-gnu" "${prefix}/lib/aarch64-linux-gnu" "${prefix}/lib64" "${prefix}/lib"; do
                if [ -d "$candidate_lib" ] && { [ -f "${candidate_lib}/libpcre.so" ] || [ -f "${candidate_lib}/libpcre.dylib" ] || [ -f "${candidate_lib}/libpcre.a" ]; }; then
                    printf '%s\t%s\n' "${prefix}/include" "$candidate_lib"
                    return 0
                fi
            done
        fi
    done
    return 1
}

configure_module_extras() {
    local key="$1"
    local src_path="$2"

    case "$key" in
        mrfioc2)
            local devlib2_folder devlib2_path
            devlib2_folder="$(component_folder devlib2)"
            devlib2_path="${EPICS_MODULE_DIR}/${devlib2_folder}"
            set_config_var "${src_path}/configure/RELEASE.local" "DEVLIB2" "$devlib2_path"
            ;;
        iocStats)
            set_config_var "${src_path}/configure/RELEASE.local" "MAKE_TEST_IOC_APP" "NO"
            ;;
        asyn)
            set_config_var "${src_path}/configure/RELEASE.local" "SUPPORT" "${EPICS_MODULE_DIR}"
            if [[ "${EPICS_HOST_ARCH}" == linux* ]] && linux_tirpc_needed_and_present; then
                _cyan "Enabling TIRPC for asyn on Linux..."
                set_config_var "${src_path}/configure/CONFIG_SITE.local" "TIRPC" "YES"
            fi
            ;;
        calc)
            local seq_folder seq_path seq_check
            seq_folder="$(component_folder sequencer)"
            seq_path="${EPICS_MODULE_DIR}/${seq_folder}"
            seq_check="$(component_check_file sequencer)"
            set_config_var "${src_path}/configure/RELEASE.local" "SUPPORT" "${EPICS_MODULE_DIR}"
            set_config_var "${src_path}/configure/RELEASE.local" "SSCAN" ""
            if [ "$(get_component_selection "sequencer")" = "Y" ] || [ -f "$seq_check" ]; then
                set_config_var "${src_path}/configure/RELEASE.local" "SNCSEQ" "$seq_path"
            else
                set_config_var "${src_path}/configure/RELEASE.local" "SNCSEQ" ""
            fi
            ;;
        stream)
            local asyn_folder asyn_path calc_folder calc_path pcre_info pcre_inc pcre_lib
            asyn_folder="$(component_folder asyn)"
            asyn_path="${EPICS_MODULE_DIR}/${asyn_folder}"
            calc_folder="$(component_folder calc)"
            calc_path="${EPICS_MODULE_DIR}/${calc_folder}"

            # Remove PSI internal GNUmakefile so GNU make uses the standard EPICS Makefile
            if [ -f "${src_path}/GNUmakefile" ]; then
                _cyan "Removing PSI GNUmakefile in ${src_path}..."
                rm -f "${src_path}/GNUmakefile"
            fi

            # Upstream StreamDevice 2.8.26 src/Makefile uses spaces instead of tabs on
            # stream*.dbd$(DEP) recipes, causing dbdExpand.pl failures on GNU Make 3.81 (macOS).
            if [ -f "${src_path}/src/Makefile" ]; then
                perl -i -pe 's/^[ ]+echo (stream[^.]*\.dbd:)/\techo $1/' "${src_path}/src/Makefile"
            fi

            # Disable vxi11 registrar in streamApp when asyn was built without drvVxi11 (e.g. macOS)
            if [ ! -f "${asyn_path}/dbd/drvVxi11.dbd" ] && [ -f "${src_path}/streamApp/asynRegistrars.dbd" ]; then
                _cyan "asyn was built without drvVxi11; disabling vxi11RegisterCommands in streamApp."
                perl -i -pe 's/^registrar\(vxi11RegisterCommands\)/# registrar(vxi11RegisterCommands)/' \
                    "${src_path}/streamApp/asynRegistrars.dbd"
            fi

            set_config_var "${src_path}/configure/RELEASE.local" "SUPPORT" "${EPICS_MODULE_DIR}"
            set_config_var "${src_path}/configure/RELEASE.local" "ASYN" "$asyn_path"
            set_config_var "${src_path}/configure/RELEASE.local" "CALC" "$calc_path"
            set_config_var "${src_path}/configure/RELEASE.local" "PCRE" ""
            if [[ "${EPICS_HOST_ARCH}" == linux* ]] && linux_tirpc_needed_and_present; then
                set_config_var "${src_path}/configure/CONFIG_SITE.local" "TIRPC" "YES"
            fi
            if pcre_info="$(detect_system_pcre)"; then
                pcre_inc="${pcre_info%%	*}"
                pcre_lib="${pcre_info#*	}"
                _cyan "Detected system libpcre (include: ${pcre_inc}, lib: ${pcre_lib})."
                set_config_var "${src_path}/configure/RELEASE.local" "PCRE_INCLUDE" "$pcre_inc"
                set_config_var "${src_path}/configure/RELEASE.local" "PCRE_LIB" "$pcre_lib"
            else
                _yellow "System libpcre (pcre.h) not found; building StreamDevice without PCRE regex support."
            fi
            ;;
    esac
}

install_module() {
    local key="$1"
    local archive_name folder_name download_url src_path log_file build_jobs
    archive_name="$(component_archive "$key")"
    folder_name="$(component_folder "$key")"
    download_url="$(component_url "$key")"
    src_path="${EPICS_MODULE_DIR}/${folder_name}"
    log_file="${EPICS_LOGS_DIR}/make-${key}-${NOW}.log"

    _cyan "=== Installing ${key} ==="
    download_file "$download_url" "$archive_name" "$EPICS_DOWNLOADS_DIR" || return 1

    if [ -d "$src_path" ]; then
        rm -rf "$src_path"
    fi
    extract_archive "${EPICS_DOWNLOADS_DIR}/${archive_name}" "$EPICS_MODULE_DIR" || return 1

    if [ ! -d "$src_path" ]; then
        _red "Extracted ${key} directory ${src_path} not found."
        ls -l "$EPICS_MODULE_DIR"
        return 1
    fi

    touch "${src_path}/.install_in_progress"
    rm -f "${src_path}/.install_complete"

    configure_module_extras "$key" "$src_path"
    set_config_var "${src_path}/configure/RELEASE.local" "EPICS_BASE" "${EPICS_BASE_DIR}"

    if component_parallel_safe "$key"; then
        build_jobs="$CPU_CORES"
    else
        build_jobs=1
    fi

    if ! run_make_logged "$src_path" "$log_file" "$build_jobs" "$key"; then
        return 1
    fi

    rm -f "${src_path}/.install_in_progress"
    touch "${src_path}/.install_complete"
    _green "=== ${key} installed successfully ==="
    printf '\n'
    return 0
}

linux_has_tirpc_headers() {
    if command -v pkg-config >/dev/null 2>&1 && pkg-config --exists libtirpc 2>/dev/null; then
        return 0
    fi
    if [ -f "/usr/include/tirpc/rpc/rpc.h" ]; then
        return 0
    fi
    local candidate
    for candidate in /usr/include/*/tirpc/rpc/rpc.h; do
        if [ -f "$candidate" ]; then
            return 0
        fi
    done
    return 1
}

linux_tirpc_needed_and_present() {
    if linux_has_tirpc_headers; then
        return 0
    fi
    # Older glibc (< 2.26) ships /usr/include/rpc/rpc.h directly; TIRPC=YES is not needed there.
    return 1
}

check_selected_module_deps() {
    if [ "$(get_component_selection "mrfioc2")" = "Y" ] && [ "$(get_component_selection "devlib2")" = "N" ]; then
        _cyan "mrfioc2 depends on devlib2. Auto-enabling devlib2."
        set_component_selection "devlib2" "Y"
    fi

    if [ "$(get_component_selection "stream")" = "Y" ]; then
        if [ "$(get_component_selection "asyn")" = "N" ]; then
            _cyan "stream (StreamDevice) depends on asyn. Auto-enabling asyn."
            set_component_selection "asyn" "Y"
        fi
        if [ "$(get_component_selection "calc")" = "N" ]; then
            _cyan "stream (StreamDevice) uses calc (sCalcout / stream.dbd). Auto-enabling calc."
            set_component_selection "calc" "Y"
        fi
    fi

    if [ "$(get_component_selection "sequencer")" = "Y" ]; then
        _cyan "Sequencer requires re2c. Checking..."
        check_cmd re2c
        _green "re2c found."
    fi

    if [ "$(get_component_selection "asyn")" = "Y" ] && [[ "${EPICS_HOST_ARCH}" == linux* ]]; then
        _cyan "Checking RPC/TIRPC headers for asyn on Linux..."
        if linux_has_tirpc_headers; then
            _green "TIRPC headers found (will enable TIRPC=YES)."
        elif [ -f "/usr/include/rpc/rpc.h" ]; then
            _green "System /usr/include/rpc/rpc.h found (glibc built-in RPC)."
        else
            _red "Neither TIRPC nor system RPC headers were found."
            _yellow "Please install the TIRPC development package and re-run:"
            _yellow "  - Debian/Ubuntu: sudo apt install libtirpc-dev"
            _yellow "  - RHEL/Fedora:   sudo dnf install libtirpc-devel"
            exit 1
        fi
    fi
}
#### Installers ##############

#### Selection & Environment Helpers ##############
select_epics_version() {
    if [ -n "$CLI_VERSION" ]; then
        EPICS_VERSION="${CLI_VERSION#R}"
        if [[ ! "$EPICS_VERSION" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)*(-[A-Za-z0-9._-]+)?$ ]]; then
            _red "Invalid EPICS version format: '${CLI_VERSION}'"
            exit 2
        fi
        local known=false v
        for v in "${EPICS_VERSIONS_LIST[@]}"; do
            if [ "$v" = "$EPICS_VERSION" ]; then
                known=true
                break
            fi
        done
        if [ "$known" != true ]; then
            _yellow "Note: EPICS version '${EPICS_VERSION}' is not in the default preset list (${EPICS_VERSIONS_LIST[*]})."
        fi
        return 0
    fi

    # If --base-dir was provided, try to auto-detect version from existing Base
    if [ -n "$CLI_BASE_DIR" ]; then
        if EPICS_VERSION=$(detect_base_version_from_dir "$CLI_BASE_DIR"); then
            _cyan "Detected EPICS Base version from ${CLI_BASE_DIR}: ${EPICS_VERSION}"
            return 0
        fi
        EPICS_VERSION="external"
        _yellow "Could not read CONFIG_BASE_VERSION from ${CLI_BASE_DIR}; proceeding with external Base."
        return 0
    fi

    _cyan "EPICS Version Selection:"
    local i choice=""
    for i in "${!EPICS_VERSIONS_LIST[@]}"; do
        printf '  %d) %s\n' "$((i + 1))" "${EPICS_VERSIONS_LIST[i]}"
    done

    while true; do
        prompt_read "Select EPICS version (1-${#EPICS_VERSIONS_LIST[@]}): " choice
        if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "${#EPICS_VERSIONS_LIST[@]}" ]; then
            EPICS_VERSION="${EPICS_VERSIONS_LIST[$((choice - 1))]}"
            break
        fi
        _yellow "Invalid selection. Please enter a number between 1 and ${#EPICS_VERSIONS_LIST[@]}."
    done
}

select_components() {
    local i
    for i in "${!COMPONENT_KEYS[@]}"; do
        COMPONENT_SELECTIONS[i]="N"
    done

    _cyan "=== EPICS Extensions & Modules Selection ==="

    if [ -n "$CLI_MODULES" ]; then
        if [ "$CLI_MODULES" = "all" ]; then
            for i in "${!COMPONENT_KEYS[@]}"; do
                COMPONENT_SELECTIONS[i]="Y"
            done
        elif [ "$CLI_MODULES" != "none" ]; then
            local req_mod canonical
            local -a req_list
            IFS=',' read -r -a req_list <<< "$CLI_MODULES"
            for req_mod in "${req_list[@]}"; do
                [ -n "$req_mod" ] || continue
                if ! canonical=$(normalize_component_key "$req_mod"); then
                    _red "Unknown component in --modules: '${req_mod}'"
                    _yellow "Available components: ${COMPONENT_KEYS[*]}"
                    exit 2
                fi
                set_component_selection "$canonical" "Y"
            done
        fi

        for i in "${!COMPONENT_KEYS[@]}"; do
            local key="${COMPONENT_KEYS[i]}"
            if [ "${COMPONENT_SELECTIONS[i]}" = "Y" ]; then
                if ! component_supported_on_host "$key"; then
                    _yellow "Warning: ${key} is not supported on macOS (${EPICS_HOST_ARCH}) and will NOT be installed."
                    COMPONENT_SELECTIONS[i]="N"
                    SUMMARY_UNSUPPORTED+=("$key")
                    _yellow "  [!] ${key} (unsupported on macOS)"
                else
                    _cyan "  [+] ${key}"
                fi
            else
                _yellow "  [-] ${key}"
            fi
        done
        return 0
    fi

    local key desc yn_choice=""
    for i in "${!COMPONENT_KEYS[@]}"; do
        key="${COMPONENT_KEYS[i]}"
        desc="$(component_desc "$key")"
        while true; do
            prompt_read "Install ${desc}? (Y/N): " yn_choice
            yn_choice=$(printf '%s' "$yn_choice" | tr '[:lower:]' '[:upper:]')
            if [ "$yn_choice" = "Y" ] || [ "$yn_choice" = "N" ]; then
                if [ "$yn_choice" = "Y" ] && ! component_supported_on_host "$key"; then
                    _yellow "Warning: ${key} is not supported on macOS (${EPICS_HOST_ARCH}) and will NOT be installed."
                    COMPONENT_SELECTIONS[i]="N"
                    SUMMARY_UNSUPPORTED+=("$key")
                else
                    COMPONENT_SELECTIONS[i]="$yn_choice"
                    if [ "$yn_choice" = "Y" ]; then
                        _cyan "${key} will be installed."
                    else
                        _yellow "${key} will NOT be installed."
                    fi
                fi
                break
            fi
            _red "Invalid input. Please enter Y or N."
        done
    done
}

detect_env_target_file() {
    if [ -d "${HOME}/.config/common" ]; then
        echo "${HOME}/.config/common/local.sh"
        return 0
    fi
    case "${SHELL:-}" in
        */zsh) echo "${HOME}/.zshrc" ;;
        *)     echo "${HOME}/.bashrc" ;;
    esac
}

update_env_block() {
    local target_file="$1"
    local begin_marker="# >>> epics-install >>>"
    local end_marker="# <<< epics-install <<<"
    local tmp_file="${target_file}.tmp.$$"

    if [ -f "$target_file" ]; then
        awk -v b="$begin_marker" -v e="$end_marker" '
            $0 == b { skip = 1; next }
            $0 == e { skip = 0; next }
            !skip { print }
        ' "$target_file" > "$tmp_file"
    else
        : > "$tmp_file"
    fi

    {
        printf '\n%s\n' "$begin_marker"
        if [ "${EPICS_VERSION}" != "external" ]; then
            printf 'export EPICS_VERSION="R%s"\n' "${EPICS_VERSION}"
        fi
        printf 'export EPICS_BASE="%s"\n' "${EPICS_BASE_DIR}"
        printf 'export EPICS_EXTENSIONS="%s"\n' "${EPICS_EXTENSIONS_DIR}"
        printf 'export EPICS_HOST_ARCH="%s"\n' "${EPICS_HOST_ARCH}"
        printf 'export EPICS_IOCSH_HISTFILE=""\n'
        printf 'alias cdb="cd '\''%s'\''"\n' "${EPICS_BASE_DIR}"
        printf 'alias cdm="cd '\''%s'\''"\n' "${EPICS_MODULE_DIR}"
        printf 'alias cdi="cd '\''%s'\''"\n' "${EPICS_IOC_DIR}"
        # shellcheck disable=SC2016
        printf 'export PATH="%s/bin/%s:%s/bin/%s:${PATH}"\n' \
            "${EPICS_EXTENSIONS_DIR}" "${EPICS_HOST_ARCH}" \
            "${EPICS_BASE_DIR}" "${EPICS_HOST_ARCH}"
        printf '%s\n' "$end_marker"
    } >> "$tmp_file"

    mv -f "$tmp_file" "$target_file"
}

apply_env_setup() {
    if [ "$SETUP_ENV" != true ]; then
        return 0
    fi

    local env_target_file
    env_target_file="$(detect_env_target_file)"

    if [ -f "${HOME}/.config/common/epics.sh" ]; then
        _cyan "Note: ~/.config/common/epics.sh is also available for dynamic EPICS version switching."
    fi

    update_env_block "$env_target_file"
    _green "Updated EPICS environment block in ${env_target_file}."
}

print_summary() {
    _magenta "==============================================="
    _cyan "=== EPICS Installation Summary ==="
    _cyan "EPICS Version:    ${EPICS_VERSION}"
    _cyan "EPICS Base:       ${EPICS_BASE_DIR}"
    _cyan "EPICS Top:        ${EPICS_TOP_DIR}"
    _cyan "Logs Directory:   ${EPICS_LOGS_DIR}"
    if [ "${#SUMMARY_INSTALLED[@]}" -gt 0 ]; then
        _green "Installed:        ${SUMMARY_INSTALLED[*]}"
    fi
    if [ "${#SUMMARY_SKIPPED[@]}" -gt 0 ]; then
        _yellow "Already present:  ${SUMMARY_SKIPPED[*]}"
    fi
    if [ "${#SUMMARY_UNSUPPORTED[@]}" -gt 0 ]; then
        _yellow "Unsupported:      ${SUMMARY_UNSUPPORTED[*]}"
    fi
    if [ "${#SUMMARY_FAILED[@]}" -gt 0 ]; then
        _red "Failed:           ${SUMMARY_FAILED[*]}"
    fi
    _magenta "==============================================="
    printf '\n'
}
#### Selection & Environment Helpers ##############

#### Main Orchestration ##############
install_epics() {
    CPU_CORES="$(get_cpu_cores)"
    NOW="$(date '+%Y%m%d_%H%M%S')"

    _cyan "Checking prerequisite tools..."
    check_cmd make
    check_cmd tar
    check_cmd tee
    check_cmd perl
    check_compilers
    check_downloader
    _green "All prerequisite tools found (parallel jobs: ${CPU_CORES})."

    select_epics_version
    set_epics_host_arch

    # Resolve directory layout
    if [ -n "$CLI_BASE_DIR" ]; then
        EPICS_BASE_DIR="$CLI_BASE_DIR"
        SKIP_BASE=true
        if [ "$ROOT_EXPLICIT" = true ]; then
            if [ -n "$CLI_VERSION" ]; then
                EPICS_TOP_DIR="${EPICS_ROOT_DIR}/epics/R${EPICS_VERSION}"
            else
                EPICS_TOP_DIR="${EPICS_ROOT_DIR}/epics"
            fi
            EPICS_DOWNLOADS_DIR="${EPICS_ROOT_DIR}/epics/downloads"
        else
            EPICS_TOP_DIR="$(dirname "$EPICS_BASE_DIR")"
            EPICS_DOWNLOADS_DIR="${EPICS_TOP_DIR}/downloads"
        fi
    else
        EPICS_TOP_DIR="${EPICS_ROOT_DIR}/epics/R${EPICS_VERSION}"
        EPICS_DOWNLOADS_DIR="${EPICS_ROOT_DIR}/epics/downloads"
        EPICS_BASE_DIR="${EPICS_TOP_DIR}/base"
    fi

    EPICS_MODULE_DIR="${EPICS_TOP_DIR}/modules"
    EPICS_IOC_DIR="${EPICS_TOP_DIR}/ioc"
    EPICS_EXTENSIONS_DIR="${EPICS_TOP_DIR}/extensions"
    EPICS_LOGS_DIR="${EPICS_TOP_DIR}/logs"

    _magenta "==============================================="
    _cyan "EPICS Version:    ${EPICS_VERSION}"
    _cyan "EPICS TOP:        ${EPICS_TOP_DIR}"
    _cyan "EPICS Base:       ${EPICS_BASE_DIR} (skip-base: ${SKIP_BASE})"
    _cyan "EPICS Modules:    ${EPICS_MODULE_DIR}"
    _cyan "EPICS Extensions: ${EPICS_EXTENSIONS_DIR}"
    _cyan "EPICS IOC:        ${EPICS_IOC_DIR}"
    _cyan "Downloads:        ${EPICS_DOWNLOADS_DIR}"
    _cyan "Logs:             ${EPICS_LOGS_DIR}"
    _magenta "==============================================="
    printf '\n'

    # Validate --skip-base early before creating directories or asking questions
    local base_check_file="${EPICS_BASE_DIR}/bin/${EPICS_HOST_ARCH}/softIoc"
    if [ "$SKIP_BASE" = true ]; then
        if [ ! -d "$EPICS_BASE_DIR" ] || [ ! -f "$base_check_file" ]; then
            _red "Error: --skip-base/--base-dir was specified, but no valid EPICS Base was found."
            _red "Expected executable: ${base_check_file}"
            exit 1
        fi
        _green "Using existing EPICS Base at ${EPICS_BASE_DIR}."
        SUMMARY_SKIPPED+=("base")
    fi

    select_components
    check_selected_module_deps

    if [ "$BUILD_IN_RAM" = true ]; then
        setup_ram_build
    fi

    mkdir -p "$EPICS_TOP_DIR" "$EPICS_MODULE_DIR" "$EPICS_IOC_DIR" "$EPICS_DOWNLOADS_DIR" "$EPICS_LOGS_DIR"

    # --- Step 1: EPICS Base ---
    if [ "$SKIP_BASE" != true ]; then
        if is_component_installed "EPICS Base" "$EPICS_BASE_DIR" "$base_check_file"; then
            SUMMARY_SKIPPED+=("base")
        else
            if install_base; then
                SUMMARY_INSTALLED+=("base")
            else
                SUMMARY_FAILED+=("base")
                print_summary
                exit 1
            fi
        fi
    fi

    # --- Step 2: Selected Extensions & Modules ---
    _cyan "=== Installing Selected Extensions & Modules ==="
    printf '\n'

    local key check_file install_dir
    for key in "${COMPONENT_KEYS[@]}"; do
        if [ "$(get_component_selection "$key")" != "Y" ]; then
            continue
        fi

        check_file="$(component_check_file "$key")"
        if [ "$key" = "procServ" ]; then
            install_dir="$EPICS_EXTENSIONS_DIR"
        else
            install_dir="${EPICS_MODULE_DIR}/$(component_folder "$key")"
        fi

        if is_component_installed "$key" "$install_dir" "$check_file"; then
            SUMMARY_SKIPPED+=("$key")
            continue
        fi

        local rc=0
        if [ "$key" = "procServ" ]; then
            install_procserv || rc=$?
        else
            install_module "$key" || rc=$?
        fi

        if [ "$rc" -eq 0 ]; then
            SUMMARY_INSTALLED+=("$key")
        else
            SUMMARY_FAILED+=("$key")
            if [ "$KEEP_GOING" != true ]; then
                print_summary
                exit 1
            fi
            _yellow "Continuing with remaining components (--keep-going)..."
        fi
    done

    if [ "$BUILD_IN_RAM" = true ] && [ -n "$RAM_BUILD_DIR" ]; then
        finalize_ram_build
    fi

    print_summary

    if [ "${#SUMMARY_FAILED[@]}" -gt 0 ]; then
        exit 1
    fi

    apply_env_setup
}
#### Main Orchestration ##############

#### CLI Interface ##############
list_supported() {
    _cyan "Supported EPICS Base versions:"
    local v
    for v in "${EPICS_VERSIONS_LIST[@]}"; do
        printf '  %s\n' "$v"
    done
    _cyan "Supported optional extensions & modules:"
    local key
    for key in "${COMPONENT_KEYS[@]}"; do
        printf '  %-12s %s\n' "$key" "$(component_desc "$key")"
    done
}

show_help() {
    local exit_code="${1:-1}"
    cat <<EOF
Usage: $0 [options]

Target & Version:
  -i, --interactive         Prompt interactively for root path, version, and components [default: false]
  --root <dir>              Target root directory [default: ${EPICS_ROOT_DIR_DEFAULT}]
  --version <ver>           EPICS Base version, e.g. 7.0.11 or R7.0.11 [default: interactive prompt]
  --skip-base               Skip EPICS Base install; require existing Base at target path [default: false]
  --base-dir <dir>          Use an existing EPICS Base at <dir> (implies --skip-base) [default: <root>/epics/R<ver>/base]

Components:
  --modules <list|all|none> Comma-separated extensions/modules to install [default: interactive prompt]
                            Available: ${COMPONENT_KEYS[*]}
                            Dependencies auto-enabled: mrfioc2 -> devlib2; stream -> asyn, calc
  --procserv-local-only     Disable procServ --enable-access-from-anywhere [default: false (remote access enabled)]

Build Options:
  --jobs <N>                Number of parallel make jobs [default: auto (CPU cores - 2, min 1)]
  --force                   Force rebuild of selected components even if already installed [default: false]
  --keep-going              Continue installing remaining components if one fails [default: false]
  --ram                     Build in RAM (/dev/shm) and sync atomically to disk [default: false]
  --yes                     Auto-confirm warnings, e.g. low /dev/shm space [default: false]

Environment & Info:
  --setup-env               Write/update EPICS ENV block in shell rc (~/.config/common/local.sh, ~/.zshrc, or ~/.bashrc)
                            [default: false (do not modify shell rc)]
  --list                    List supported EPICS Base versions and components
  -h, --help                Display this help message

Examples:
  # Interactive installation (prompts for target path, version, and components)
  $0 --interactive

  # Install Base 7.0.11 + StreamDevice (auto-installs asyn & calc) + procServ
  $0 --root "\$HOME" --version 7.0.11 --modules procServ,stream

  # Install only StreamDevice onto an existing EPICS Base in standard layout
  $0 --root "\$HOME" --version 7.0.11 --skip-base --modules stream

  # Install only procServ (local-only) onto an external EPICS Base
  $0 --base-dir /opt/epics/R7.0.11/base --modules procServ --procserv-local-only

  # Clean build in RAM (SD-card friendly) and update shell ENV block
  $0 --root "\$HOME" --version 7.0.11 --modules all --ram --setup-env
EOF
    exit "$exit_code"
}

main() {
    if [ "$#" -eq 0 ]; then
        show_help 1
    fi

    EPICS_ROOT_DIR="${EPICS_ROOT_DIR_DEFAULT}"
    while [ "$#" -gt 0 ]; do
        case "$1" in
            -i|--interactive)
                INTERACTIVE_MODE=true
                shift
                ;;
            --root)
                [ "$#" -ge 2 ] || { _red "--root requires a directory argument."; exit 2; }
                EPICS_ROOT_DIR="$2"
                ROOT_EXPLICIT=true
                shift 2
                ;;
            --version)
                [ "$#" -ge 2 ] || { _red "--version requires a version argument."; exit 2; }
                CLI_VERSION="${2#R}"
                shift 2
                ;;
            --modules)
                [ "$#" -ge 2 ] || { _red "--modules requires a component list (or all/none)."; exit 2; }
                CLI_MODULES="$2"
                shift 2
                ;;
            --skip-base)
                SKIP_BASE=true
                shift
                ;;
            --base-dir)
                [ "$#" -ge 2 ] || { _red "--base-dir requires a directory argument."; exit 2; }
                CLI_BASE_DIR="$2"
                SKIP_BASE=true
                shift 2
                ;;
            --force)
                FORCE_REBUILD=true
                shift
                ;;
            --jobs)
                [ "$#" -ge 2 ] || { _red "--jobs requires a positive integer."; exit 2; }
                if [[ ! "$2" =~ ^[1-9][0-9]*$ ]]; then
                    _red "Invalid --jobs value: '$2' (expected positive integer)."
                    exit 2
                fi
                CLI_JOBS="$2"
                shift 2
                ;;
            --keep-going)
                KEEP_GOING=true
                shift
                ;;
            --ram)
                BUILD_IN_RAM=true
                shift
                ;;
            --procserv-local-only)
                PROCSERV_REMOTE=false
                shift
                ;;
            --setup-env)
                SETUP_ENV=true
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
                show_help 0
                ;;
            *)
                _red "Invalid option: $1"
                show_help 2
                ;;
        esac
    done

    if [ "$INTERACTIVE_MODE" = true ] && [ "$ROOT_EXPLICIT" != true ] && [ -z "$CLI_BASE_DIR" ]; then
        local user_path=""
        prompt_read "Enter the target installation path [default: ${EPICS_ROOT_DIR_DEFAULT}]: " user_path true
        EPICS_ROOT_DIR="${user_path:-${EPICS_ROOT_DIR_DEFAULT}}"
    fi

    EPICS_ROOT_DIR="$(normalize_existing_dir "$EPICS_ROOT_DIR")"

    if [ -n "$CLI_BASE_DIR" ]; then
        CLI_BASE_DIR="$(normalize_existing_dir "$CLI_BASE_DIR")"
    fi

    if [ "$BUILD_IN_RAM" = true ]; then
        if [ "$SKIP_BASE" = true ]; then
            _red "Error: --ram cannot be combined with --skip-base or --base-dir."
            exit 2
        fi
        check_ram_disk
        _green "Selected installation path: ${EPICS_ROOT_DIR} (Build mode: in-RAM)"
    else
        _green "Selected installation path: ${EPICS_ROOT_DIR}"
    fi

    install_epics
}

main "${@+"$@"}"
