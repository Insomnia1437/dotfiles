# Tmux Configuration & Quick Reference

A zero-plugin tmux configuration with a native Catppuccin Latte status bar (both plain-text and Nerd Font variants), OSC 52 clipboard passthrough, vi copy-mode bindings, and runtime version guards from tmux 1.8 through 3.x.

> Prefix key: `Ctrl-a` (`C-a`, matching GNU Screen). Send a literal `C-a` to the inner shell with `C-a C-a`.

---

## 1. Custom Keymaps

| Key | Action |
|---|---|
| `C-a r` | Reload `~/.tmux.conf` |
| `C-a m` | Toggle mouse mode (`ON` / `OFF`) |
| `C-a c` | New window in the current pane's working directory |
| `C-a \|` / `C-a -` | Split pane horizontally (side-by-side) / vertically (stacked) in current directory |
| `C-a C-h/j/k/l` | Move focus to Left / Down / Up / Right pane (repeatable) |
| `C-a H/J/K/L` | Resize current pane by 5 cells (repeatable) |
| `C-a j` | Join a pane from another window (`join-pane -s`) |
| `C-a s` | Send current pane to another window (`join-pane -t`) |
| `v` / `C-v` / `y` (copy-mode) | Begin selection / toggle rectangular block selection / copy & exit (vi mode, tmux >= 2.4) |

### Clipboard & Mouse Tips (macOS / Linux / Windows MobaXterm)

- `set-clipboard on` (OSC 52) lets tmux copy-mode selections write directly to your local clipboard over SSH in supporting terminals (Alacritty, Windows Terminal, iTerm2, modern MobaXterm).
- To bypass tmux mouse capture and use native terminal drag-to-copy (especially in MobaXterm), hold **`Shift`** while dragging with the mouse, or temporarily toggle mouse mode with `C-a m`.

---

## 2. Useful Built-in Tmux Shortcuts

### Sessions, Windows & Panes

| Key / Command | Description |
|---|---|
| `C-a d` | Detach from current session |
| `C-a $` / `C-a ,` | Rename current session / current window |
| `C-a w` | Interactive tree picker for sessions and windows |
| `C-a n` / `C-a p` / `C-a l` | Next window / previous window / toggle last window |
| `C-a z` | Toggle zoom (fullscreen) for the current pane |
| `C-a !` | Break current pane out into its own window |
| `C-a {` / `C-a }` | Swap current pane backward / forward |
| `C-a Space` | Cycle through preset pane layouts |
| `C-a q` | Flash pane numbers (press digit to jump) |
| `C-a [` | Enter scroll / copy mode (`q` or `Esc` to exit, `/` and `?` to search) |
| `C-a ]` | Paste most recent tmux buffer |
| `C-a =` | Interactive `choose-buffer` paste picker |
| `C-a :` | Open tmux command prompt |

### `choose-buffer` (`C-a =`) Keys

- `Enter` / `p` / `P`: paste selected / tagged buffers
- `Up` / `Down`: move selection; `C-s` / `n`: search / repeat search
- `t` / `T` / `C-t`: tag / untag / tag all
- `d` / `D`: delete selected / tagged buffers
- `e`: open buffer in `$EDITOR`; `v`: toggle preview; `f`: filter; `O` / `r`: sort / reverse; `q`: quit

---

## 3. Tmux CLI & Format Reference

### Useful CLI Flags

- `-2` / `-T 256`: force 256-color support; `-T features`: set terminal features; `-S socket-path`: custom socket
- `-t target`: `session:window.pane` (e.g., `mysession:mywindow.1`)
- `-F format` / `-f filter`: format output and filter non-zero entries
- Scope flags: `-p` (pane), `-w` (window), `-s` (server), `-g` (global)

### Core Commands

- `bind-key [-nr] [-N note] [-T key-table] key command [arg ...]`: `-n` = `-T root`, `-r` = repeatable within `repeat-time`
- `set-option [-aFgopqsuUw] [-t target] option value`: `-a` append, `-o` only if unset, `-u` unset
- `show-options`: `tmux show -s` (server), `-p` (pane), `-w` (window), `-g` (global), `-H` (hooks), `-A` (inherited)

### Format Strings (`man tmux` -> FORMATS)

- Basic variable: `#{session_name}`
- Conditional: `#{?a,b,c}` (nested `,` and `}` escaped as `#,` and `#}`)
- Comparisons & logic: `#{==:#{host},myhost}`, `#{||:a,b}`, `#{&&:a,b}`, `#{m/ri:^A,MYVAR}`, `#{C/r:^Start}`
- Math & char ops: `#{e|*|f|4:5.5,3}`, `#{a:98}` -> `b`, `#{c:...}`
- String / time / path modifiers: `#{=5:pane_title}`, `#{=-5:pane_title}`, `#{p10:pane_title}`, `#{n:window_name}`, `#{t/f/%%H#:%%M:window_activity}`, `#{b:pane_current_path}` (basename), `#{d:pane_current_path}` (dirname)
- Escaping & loops: `q:` quote, `h` escape `#`, `E:` double-expand, `T:` expand strftime, `S:`/`W:`/`P:`/`L:` iterate, `l` literal, `#(cmd)` shell output, `s|foo/|bar/|:` substitute
- Inline styles inside formats: `#[fg=#4c4f69,bg=#ccd0da,bold]`
