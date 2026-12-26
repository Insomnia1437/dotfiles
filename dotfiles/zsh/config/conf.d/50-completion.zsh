# Zsh completion system with hostname-independent zcompdump caching.

# Register user, Homebrew, and optional zsh-completions directories before compinit.
_zsh_comp_dirs=(
    "${ZSH_CONFIG_DIR}/completions"
    "${ZSH_DATA_DIR}/plugins/zsh-completions/src"
)
if [[ -n "${HOMEBREW_PREFIX:-}" ]]; then
    _zsh_comp_dirs+=("${HOMEBREW_PREFIX}/share/zsh/site-functions")
fi

typeset -U fpath
for _zsh_cdir in "${_zsh_comp_dirs[@]}"; do
    if [[ -d "$_zsh_cdir" ]]; then
        fpath=("$_zsh_cdir" $fpath)
    fi
done
unset _zsh_cdir

# Key zcompdump by OS/platform group + CPU architecture + Zsh version rather than
# $HOST so DHCP/Bonjour hostname changes or shared NFS hosts keep hitting cache.
ZSH_COMPDUMP_DIR="${ZSH_CACHE_DIR}/compdump"
mkdir -p "${ZSH_COMPDUMP_DIR}" "${ZSH_CACHE_DIR}/zcompcache"

_zsh_comp_os="${DOTFILES_PLATFORM_GROUP:-}"
if [[ -z "$_zsh_comp_os" || "$_zsh_comp_os" == "unknown" ]]; then
    _zsh_comp_os="${OSTYPE:-unknown}"
fi
_zsh_comp_os="${_zsh_comp_os//[^a-zA-Z0-9._-]/_}"
ZSH_COMPDUMP="${ZSH_COMPDUMP_DIR}/zcompdump-${_zsh_comp_os}-${CPUTYPE:-unknown}-${ZSH_VERSION}"
unset _zsh_comp_os

autoload -Uz compinit

_zsh_compdump_is_fresh() {
    [[ -s "$ZSH_COMPDUMP" ]] || return 1
    zmodload -F zsh/stat b:zstat 2>/dev/null || return 1
    zmodload zsh/datetime 2>/dev/null || return 1

    local -a dump_st dir_st
    local cdir
    zstat -A dump_st +mtime -- "$ZSH_COMPDUMP" 2>/dev/null || return 1

    # Refresh automatically once every 24 hours.
    (( EPOCHSECONDS - dump_st[1] < 86400 )) || return 1

    # Also refresh immediately if any managed completion directory changed.
    for cdir in "${_zsh_comp_dirs[@]}"; do
        if [[ -d "$cdir" ]]; then
            zstat -A dir_st +mtime -- "$cdir" 2>/dev/null || continue
            (( dir_st[1] <= dump_st[1] )) || return 1
        fi
    done
    return 0
}

_zsh_compile_compdump() {
    if [[ -s "$ZSH_COMPDUMP" ]] && { [[ ! -s "${ZSH_COMPDUMP}.zwc" ]] || [[ "$ZSH_COMPDUMP" -nt "${ZSH_COMPDUMP}.zwc" ]]; }; then
        zcompile "$ZSH_COMPDUMP" 2>/dev/null || true
    fi
}

if _zsh_compdump_is_fresh; then
    # Fast path: reuse cached dump without rescanning fpath or running compaudit.
    compinit -C -d "$ZSH_COMPDUMP"
else
    # Full rebuild: ignore insecure shared/NFS/Homebrew dirs without prompting.
    compinit -i -d "$ZSH_COMPDUMP"
    _zsh_compile_compdump
fi

zsh-rebuild-compdump() {
    rm -f -- "$ZSH_COMPDUMP" "${ZSH_COMPDUMP}.zwc"
    compinit -i -d "$ZSH_COMPDUMP"
    _zsh_compile_compdump
    echo "Rebuilt completion cache: $ZSH_COMPDUMP"
}

unset _zsh_comp_dirs

# Completion behavior & styling (replaces OMZ lib/completion.zsh)
zmodload -i zsh/complist 2>/dev/null || true

setopt ALWAYS_TO_END
setopt AUTO_MENU
setopt COMPLETE_IN_WORD
unsetopt MENU_COMPLETE
unsetopt FLOW_CONTROL

zstyle ':completion:*' menu select
# Case- and hyphen/underscore-insensitive completion
zstyle ':completion:*' matcher-list \
    'm:{[:lower:][:upper:]-_}={[:upper:][:lower:]_-}' \
    'r:|=*' \
    'l:|=* r:|=*'
zstyle ':completion:*' special-dirs true
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "${ZSH_CACHE_DIR}/zcompcache"
zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#) ([0-9a-z-]#)*=01;34=0=01'
