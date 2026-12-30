# Portable and OS-adaptive tcsh aliases aligned with common/alias.sh and Zsh.

which vim >& /dev/null
if ( $status == 0 ) then
    alias vi vim
endif

which less >& /dev/null
if ( $status == 0 ) then
    alias more less
endif

# Safe file operations and core utilities
alias rm       "rm -i"
alias cp       "cp -i"
alias mv       "mv -i"
alias grep     "grep --color -In"
alias lsg      "ls -lhFa | grep"
alias grepconf 'grep "^[^#]"'
alias path     'printf "%s\n" $path:q'

# Navigation
alias cd.. "cd .."
alias cd~  "cd ~"
alias cd-  "cd -"
alias ..   "cd .."
alias ...  "cd ../.."
alias ..2  "cd ../.."
alias ..3  "cd ../../.."
alias cdd  "cd ${HOME}/Downloads"
alias cdw  "cd ${HOME}/workspace"

# History & session
alias histg "history | grep"
alias histl "history | less"
alias bye   exit
alias q     exit

# Process search
alias psg  'ps axuww | grep \!* | grep -v grep'
alias psgl 'ps axlww | grep \!* | grep -v grep'
alias psme 'ps -u "$USER" -f'
alias ff   "find . -type f -name"

# OS-specific GNU vs BSD ls/df/du/ps aliases
switch ( "$OSTYPE" )
    case "Darwin*":
    case "darwin*":
    case "FreeBSD*":
    case "freebsd*":
        alias ls    "ls -G"
        alias l     "ls -AlhF -G"
        alias ll    "ls -lhF -G"
        alias lsd   "ls -dlh -G"
        alias dfh   "df -h"
        alias duh   "du -h -d1"
        alias pscpu "ps -Ao pid,ppid,user,pcpu,pmem,stat,comm -r | head -n 11"
        alias psmem "ps -Ao pid,ppid,user,pmem,rss,vsz,comm -m | head -n 11"
        breaksw

    default:
        alias ls       "ls --color=auto"
        alias l        "ls -AlhF --color=auto"
        alias ll       "ls -lhF --color=auto"
        alias llt      "ls -lhF --color=auto --time-style=long-iso"
        alias lsd      "ls -dlh --color=auto"
        alias dfh      "df -Th"
        alias dflh     "df -Tlh"
        alias duh      "du -h --max-depth=1"
        alias freeh    "free -h"
        alias psd      'ps -eo stat,pid,user,wchan:20,comm,args | awk '\''NR==1 || $1 ~ /^D/'\'''
        alias psz      'ps -eo stat,pid,ppid,user,comm | awk '\''NR==1 || $1 ~ /^Z/'\'''
        alias pscpu    "ps -eo pid,ppid,user,pcpu,pmem,stat,comm --sort=-pcpu | head -n 11"
        alias psmem    "ps -eo pid,ppid,user,pmem,rss,vsz,comm --sort=-rss | head -n 11"
        alias psforest "ps aux --forest"
        alias psnew    "ps -eo pid,user,lstart,etimes,comm,args --sort=etimes | head -n 15"
        alias psold    "ps -eo pid,user,etime,comm,args --sort=-etimes | head -n 15"
        breaksw
endsw

# Curated high-frequency git aliases (aligned with common/helpers.sh;
# omits '!' names to avoid tcsh history expansion).
# Core, status & branch
alias g     "git"
alias gst   "git status"
alias gsb   "git status --short --branch"
alias gb    "git branch"
alias gba   "git branch --all"
alias gbv   "git branch -vv"
alias gbd   "git branch --delete"
alias gbD   "git branch --delete --force"
alias gco   "git checkout"
alias gcb   "git checkout -b"

# Log & show
alias glg   "git log --stat"
alias glgg  "git log --graph"
alias glgga "git log --graph --decorate --all"
alias glgm  "git log --graph --max-count=10"
alias glog  "git log --oneline --decorate --graph"
alias gloga "git log --oneline --decorate --graph --all"
alias glol  "git log --graph --pretty='%Cred%h%Creset -%C(auto)%d%Creset %s %Cgreen(%ar) %C(bold blue)<%an>%Creset'"
alias glola "git log --graph --pretty='%Cred%h%Creset -%C(auto)%d%Creset %s %Cgreen(%ar) %C(bold blue)<%an>%Creset' --all"
alias gsh   "git show"

# Diff
alias gd    "git diff"
alias gds   "git diff --staged"

# Stage & reset
alias ga    "git add"
alias gaa   "git add --all"
alias gap   "git add --patch"
alias gau   "git add --update"
alias grh   "git reset"

# Commit
alias gc    "git commit --verbose"
alias gcmsg "git commit --message"
alias gcs   "git commit --gpg-sign"
alias gcsm  "git commit --signoff --message"
alias gcss  "git commit --gpg-sign --signoff"
alias gcssm "git commit --gpg-sign --signoff --message"

# Sync & remote
alias gcl   "git clone --recurse-submodules"
alias gf    "git fetch"
alias gfa   "git fetch --all --tags --prune"
alias gl    "git pull"
alias gpr   "git pull --rebase"
alias gp    "git push"
alias gpf   "git push --force-with-lease"
alias grv   "git remote --verbose"

# Merge, rebase & cherry-pick
alias gm    "git merge"
alias grb   "git rebase"
alias grba  "git rebase --abort"
alias grbc  "git rebase --continue"
alias grbi  "git rebase --interactive"
alias gcp   "git cherry-pick"

# Stash
alias gsta  "git stash push"
alias gstl  "git stash list"
alias gsts  "git stash show --patch"
alias gstp  "git stash pop"

# List and search active git aliases
alias galias  'alias | awk -F"\t" '\''$2 == "git" || $2 ~ /^git / { printf "%-10s %s\n", $1, $2 }'\'' | sort -f'
alias galiasg 'galias | \grep -i -E --color=auto -- \!*'
