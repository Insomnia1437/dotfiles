# change EPICS
# match EPICS version
if [[ -n $2 ]]; then
    EPICS_ROOT=$2
else
    EPICS_ROOT=${HOME}
fi
old_epics_version="${EPICS_VERSION:-}"
if [[ -n "$old_epics_version" ]]; then
    old_path1="${EPICS_BASE:+${EPICS_BASE}/bin/${EPICS_HOST_ARCH}}"
    old_path1="${old_path1:-${EPICS_ROOT}/epics/${old_epics_version}/base/bin/${EPICS_HOST_ARCH}}"
    old_path2="${EPICS_EXTENSIONS:+${EPICS_EXTENSIONS}/bin/${EPICS_HOST_ARCH}}"
    old_path2="${old_path2:-${EPICS_ROOT}/epics/${old_epics_version}/extensions/bin/${EPICS_HOST_ARCH}}"
    new_PATH=""
    rest_PATH="${PATH}:"
    while [[ -n "$rest_PATH" ]]; do
        entry="${rest_PATH%%:*}"
        rest_PATH="${rest_PATH#*:}"
        if [[ "$entry" != "$old_path1" && "$entry" != "$old_path2" && -n "$entry" ]]; then
            new_PATH="${new_PATH:+${new_PATH}:}${entry}"
        fi
    done
    PATH="$new_PATH"
    export PATH
    # keep the environment clean
    unset old_path1 old_path2 new_PATH rest_PATH entry
fi
unset old_epics_version

_req_epics="${1:-}"
if [[ "$_req_epics" == 3* || "$_req_epics" == 7* ]]; then
    _req_epics="R${_req_epics}"
fi

if [[ "$_req_epics" == R3* || "$_req_epics" == R7* ]]; then
    EPICS_VERSION="$_req_epics"
    echo "Use EPICS ${EPICS_VERSION}"
else
    # EPICS_VERSION="R3.14.12.8"
    EPICS_VERSION="R7.0.8"
fi
unset _req_epics

_EPICS_ORIG_HOST_ARCH="${_EPICS_ORIG_HOST_ARCH:-$EPICS_HOST_ARCH}"
if [[ ${EPICS_VERSION} == R3.15* ]] && [[ ${_EPICS_ORIG_HOST_ARCH} == "linux-aarch64" ]]; then
    echo "Warning: EPICS 3.15 does not support linux-aarch64 host arch."
    echo "Changing EPICS_HOST_ARCH to linux-arm."
    export EPICS_HOST_ARCH="linux-arm"
elif [[ -n "${_EPICS_ORIG_HOST_ARCH}" ]]; then
    export EPICS_HOST_ARCH="${_EPICS_ORIG_HOST_ARCH}"
fi

export  EPICS_VERSION="${EPICS_VERSION}"
export  EPICS_BASE="${EPICS_ROOT}/epics/${EPICS_VERSION}/base"
export  EPICS_EXTENSIONS="${EPICS_ROOT}/epics/${EPICS_VERSION}/extensions"
export  EPICS_CA_MAX_ARRAY_BYTES="10000000"
export  PATH="${EPICS_BASE}/bin/${EPICS_HOST_ARCH}:${PATH}"
export  PATH="${EPICS_EXTENSIONS}/bin/${EPICS_HOST_ARCH}:${PATH}"

#export  LD_LIBRARY_PATH="${EPICS_BASE}/lib/${EPICS_HOST_ARCH}:${LD_LIBRARY_PATH}"

alias cdb="cd ${EPICS_BASE}"
alias cde="cd ${EPICS_EXTENSIONS}"
alias cdi="cd ${EPICS_ROOT}/epics/${EPICS_VERSION}/ioc"
alias cdm="cd ${EPICS_ROOT}/epics/${EPICS_VERSION}/modules"
alias cded="cd ${EPICS_ROOT}/epics/downloads"

# disable epics iocsh history (epics version>=7.0.8)
export EPICS_IOCSH_HISTFILE=""
# export EPICS_CA_AUTO_ADDR_LIST=NO
# export EPICS_PVA_AUTO_ADDR_LIST=NO
# export EPICS_CA_ADDR_LIST='172.19.64.78'
# export EPICS_PVA_ADDR_LIST='172.19.64.78'
