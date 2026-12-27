# Interactive ZLE key bindings (Emacs mode).

# Explicitly select emacs mode so EDITOR=vim does not switch Zsh into vi-mode.
bindkey -e

# Match previous Oh My Zsh (lib/completion.zsh) and Bash Readline word boundaries:
# treat punctuation like '-', '/', '.', '_' as word separators for Ctrl+Left/Right and Ctrl-W.
WORDCHARS=''

# Prefix-aware history search with Up/Down arrows
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search

bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search
if [[ -n "${terminfo[kcuu1]:-}" ]]; then
    bindkey "${terminfo[kcuu1]}" up-line-or-beginning-search
fi
if [[ -n "${terminfo[kcud1]:-}" ]]; then
    bindkey "${terminfo[kcud1]}" down-line-or-beginning-search
fi

# Home / End / Delete / Ctrl+Left / Ctrl+Right / Shift+Tab
bindkey '^[[H' beginning-of-line
bindkey '^[[1~' beginning-of-line
bindkey '^[OH' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[[4~' end-of-line
bindkey '^[OF' end-of-line
bindkey '^[[3~' delete-char
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word
bindkey '^[[Z' reverse-menu-complete
if [[ -n "${terminfo[khome]:-}" ]]; then
    bindkey "${terminfo[khome]}" beginning-of-line
fi
if [[ -n "${terminfo[kend]:-}" ]]; then
    bindkey "${terminfo[kend]}" end-of-line
fi
if [[ -n "${terminfo[kdch1]:-}" ]]; then
    bindkey "${terminfo[kdch1]}" delete-char
fi
if [[ -n "${terminfo[kcbt]:-}" ]]; then
    bindkey "${terminfo[kcbt]}" reverse-menu-complete
fi

# Ctrl-W stops at '/' so path components can be deleted one segment at a time.
my-backward-delete-word() {
    local WORDCHARS=${WORDCHARS/\//}
    zle backward-delete-word
}
zle -N my-backward-delete-word
bindkey '^W' my-backward-delete-word

# Alt-L / Alt-U case conversion
bindkey '^[L' down-case-word
bindkey '^[l' down-case-word
bindkey '^[U' up-case-word
bindkey '^[u' up-case-word

# Double-ESC toggles a leading 'sudo ' on the current or previous command.
_zsh_sudo_command_line() {
    [[ -z $BUFFER ]] && LBUFFER="$(fc -ln -1)"
    if [[ $BUFFER == sudo\ * ]]; then
        LBUFFER="${LBUFFER#sudo }"
    elif [[ $BUFFER == $EDITOR\ * ]]; then
        LBUFFER="${LBUFFER#$EDITOR }"
        LBUFFER="sudoedit $LBUFFER"
    elif [[ $BUFFER == sudoedit\ * ]]; then
        LBUFFER="${LBUFFER#sudoedit }"
        LBUFFER="$EDITOR $LBUFFER"
    else
        LBUFFER="sudo $LBUFFER"
    fi
}
zle -N _zsh_sudo_command_line
bindkey '^[^[' _zsh_sudo_command_line
