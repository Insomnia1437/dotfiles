#!/bin/bash

set -eu

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 <profile>" >&2
    exit 2
fi

profile="$1"
repo_root=$(cd "$(dirname "$0")/.." && pwd)
dotdrop_bin="${DOTDROP_BIN:-$repo_root/dotdrop.sh}"
dotdrop_config="${DOTDROP_CONFIG:-$repo_root/test.yaml}"

file_mode() {
    if stat -c '%a' "$1" >/dev/null 2>&1; then
        stat -c '%a' "$1"
    else
        stat -f '%OLp' "$1"
    fi
}

render_status=0
render_output=$(
    "$dotdrop_bin" install -btfn \
        -c "$dotdrop_config" \
        -p "$profile" 2>&1
) || render_status=$?
printf '%s\n' "$render_output"
if [ "$render_status" -ne 0 ]; then
    exit "$render_status"
fi

review_dir=$(
    printf '%s\n' "$render_output" |
        sed -n 's/^installed to tmp "\(.*\)"\.$/\1/p'
)
if [ -z "$review_dir" ]; then
    echo "Unable to find Dotdrop review directory." >&2
    exit 1
fi

zshrc=$(find "$review_dir" -name .zshrc -type f -print -quit)
if [ -z "$zshrc" ]; then
    echo "Rendered .zshrc not found under $review_dir." >&2
    exit 1
fi
install_home=$(dirname "$zshrc")

bash_files=()
for candidate in \
    "$install_home/.bashrc" \
    "$install_home"/.config/bash/conf.d/*.bash \
    "$install_home/.fzf.sh" \
    "$install_home"/.config/common/*.sh \
    "$install_home"/.config/common/platform.d/*.sh \
    "$install_home"/.config/common/site.d/*.sh
do
    if [ -f "$candidate" ]; then
        bash_files+=("$candidate")
    fi
done
bash -n "${bash_files[@]}"
bash -n "$repo_root"/scripts/*.sh
if command -v shellcheck >/dev/null 2>&1; then
    shellcheck -S warning "$repo_root"/scripts/*.sh
fi

zsh_files=("$install_home/.zshrc")
for candidate in \
    "$install_home"/.config/zsh/conf.d/*.zsh \
    "$install_home"/.config/zsh/themes/*.zsh \
    "$install_home"/.config/zsh/vendor/*.sh
do
    if [ -f "$candidate" ]; then
        zsh_files+=("$candidate")
    fi
done
for zsh_file in "${zsh_files[@]}"; do
    zsh -n "$zsh_file"
done

if [ -f "$install_home/.tcshrc" ]; then
    tcsh_files=("$install_home/.tcshrc")
    for candidate in "$install_home"/.config/tcsh/conf.d/*.tcsh; do
        if [ -f "$candidate" ]; then
            tcsh_files+=("$candidate")
        fi
    done
    for tcsh_file in "${tcsh_files[@]}"; do
        tcsh -n "$tcsh_file" </dev/null
    done
fi

if [ -f "$install_home/.tcshrc.epics" ]; then
    tcsh -n "$install_home/.tcshrc.epics" </dev/null
fi

if [ -f "$install_home/.gitconfig" ]; then
    HOME="$install_home" git config --global --list >/dev/null
fi

if [ -f "$install_home/.ssh/config.defaults" ]; then
    bash "$repo_root/scripts/install_ssh_config.sh" "$install_home"
    ssh -G -F "$install_home/.ssh/config" example.invalid >/dev/null
    test "$(file_mode "$install_home/.ssh")" = "700"
    test "$(file_mode "$install_home/.ssh/config")" = "600"
fi

if [ -d "$install_home/.gnupg" ]; then
    bash "$repo_root/scripts/secure_gnupg_dir.sh" "$install_home"
    test "$(file_mode "$install_home/.gnupg")" = "700"
    GNUPGHOME="$install_home/.gnupg" gpgconf --check-options gpg-agent
fi

if [ -f "$install_home/.inputrc" ]; then
    INPUTRC="$install_home/.inputrc" \
        bash --noprofile --norc \
        -c 'set -o emacs; bind -f "$INPUTRC"' >/dev/null 2>&1
fi

if [ -f "$install_home/.vnc/xstartup" ]; then
    sh -n "$install_home/.vnc/xstartup"
    test "$(file_mode "$install_home/.vnc/config")" = "600"
    test "$(file_mode "$install_home/.vnc/xstartup")" = "700"
fi

if [ -f "$install_home/.config/waybar/config.jsonc" ]; then
    python3 - "$install_home/.config/waybar/config.jsonc" <<'PY'
import json
import sys

with open(sys.argv[1], "r", encoding="utf-8") as config:
    json.load(config)
PY
fi

for toml_file in \
    "$install_home/.config/alacritty/alacritty.toml" \
    "$install_home/.config/alacritty/catppuccin_latte.toml"
do
    if [ -f "$toml_file" ]; then
        python3 - "$toml_file" <<'PY'
import sys

try:
    import tomllib
except ModuleNotFoundError:
    import tomli as tomllib

with open(sys.argv[1], "rb") as config:
    tomllib.load(config)
PY
    fi
done

HOME="$install_home" vim -Nu "$install_home/.vimrc" -n -es +'qa!'

if grep -R -E '\{\{@@|\{%@@' "$install_home" >/dev/null 2>&1; then
    echo "Unexpanded Dotdrop template marker found under $install_home." >&2
    exit 1
fi

if [ -n "${GITHUB_OUTPUT:-}" ]; then
    printf 'review_dir=%s\n' "$review_dir" >> "$GITHUB_OUTPUT"
fi

printf 'Profile %s passed in %s\n' "$profile" "$review_dir"
