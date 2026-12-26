# Interactive tcsh history, completion, and job-control options.

# Match Zsh/Bash history capacity; use 'lock' to protect shared NFS ~/.history.
set history = 100000
set savehist = ( 100000 merge lock )
set histdup = erase
set histlit

# Completion & directory UX
set autolist = ambiguous
set autoexpand
set autorehash
set complete = enhance
set color
set colorcat
set matchbeep = never
set recexact
set filec
set nobeep
set fignore = ( .o \~ )

# Job control and command timing
set notify
set listjobs = long
set printexitvalue
set inputmode = insert
set time = ( 8 "\
Time spent in user mode   (CPU seconds) : %Us\
Time spent in kernel mode (CPU seconds) : %Ss\
Total time                              : %Es\
CPU utilisation (percentage)           : %P\
Times the process was swapped           : %W\
Times of major page faults              : %F\
Times of minor page faults              : %R" )
