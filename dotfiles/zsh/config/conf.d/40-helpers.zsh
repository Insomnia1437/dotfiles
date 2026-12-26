# Zsh-specific helpers.
# Shared Bash/Zsh helpers (man, extract, git aliases) live in ~/.config/common/helpers.sh.

# Directory frecency jumper (~/.z compatible with rupa/z and OMZ z).
if [[ -r "${ZSH_CONFIG_DIR}/vendor/z.sh" ]]; then
    source "${ZSH_CONFIG_DIR}/vendor/z.sh"
fi
