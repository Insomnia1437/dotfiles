export LANG="en_US.UTF-8"
export LANGUAGE="en_US.UTF-8"
export LC_CTYPE="en_US.UTF-8"
# it is meant to be used only for testing or troubleshooting purposes
# export LC_ALL="en_US.UTF-8"

if [[ -z ${TERM:-} ]]; then
    export TERM="xterm-256color"
fi
export LESS="-iMR"
# fedora enables it in /etc/profile.d/less.sh
export LESSOPEN=""
# if command -v nvim &> /dev/null; then
#   alias vi='nvim'
# else
#  alias vi='vim'
# fi
export VISUAL="vim"
export EDITOR="vim"
# for program installed by pip/uv/pipx
export PATH="${HOME}/.local/bin:${PATH}"
# for manually installed program
export PATH="${HOME}/local/bin:${PATH}"

UNAME_R="$(uname -r)"
export UNAME_R

# Ensure LS_COLORS is populated for GNU ls and Zsh completion list-colors.
if [[ -z "${LS_COLORS:-}" ]]; then
    if command -v dircolors >/dev/null 2>&1; then
        eval "$(dircolors -b)"
    else
        export LS_COLORS="di=1;36:ln=35:so=32:pi=33:ex=31:bd=34;46:cd=34;43:su=30;41:sg=30;46:tw=30;42:ow=30;43"
    fi
fi

# GPG pinentry tty binding (macOS, Linux, and WSL)
if command -v gpg >/dev/null 2>&1 && tty -s 2>/dev/null; then
    GPG_TTY="$(tty)"
    export GPG_TTY
fi

# Dynamic EPICS switcher: 'epics' lists installed ~/epics/R* versions;
# 'epics 7.0.11' or 'epics R7.0.11 [/custom/root]' activates a version.
epics() {
    local root="${2:-${HOME}}"
    if [[ $# -eq 0 || "$1" == "-l" || "$1" == "--list" || "$1" == "list" ]]; then
        local dir ver found=0
        for dir in "${root}/epics"/R*; do
            if [[ -d "$dir" ]]; then
                ver="${dir##*/}"
                if [[ "$ver" == "${EPICS_VERSION:-}" ]]; then
                    printf '* %s (%s)\n' "$ver" "$dir"
                else
                    printf '  %s (%s)\n' "$ver" "$dir"
                fi
                found=1
            fi
        done
        if [[ "$found" -eq 0 ]]; then
            echo "No EPICS installations found under ${root}/epics"
        fi
        return 0
    fi
    # shellcheck disable=SC1090
    source "${HOME}/.config/common/epics.sh" "$1" "$root"
}

alias epics314128="source ~/.config/common/epics.sh R3.14.12.8"
# alias epics314121="source ~/.config/common/epics.sh R3.14.12.1"
alias epics3155="source ~/.config/common/epics.sh R3.15.5"
alias epics3159="source ~/.config/common/epics.sh R3.15.9"

# alias epics707="source ~/.config/common/epics.sh R7.0.7"
alias epics708="source ~/.config/common/epics.sh R7.0.8"
alias epics709="source ~/.config/common/epics.sh R7.0.9"
alias epics7010="source ~/.config/common/epics.sh R7.0.10"
alias epics7011="source ~/.config/common/epics.sh R7.0.11"
