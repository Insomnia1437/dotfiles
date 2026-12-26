# Two-line prompt matching Zsh and tcsh (Catppuccin Latte friendly).
_b_reset="\[\033[0m\]"
_b_blue="\[\033[1;34m\]"
_b_magenta="\[\033[0;35m\]"
_b_green="\[\033[1;32m\]"
_b_yellow="\[\033[1;33m\]"

PS1="${_b_blue}\u${_b_magenta} @ ${_b_green}\h ${_b_reset}in ${_b_yellow}\w ${_b_reset}[\A]\n${_b_yellow}\$ ${_b_reset}"

unset _b_reset _b_blue _b_magenta _b_green _b_yellow
