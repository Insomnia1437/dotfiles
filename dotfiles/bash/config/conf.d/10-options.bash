# Core Bash history, shopt, and terminal options (compatible with Bash 3.2+).

export HISTFILE="${HOME}/.bash_history"
export HISTSIZE=100000
export HISTFILESIZE=100000
export HISTCONTROL=ignoreboth:erasedups
export HISTTIMEFORMAT="%F %T "
shopt -s histappend

# Safely append to PROMPT_COMMAND across Bash 3.2/4.x (string) and 5.1+ (array).
_bash_append_prompt_command() {
    local cmd="$1"
    if declare -p PROMPT_COMMAND 2>/dev/null | grep -q 'declare -a'; then
        PROMPT_COMMAND+=("$cmd")
    elif [ -n "${PROMPT_COMMAND:-}" ]; then
        PROMPT_COMMAND="${PROMPT_COMMAND%; }; ${cmd}"
    else
        PROMPT_COMMAND="$cmd"
    fi
}
_bash_append_prompt_command "history -a"
unset -f _bash_append_prompt_command

# Interactive shell options
shopt -s checkwinsize
shopt -s cmdhist
shopt -s cdspell
if (( BASH_VERSINFO[0] >= 4 )); then
    shopt -s globstar
    shopt -s dirspell
fi

# Disable terminal XON/XOFF flow control so Ctrl-S works for forward history search.
if [ -t 0 ]; then
    stty -ixon 2>/dev/null || true
fi
