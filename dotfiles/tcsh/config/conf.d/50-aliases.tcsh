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

# Curated high-frequency git aliases (aligned with Zsh; omits '!' names to avoid tcsh history expansion)
alias g     "git"
alias ga    "git add"
alias gaa   "git add --all"
alias gap   "git add --patch"
alias gb    "git branch"
alias gba   "git branch --all"
alias gbd   "git branch --delete"
alias gc    "git commit --verbose"
alias gca   "git commit --verbose --all"
alias gcam  "git commit --all --message"
alias gcmsg "git commit --message"
alias gcb   "git checkout -b"
alias gco   "git checkout"
alias gd    "git diff"
alias gds   "git diff --staged"
alias gf    "git fetch"
alias gfa   "git fetch --all --tags --prune"
alias gl    "git pull"
alias glg   "git log --stat"
alias glgp  "git log --stat --patch"
alias glo   "git log --oneline --decorate"
alias glog  "git log --oneline --decorate --graph"
alias gloga "git log --oneline --decorate --graph --all"
alias gm    "git merge"
alias gp    "git push"
alias gpf   "git push --force-with-lease"
alias grb   "git rebase"
alias grba  "git rebase --abort"
alias grbc  "git rebase --continue"
alias grbi  "git rebase --interactive"
alias grh   "git reset"
alias grhh  "git reset --hard"
alias grs   "git restore"
alias gst   "git status"
alias gss   "git status --short"
alias gsta  "git stash push"
alias gstp  "git stash pop"
alias gsw   "git switch"
alias gswc  "git switch -c"
