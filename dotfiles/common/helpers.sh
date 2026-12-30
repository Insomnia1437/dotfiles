# Shared interactive helpers for both Bash and Zsh:
# colored man pages, universal archive extractor, and curated git aliases.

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

# Curated high-frequency git aliases (OMZ naming conventions).
# Core, status & branch
alias g='git'
alias gst='git status'
alias gsb='git status --short --branch'
alias gb='git branch'
alias gba='git branch --all'
alias gbv='git branch -vv'
alias gbd='git branch --delete'
alias gbD='git branch --delete --force'
alias gco='git checkout'
alias gcb='git checkout -b'

# Log & show
alias glg='git log --stat'
alias glgg='git log --graph'
alias glgga='git log --graph --decorate --all'
alias glgm='git log --graph --max-count=10'
alias glog='git log --oneline --decorate --graph'
alias gloga='git log --oneline --decorate --graph --all'
alias glol="git log --graph --pretty='%Cred%h%Creset -%C(auto)%d%Creset %s %Cgreen(%ar) %C(bold blue)<%an>%Creset'"
alias glola="git log --graph --pretty='%Cred%h%Creset -%C(auto)%d%Creset %s %Cgreen(%ar) %C(bold blue)<%an>%Creset' --all"
alias gsh='git show'

# Diff
alias gd='git diff'
alias gds='git diff --staged'

# Stage & reset
alias ga='git add'
alias gaa='git add --all'
alias gap='git add --patch'
alias gau='git add --update'
alias grh='git reset'

# Commit
alias gc='git commit --verbose'
alias 'gc!'='git commit --verbose --amend'
alias 'gcn!'='git commit --verbose --no-edit --amend'
alias gcmsg='git commit --message'
alias gcs='git commit --gpg-sign'
alias gcsm='git commit --signoff --message'
alias gcss='git commit --gpg-sign --signoff'
alias gcssm='git commit --gpg-sign --signoff --message'

# Sync & remote
alias gcl='git clone --recurse-submodules'
alias gf='git fetch'
alias gfa='git fetch --all --tags --prune'
alias gl='git pull'
alias gpr='git pull --rebase'
alias gp='git push'
alias gpf='git push --force-with-lease'
alias grv='git remote --verbose'

# Merge, rebase & cherry-pick
alias gm='git merge'
alias grb='git rebase'
alias grba='git rebase --abort'
alias grbc='git rebase --continue'
alias grbi='git rebase --interactive'
alias gcp='git cherry-pick'

# Stash
alias gsta='git stash push'
alias gstl='git stash list'
alias gsts='git stash show --patch'
alias gstp='git stash pop'

# Emit active shell git aliases as "name<TAB>command", sorted case-insensitively.
_galias_raw() {
    if [ -n "${ZSH_VERSION:-}" ]; then
        eval '
            local k v
            for k in "${(ko)aliases[@]}"; do
                v="${aliases[$k]}"
                case "$v" in
                    git|git\ *) printf "%s\t%s\n" "$k" "$v" ;;
                esac
            done
        ' | LC_ALL=C sort -f
    else
        alias | awk -v sq="'" '
            /^alias / {
                sub(/^alias /, "")
                eq = index($0, "=")
                if (eq == 0) next
                name = substr($0, 1, eq - 1)
                val = substr($0, eq + 1)
                if (substr(val, 1, 1) == sq && substr(val, length(val), 1) == sq) {
                    val = substr(val, 2, length(val) - 2)
                }
                gsub(sq "\\\\" sq sq, sq, val)
                if (val == "git" || substr(val, 1, 4) == "git ") {
                    printf "%s\t%s\n", name, val
                }
            }
        ' | LC_ALL=C sort -f
    fi
}

# List all active shell git aliases with their expanded commands.
# Pass a pattern to filter (delegates to galiasg).
# shellcheck disable=SC2120
galias() {
    if [ $# -gt 0 ]; then
        galiasg "$@"
        return $?
    fi

    local raw
    raw=$(_galias_raw)
    [ -n "$raw" ] || return 0

    if [ -t 1 ]; then
        printf '%s\n' "$raw" | awk -F '\t' '{ printf "\033[1;34m%-10s\033[0m %s\n", $1, $2 }'
    else
        printf '%s\n' "$raw" | awk -F '\t' '{ printf "%-10s %s\n", $1, $2 }'
    fi
}

# Search active git aliases by name or expanded command (case-insensitive ERE).
galiasg() {
    if [ $# -eq 0 ]; then
        echo "Usage: galiasg <pattern>" >&2
        return 1
    fi

    _galias_raw | awk -F '\t' '{ printf "%-10s %s\n", $1, $2 }' | command grep -i -E --color=auto -- "$*"
}
