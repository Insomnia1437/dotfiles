# External Zsh interactive plugins (loaded last).
# Supports ~/.local/share/zsh/plugins/ (installed by Dotdrop) and falls back to
# Homebrew / system package paths when available.

autoload -Uz is-at-least
if ! is-at-least 4.3.11; then
    return
fi

_zsh_source_first() {
    local candidate
    for candidate in "$@"; do
        if [[ -r "$candidate" ]]; then
            source "$candidate"
            return 0
        fi
    done
    return 1
}

# 1. zsh-autosuggestions
ZSH_AUTOSUGGEST_STRATEGY=(history)
_zsh_source_first \
    "${ZSH_DATA_DIR}/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh" \
    "${HOMEBREW_PREFIX:-/opt/homebrew}/share/zsh-autosuggestions/zsh-autosuggestions.zsh" \
    "/usr/local/share/zsh-autosuggestions/zsh-autosuggestions.zsh" \
    "/usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh" \
    "/usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"

# 2. Catppuccin Latte syntax-highlighting palette (must load before plugin)
if [[ -r "${ZSH_CONFIG_DIR}/themes/catppuccin_latte-zsh-syntax-highlighting.zsh" ]]; then
    source "${ZSH_CONFIG_DIR}/themes/catppuccin_latte-zsh-syntax-highlighting.zsh"
fi

# 3. zsh-syntax-highlighting (must be sourced last in .zshrc)
_zsh_source_first \
    "${ZSH_DATA_DIR}/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" \
    "${HOMEBREW_PREFIX:-/opt/homebrew}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" \
    "/usr/local/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" \
    "/usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" \
    "/usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

unset -f _zsh_source_first
