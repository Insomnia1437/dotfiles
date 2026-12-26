# Load system or Homebrew programmable bash-completion when available.
if ! shopt -oq posix; then
    for _bash_comp in \
        /usr/share/bash-completion/bash_completion \
        /etc/bash_completion \
        "${HOMEBREW_PREFIX:-/opt/homebrew}/etc/profile.d/bash_completion.sh" \
        /usr/local/etc/profile.d/bash_completion.sh
    do
        if [ -r "$_bash_comp" ]; then
            # shellcheck disable=SC1090
            source "$_bash_comp"
            break
        fi
    done
    unset _bash_comp
fi
