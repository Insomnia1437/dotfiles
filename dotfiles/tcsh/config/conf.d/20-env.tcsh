# Locale, editor, terminal colors, user bin directories, GPG, and proxy helpers.

setenv LANG en_US.UTF-8
setenv LANGUAGE en_US.UTF-8
setenv LC_CTYPE en_US.UTF-8
setenv LESS "-iMR"
setenv LESSOPEN ""

which vim >& /dev/null
if ( $status == 0 ) then
    setenv VISUAL vim
    setenv EDITOR vim
endif

if ( ! $?TERM ) then
    setenv TERM xterm-256color
endif

# Populate LS_COLORS for GNU ls and tcsh colored completion.
if ( ! $?LS_COLORS ) then
    which dircolors >& /dev/null
    if ( $status == 0 ) then
        eval `dircolors -c`
    else
        setenv LS_COLORS "di=1;36:ln=35:so=32:pi=33:ex=31:bd=34;46:cd=34;43:su=30;41:sg=30;46:tw=30;42:ow=30;43"
    endif
endif

# User-installed binaries (pip/uv/pipx and manual installs)
if ( -d "${HOME}/.local/bin" ) then
    set path = ( "${HOME}/.local/bin" $path:q )
endif
if ( -d "${HOME}/local/bin" ) then
    set path = ( "${HOME}/local/bin" $path:q )
endif

# GPG pinentry tty binding
which gpg >& /dev/null
if ( $status == 0 ) then
    tty -s >& /dev/null
    if ( $status == 0 ) then
        setenv GPG_TTY "`tty`"
    endif
endif

{%@@ if USE_PROXY == "YES" @@%}
# Proxy helpers: 'setproxy' uses default PROXY, 'setproxy host:port' overrides it.
alias setproxy \
    'set _proxy_args = ( \!* "{{@@ PROXY @@}}" ); \
    setenv http_proxy "http://${_proxy_args[1]}"; \
    setenv https_proxy "http://${_proxy_args[1]}"; \
    setenv HTTP_PROXY "http://${_proxy_args[1]}"; \
    setenv HTTPS_PROXY "http://${_proxy_args[1]}"; \
    setenv ALL_PROXY "http://${_proxy_args[1]}"; \
    setenv all_proxy "http://${_proxy_args[1]}"; \
    setenv no_proxy "{{@@ NO_PROXY @@}}"; \
    setenv NO_PROXY "{{@@ NO_PROXY @@}}"; \
    echo "Proxy on: ${_proxy_args[1]}"; \
    unset _proxy_args'

alias unsetproxy \
    'unsetenv http_proxy; unsetenv https_proxy; \
    unsetenv HTTP_PROXY; unsetenv HTTPS_PROXY; \
    unsetenv ALL_PROXY; unsetenv all_proxy; \
    unsetenv no_proxy; unsetenv NO_PROXY; \
    echo "Proxy off"'
{%@@ endif @@%}
