# Linac-wide settings shared across hosts and Linux releases.

# Prefer capability and path detection over distribution-name checks.
use_pkg_tmux=1
if [ -x /usr/bin/tmux ]; then
    tmux_ver=$(/usr/bin/tmux -V 2>/dev/null | awk '{print $2}')
    if [ -n "$tmux_ver" ] && printf '%s\n' "$tmux_ver" | awk '{
        sub(/^[^0-9]*/, "", $0)
        n = split($0, a, ".")
        maj = a[1] + 0
        min_str = (n >= 2 ? a[2] : "0")
        min = min_str + 0
        suf = min_str
        sub(/^[0-9]+/, "", suf)
        if (maj > 3 || (maj == 3 && (min > 1 || (min == 1 && suf != "")))) exit 0
        exit 1
    }'; then
        use_pkg_tmux=0
    fi
fi

for dotfiles_path in \
    "${HOME}/.cargo/bin" \
    "/usr/new/pkg/node/11.7.0_c6_x64/bin"
do
    if [ -d "$dotfiles_path" ]; then
        PATH="${dotfiles_path}:${PATH}"
    fi
done

if [ "$use_pkg_tmux" = "1" ] && [ -d /usr/new/pkg/tmux/3.1b_x64/bin ]; then
    PATH="/usr/new/pkg/tmux/3.1b_x64/bin:${PATH}"
fi
if [ -x /usr/new/pkg/git/2.49.0_x64/bin/git ]; then
    PATH="/usr/new/pkg/git/2.49.0_x64/bin:${PATH}"
fi
export PATH
unset dotfiles_path

if [ "$use_pkg_tmux" = "1" ] && [ -d /usr/new/pkg/libevent/2.1.12_x64/lib ]; then
    if [ -n "${LD_LIBRARY_PATH:-}" ]; then
        LD_LIBRARY_PATH="/usr/new/pkg/libevent/2.1.12_x64/lib:${LD_LIBRARY_PATH}"
    else
        LD_LIBRARY_PATH="/usr/new/pkg/libevent/2.1.12_x64/lib"
    fi
    export LD_LIBRARY_PATH
fi
unset use_pkg_tmux tmux_ver

if [ -d /cont/VxWorks/vw69 ]; then
    export WIND_HOME="/cont/VxWorks/vw69"
fi

if [ -x /usr/new/pkg/SAD/bin/gs ]; then
    alias sad="/usr/new/pkg/SAD/bin/gs"
fi
