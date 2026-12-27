# Interactive tcsh key bindings (Emacs mode, aligned with Zsh and inputrc).

bindkey -e

# Match Zsh (WORDCHARS='') and Bash Readline word boundaries:
# treat punctuation like '-', '/', '.', '_' as word separators for Ctrl+Left/Right and Ctrl-W.
set wordchars = ''

# Prefix-aware history search with Up/Down arrows
bindkey "^[[A" history-search-backward
bindkey "^[[B" history-search-forward
bindkey "^[OA" history-search-backward
bindkey "^[OB" history-search-forward

# Home / End / Delete / Ctrl+Left / Ctrl+Right
bindkey "^[[H"    beginning-of-line
bindkey "^[[1~"   beginning-of-line
bindkey "^[OH"    beginning-of-line
bindkey "^[[F"    end-of-line
bindkey "^[[4~"   end-of-line
bindkey "^[OF"    end-of-line
bindkey "^[[3~"   delete-char
bindkey "^[[1;5D" backward-word
bindkey "^[[1;5C" forward-word

# Word editing
bindkey "^W"  backward-delete-word
bindkey "^[L" downcase-word
bindkey "^[l" downcase-word
bindkey "^[U" upcase-word
bindkey "^[u" upcase-word
