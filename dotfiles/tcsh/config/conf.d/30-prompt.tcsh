# Two-line prompt matching Bash and Zsh (Catppuccin Latte friendly).
# Uses terminal default foreground instead of white so text stays readable on light themes.

set _c_blue    = "%{\033[1;34m%}"
set _c_magenta = "%{\033[0;35m%}"
set _c_green   = "%{\033[1;32m%}"
set _c_yellow  = "%{\033[1;33m%}"
set _c_reset   = "%{\033[0m%}"

set prompt = "${_c_blue}%n${_c_magenta} @ ${_c_green}%m${_c_reset} in ${_c_yellow}%~${_c_reset} [%T]\n${_c_yellow}%#${_c_reset} "
set prompt2 = "%R?"
set prompt3 = "CORRECT> %B%R%b (y|n|e)?"

unset _c_blue _c_magenta _c_green _c_yellow _c_reset
