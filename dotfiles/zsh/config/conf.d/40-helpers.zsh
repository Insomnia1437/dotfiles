# Standalone replacements for lightweight Oh My Zsh plugins:
# extract, colored-man-pages, curated git aliases, and z.

# Colored man pages without polluting global LESS_TERMCAP variables.
man() {
    env \
        LESS_TERMCAP_mb=$'\e[1;31m' \
        LESS_TERMCAP_md=$'\e[1;34m' \
        LESS_TERMCAP_me=$'\e[0m' \
        LESS_TERMCAP_se=$'\e[0m' \
        LESS_TERMCAP_so=$'\e[1;43;30m' \
        LESS_TERMCAP_ue=$'\e[0m' \
        LESS_TERMCAP_us=$'\e[4;32m' \
        GROFF_NO_SGR=1 \
        command man "$@"
}

# Universal archive extractor.
extract() {
    if [[ $# -eq 0 ]]; then
        echo "Usage: extract <archive> [archive ...]" >&2
        return 1
    fi

    local file
    for file in "$@"; do
        if [[ ! -f "$file" ]]; then
            echo "extract: '$file' is not a valid file" >&2
            return 1
        fi
        case "$file" in
            *.tar.bz2|*.tbz|*.tbz2) tar xvjf "$file" ;;
            *.tar.gz|*.tgz)         tar xvzf "$file" ;;
            *.tar.xz|*.txz)         tar xvJf "$file" ;;
            *.tar.zst|*.tzst)       tar --zstd -xvf "$file" ;;
            *.tar)                  tar xvf "$file" ;;
            *.bz2)                  bunzip2 "$file" ;;
            *.gz)                   gunzip "$file" ;;
            *.xz)                   unxz "$file" ;;
            *.zst)                  unzstd "$file" ;;
            *.zip|*.war|*.jar)      unzip "$file" ;;
            *.7z)                   7z x "$file" ;;
            *.rar)                  unrar x "$file" ;;
            *)
                echo "extract: unsupported archive format '$file'" >&2
                return 1
                ;;
        esac
    done
}

# Curated high-frequency git aliases (subset of OMZ git plugin).
alias g='git'
alias ga='git add'
alias gaa='git add --all'
alias gap='git add --patch'
alias gb='git branch'
alias gba='git branch --all'
alias gbd='git branch --delete'
alias gc='git commit --verbose'
alias 'gc!'='git commit --verbose --amend'
alias gca='git commit --verbose --all'
alias 'gca!'='git commit --verbose --all --amend'
alias gcam='git commit --all --message'
alias gcmsg='git commit --message'
alias gcb='git checkout -b'
alias gco='git checkout'
alias gd='git diff'
alias gds='git diff --staged'
alias gf='git fetch'
alias gfa='git fetch --all --tags --prune'
alias gl='git pull'
alias glg='git log --stat'
alias glgp='git log --stat --patch'
alias glo='git log --oneline --decorate'
alias glog='git log --oneline --decorate --graph'
alias gloga='git log --oneline --decorate --graph --all'
alias gm='git merge'
alias gp='git push'
alias gpf='git push --force-with-lease'
alias 'gpf!'='git push --force'
alias grb='git rebase'
alias grba='git rebase --abort'
alias grbc='git rebase --continue'
alias grbi='git rebase --interactive'
alias grh='git reset'
alias grhh='git reset --hard'
alias grs='git restore'
alias gst='git status'
alias gss='git status --short'
alias gsta='git stash push'
alias gstp='git stash pop'
alias gsw='git switch'
alias gswc='git switch -c'

# Directory frecency jumper (~/.z compatible with rupa/z and OMZ z).
if [[ -r "${ZSH_CONFIG_DIR}/vendor/z.sh" ]]; then
    source "${ZSH_CONFIG_DIR}/vendor/z.sh"
fi
