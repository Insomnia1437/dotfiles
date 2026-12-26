# Vim Configuration & Keymap Reference

A zero-plugin, pure-Vimscript setup evolved from `gpakosz/.vim` with a tuned Catppuccin Latte light theme, designed to work cleanly from legacy Linux systems (Vim 7.x) to modern Vim 9.1.

> Default leader key: `,` (`<leader>` = `,`). Leader mappings are Normal/Visual-only so typing commas in Insert mode never lags.

---

## 1. Custom Keymaps

### Config, Files, Buffers & Windows

| Key | Mode | Action |
|---|---|---|
| `<leader>ev` | Normal | Open `.vimrc` in a vertical split |
| `<leader>sv` | Normal | Reload `.vimrc` |
| `<leader>w` / `<leader>W` | Normal | Force-write current buffer (`:w!`) / write all buffers (`:wa!`) |
| `:w!!` | Command | Write current file with `sudo tee` when opened without root privileges |
| `<leader>q` | Normal | Quit current window |
| `<leader>cd` | Normal | Change working directory to the current file's directory |
| `<leader><Tab>` | Normal | Switch between the last two buffers (`<C-^>`) |
| `<C-n>` / `<C-p>` | Normal | Next / previous buffer |
| `<leader>t` | Normal | Open a new tab (`:tabnew`) |
| `<leader>\|` / `<leader>-` | Normal | Vertical split (right) / horizontal split (below) |
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Normal | Move focus to Left / Down / Up / Right split |
| `<Tab><Tab>` | Normal | Cycle to the next window |
| `<S-Left/Down/Up/Right>` | Normal | Resize current split width / height |

### Editing & Text Manipulation

| Key | Mode | Action |
|---|---|---|
| `jk` | Insert | Exit Insert mode without shifting cursor left (`` <Esc>`^ ``) |
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Insert | Move cursor without leaving Insert mode |
| `<C-Space>` (`<C-@>` in terminal) | Insert | Trigger built-in keyword completion (`<C-P>`) |
| `U` | Normal | Redo (`<C-r>`) |
| `Y` | Normal | Yank to end of line (`y$`, consistent with `C` and `D`) |
| `J` | Normal | Join next line while preserving cursor position |
| `S` | Normal | Split line at cursor while preserving cursor position |
| `-` / `_` | Normal / Visual | Move current line or visual selection down / up |
| `v` ↔ `<C-v>` | Normal / Visual | **Swapped**: `v` enters Visual Block mode, `<C-v>` enters character Visual mode |
| `<Tab>` / `<S-Tab>` / `>` / `<` | Visual | Indent / outdent and reselect the visual block for repeated shifts |
| `.` | Visual | Repeat the last Normal-mode change on every selected line (`:normal .`) |
| `p` / `P` | Visual | Paste over selection without overwriting the yank register |
| `<leader>d` / `<leader>c` | Normal / Visual | Delete / change into the black-hole register (`"_`) without polluting yanks |
| `<leader>y` / `<leader>Y` | Normal / Visual | Yank to OS clipboard (`"+`) |
| `<leader>p` / `<leader>P` | Normal / Visual | Paste from OS clipboard (`"+`) |
| `<leader>v` | Normal | Visually select the text that was just pasted (`` V`] ``) |
| `<leader>pp` | Normal / Insert | Toggle `paste` mode |
| `<leader>s` | Normal | Strip trailing whitespace across the file (preserves cursor & search register) |
| `<leader>$` | Normal | Remove mixed Windows CRLF (`^M`) endings |
| `<leader>rt` | Normal | Run `:retab` across the file (preserves cursor position) |

### Search, Highlight & Replace

| Key | Mode | Action |
|---|---|---|
| `<leader><Space>` | Normal | Clear search highlight and `<leader>h1/h2/h3` word highlights (keeps conflict markers) |
| `<leader>hs` | Normal | Highlight all occurrences of the word under cursor without jumping |
| `<leader>h1` / `<leader>h2` / `<leader>h3` | Normal | Pin up to 3 different words in Catppuccin Latte accent colors |
| `<leader>;` | Normal | Prepare global substitution for word under cursor (`:%s/\<word\>//g`) |
| `n` / `N` | Normal | Jump to next / previous match, center screen, and open folds (`zzzv`) |
| `*` / `#` | Visual | Search forward / backward for the exact visually selected text |
| `/` | Visual | Populate `/` search prompt with escaped visual selection |
| `&` | Visual | Populate `:%s/...//g` substitution prompt with escaped visual selection |

### Navigation, Display & Command Line

| Key | Mode | Action |
|---|---|---|
| `<leader>n` | Normal | Cycle line numbers: hybrid → relative → absolute → off |
| `<leader>l` | Normal | Toggle invisible characters (auto-hidden while in Insert mode) |
| `<Space>` | Normal / Visual | Toggle fold under cursor (`za`) |
| `'` ↔ `` ` `` | Normal | **Swapped**: `'` jumps to exact mark line and column |
| `gI` | Normal | Jump to the location of the last change (`` `. ``) |
| `j` / `k` (and arrow keys) | Normal | Move by display (wrapped) lines (`gj` / `gk`) |
| `<C-e>` / `<C-y>` (and `<C-Down/Up>`) | Normal | Scroll viewport down / up at 2x speed |
| `<C-a>` / `<C-e>` | Command | Jump to start / end of command line |
| `<C-c>` | Cmdwin (`q:`) | Close the command-line window |

*(Also: Normal-mode `Q` is disabled to avoid Ex mode; Insert-mode `teh` auto-corrects to `the`.)*

---

## 2. Useful Built-in Vim Shortcuts Easy to Forget

### Text Objects & Intra-Line Motions

| Key | Description |
|---|---|
| `ciw` / `diw` / `yiw` | Change / delete / yank inner word (`a` includes surrounding whitespace) |
| `ci"` / `ci(` / `ca{` / `cit` | Change inside quotes, parens, braces, or HTML/XML tags (`a` includes delimiters) |
| `cip` / `dap` / `vip` | Operate on the surrounding paragraph |
| `f{c}` / `t{c}` (`F`/`T` backward) | Jump onto / just before `{c}` on the line; repeat with `;` or reverse with `,` |
| `%` | Jump between matching brackets; extended by `matchit` for `if`/`endif` and HTML tags |

### Jump Lists & Viewport Positioning

| Key | Description |
|---|---|
| `<C-o>` / `<C-i>` | Jump backward / forward through the jump list (works across files) |
| `g;` / `g,` | Jump backward / forward through the change list |
| `gi` | Return to where Insert mode was last exited and re-enter Insert mode |
| `gd` | Go to local declaration of the identifier under cursor |
| `gf` | Open the file path under cursor (`<C-w>f` opens it in a split) |
| `zz` / `zt` / `zb` | Scroll current line to center / top / bottom of the window |
| `H` / `M` / `L` | Move cursor to top / middle / bottom of the visible screen |
| `m{a-z}` + `'{a-z}` | Set and jump to a local mark (uppercase `mA` works globally across files) |

### Registers, Case, Formatting & Arithmetic

| Key | Description |
|---|---|
| `"0p` | Paste the most recent **yank** even if you deleted text afterward |
| `<C-r>"` / `<C-r>+` / `<C-r>%` | Insert default register / OS clipboard / current filename in Insert or Command mode |
| `<C-r>=12*34<CR>` | Evaluate an expression in Insert mode and insert the result |
| `<C-a>` / `<C-x>` | Increment / decrement number; `g<C-a>` on a Visual Block creates sequential numbers |
| `gu` / `gU` / `g~` | Lowercase / uppercase / toggle case with any motion (e.g., `gUiw`, or `~` for one char) |
| `=ap` / `gg=G` | Auto-indent paragraph / entire file using filetype indentation rules |
| `gv` | Reselect the previous Visual selection |
| `o` (Visual mode) | Jump to the other end of the Visual selection to adjust its boundary |

### Macros, Batch Commands, Folds & Splits

| Key | Description |
|---|---|
| `qa` ... `q` → `@a` → `@@` | Record macro into register `a` → stop → replay → repeat last macro (`10@a` for count) |
| `:g/pat/d` / `:v/pat/d` | Delete all lines matching `pat` / delete all lines **not** matching `pat` |
| `zR` / `zM` / `zc` / `zo` | Open all folds / close all folds / close current fold / open current fold |
| `q:` / `q/` | Open editable command-history / search-history window |
| `<C-w>=` / `<C-w>o` / `<C-w>T` | Equalize splits / close all other splits / move current split into its own tab |
| `<C-w>H/J/K/L` | Move current split to the far left / bottom / top / right edge |
| `gt` / `gT` | Switch to next / previous tab (`2gt` jumps to tab 2) |
| `:e!` | Discard unsaved edits and reload the buffer from disk |

---

## 3. Configuration Highlights

- **Zero-plugin & cross-version compatibility**: Pure Vimscript with `has()`, `exists()`, and `v:version` guards around every modern option (`termguicolors`, `wildoptions=pum`, `belloff`, `breakindent`, `viminfofile`, `editorconfig`, `matchadd`, `t_SR`), running cleanly from legacy Vim 7.x to Vim 9.1.
- **Tuned Catppuccin Latte theme & terminal integration**:
  - Uses [catppuccin_latte.vim](catppuccin_latte.vim) with 24-bit TrueColor (including `t_8f`/`t_8b` sequences for `tmux`/`screen`), a 256-color fallback palette for older terminals, and automatic fallback to `shine` on macOS `Terminal.app`.
  - High-contrast Latte tuning for comments, line numbers, popups, and Vim 9+ `CurSearch` (highlighting the active match without blocking sleep delays).
  - Standard DECSCUSR mode-aware cursor shapes (bar in Insert, underline in Replace, block in Normal) across Alacritty, Konsole, Windows Terminal, tmux, and iTerm2.
- **Clean state directories & persistence**: Keeps backups (`~/.vim/backup`), swaps (`~/.vim/tmp`), persistent undo (`~/.vim/undo`), and `.viminfo` under `~/.vim/` so project directories stay clean, and automatically restores the last cursor position on reopen.
- **Responsiveness & large-file safety**: Sets `ttimeoutlen=10` to eliminate `<Esc>` lag over SSH/tmux, avoids external `tmux` forks on Vim 8.2+, uses fast `indent` folding, and disables swap/undo/folding/cursorline/syntax for files over **2 MB** (ideal for logs on shared NFS).
- **Everyday ergonomics**: Custom statusline (buffer number, path, format/encoding/BOM alert, live `getcwd()`, active register, Unicode code point, line/col/progress), built-in `editorconfig` on Vim 9.1+, real tabs preserved in `Makefile`, persistent cross-window Git merge-conflict highlighting, vertical command completion popup (`wildoptions=pum` on Vim 8.2+), and optional local overrides via `~/.vimrc.local`.
