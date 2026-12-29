# Linac-wide tcsh settings shared across hosts and Linux releases.
# Loaded first so personal prompt, env, and aliases override site defaults.
{%@@ if SITE == "linac" @@%}
if ( -r /usr/users/skelton/cmd/cshrc ) then
    source /usr/users/skelton/cmd/cshrc
endif

if ( "$OSTYPE" =~ linux* ) then
    if ( -x /cont/VxWorks/vw69/wrenv.sh ) then
        eval `/cont/VxWorks/vw69/wrenv.sh -p vxworks-6.9 -o print_env -f csh`
        set path = ( /usr/bin $path:q )
    else if ( -d /cont/VxWorks/vw69 && ! $?WIND_HOME ) then
        setenv WIND_HOME "/cont/VxWorks/vw69"
    endif
endif

# Prefer system /usr/bin/tmux when > 3.1; use RHEL-5-compatible awk version check.
set use_pkg_tmux = 1
if ( -x /usr/bin/tmux ) then
    set tmux_ver = ( `/usr/bin/tmux -V | awk '{print $2}'` )
    if ( $#tmux_ver > 0 ) then
        printf '%s\n' "$tmux_ver[1]" | awk '{ sub(/^[^0-9]*/, "", $0); n = split($0, a, "."); maj = a[1] + 0; min_str = (n >= 2 ? a[2] : "0"); min = min_str + 0; suf = min_str; sub(/^[0-9]+/, "", suf); if (maj > 3 || (maj == 3 && (min > 1 || (min == 1 && suf != "")))) exit 0; exit 1 }'
        if ( $status == 0 ) then
            set use_pkg_tmux = 0
        endif
    endif
    unset tmux_ver
endif

if ( -d "${HOME}/.cargo/bin" ) then
    set path = ( "${HOME}/.cargo/bin" $path:q )
endif

if ( -d /usr/new/pkg/node/11.7.0_c6_x64/bin ) then
    set path = ( /usr/new/pkg/node/11.7.0_c6_x64/bin $path:q )
endif

if ( $use_pkg_tmux && -d /usr/new/pkg/tmux/3.1b_x64/bin ) then
    set path = ( /usr/new/pkg/tmux/3.1b_x64/bin $path:q )
endif

if ( -x /usr/new/pkg/git/2.49.0_x64/bin/git ) then
    set path = ( /usr/new/pkg/git/2.49.0_x64/bin $path:q )
endif

if ( $use_pkg_tmux && -d /usr/new/pkg/libevent/2.1.12_x64/lib ) then
    if ( $?LD_LIBRARY_PATH ) then
        setenv LD_LIBRARY_PATH "/usr/new/pkg/libevent/2.1.12_x64/lib:${LD_LIBRARY_PATH}"
    else
        setenv LD_LIBRARY_PATH "/usr/new/pkg/libevent/2.1.12_x64/lib"
    endif
endif
unset use_pkg_tmux

if ( -x /usr/new/pkg/SAD/bin/gs ) then
    alias sad /usr/new/pkg/SAD/bin/gs
endif
{%@@ endif @@%}
