# Lightweight built-in tcsh programmable completion rules.

# Directories only
complete cd    'p/1/d/'
complete pushd 'p/1/d/'
complete rmdir 'p/1/d/'

# Shell variables and commands
complete set      'p/1/s/'
complete unset    'p/1/s/'
complete setenv   'p/1/e/'
complete unsetenv 'p/1/e/'
complete alias    'p/1/a/'
complete unalias  'p/1/a/'
complete which    'p/1/c/'
complete where    'p/1/c/'
complete man      'n/*/c/'
complete sudo     'p/1/c/'

# Process signaling
complete kill 'c/-/S/' 'c/%/j/' 'p/*/`ps -u $USER -o pid= | tr -d " "`/'

# SSH hosts from user SSH configs
complete ssh  'p/1/`awk "/^Host[ \t]/ && \$2 !~ /[*?]/ {print \$2}" ~/.ssh/config ~/.ssh/config.local ~/.ssh/config.defaults 2>/dev/null`/'
complete sftp 'p/1/`awk "/^Host[ \t]/ && \$2 !~ /[*?]/ {print \$2}" ~/.ssh/config ~/.ssh/config.local ~/.ssh/config.defaults 2>/dev/null`/'

# Make targets from local Makefile
complete make 'p/*/`awk -F: "/^[a-zA-Z0-9][^$#\/\t=]*:([^=]|$)/ {print \$1}" Makefile GNUmakefile makefile 2>/dev/null`/'

# EPICS installed versions
complete epics 'p/1/`sh -c "find \"\$HOME/epics\" -maxdepth 1 -type d -name \"R*\" 2>/dev/null | awk -F/ \"{print \\\$NF}\" | sort"`/'

# Git subcommands and branch names
complete git \
    'p/1/(add branch checkout cherry-pick clone commit diff fetch grep init log merge mv pull push rebase reset restore rm show stash status switch tag)/' \
    'n/checkout/`git branch --format="%(refname:short)" 2>/dev/null`/' \
    'n/switch/`git branch --format="%(refname:short)" 2>/dev/null`/' \
    'n/merge/`git branch --format="%(refname:short)" 2>/dev/null`/' \
    'n/rebase/`git branch --format="%(refname:short)" 2>/dev/null`/' \
    'n/branch/`git branch --format="%(refname:short)" 2>/dev/null`/'
