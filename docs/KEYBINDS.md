# Keys

`Meta` = Windows key.

## Plasma
| Keys | Action |
|---|---|
| `Meta` or `Meta+Space` | Night forest launcher (after `./install.sh evergreen`; before that, `Meta` opens KDE's own) |
| `Alt+Space` | KRunner: search apps, files, calculate, convert units |
| `Ctrl+Alt+T` | Terminal (kitty) |
| `Meta+E` | Dolphin |
| `Meta+V` | Clipboard history |
| `Meta+Shift+S` | Screenshot a region (Spectacle) |
| `Meta+W` | Overview of all windows |
| `Meta+L` | Lock |
| `Meta+Ctrl+←/→` | Previous / next virtual desktop |

## Tiling (Krohnkite, after `./install.sh tiling`)
| Keys | Action |
|---|---|
| `Meta+←/→/↑/↓` (or `Meta+H/J/K`) | Focus the window left / right / up / down |
| `Meta+Shift+H/J/K/L` | Move the window left / down / up / right |
| `Meta+Ctrl+H` / `Meta+Ctrl+L` | Shrink / grow width |
| `Meta+Ctrl+J` / `Meta+Ctrl+K` | Grow / shrink height |
| `Meta+Return` | Make the focused window master |
| `Meta+I` / `Meta+Shift+I` | More / fewer master windows |
| `Meta+F` / `Meta+Shift+F` | Float / un-float this window / all windows |
| `Meta+T` | Tile layout |
| `Meta+M` | Monocle (one fullscreen window) |
| `Meta+\` / `Meta+\|` | Next / previous layout |
| `Meta+R` | Rotate the layout |

The tiling module moves three Krohnkite defaults that clashed with Plasma:
`Meta+L` stays **Lock**, `Meta+D` stays **Peek at desktop**, `Meta+.` stays the **emoji picker**.

Change any of them: System Settings → Keyboard → Shortcuts → search "Krohnkite".
Turn tiling off: System Settings → Window Management → KWin Scripts → untick Krohnkite.

## kitty
| Keys | Action |
|---|---|
| `Ctrl+Shift+T` | New tab (same folder) |
| `Ctrl+Shift+Enter` | Split side-by-side (same folder) |
| `Ctrl+Shift+\` | Split top/bottom |
| `Ctrl+Shift+]` / `[` | Next / previous split |
| `Ctrl+Shift+Z` | Zoom the current split (toggle) |
| `Ctrl+Shift+F` | Search the scrollback |
| `Ctrl+Shift+G` | Page through the last command's output |

## Shell
| Keys / command | Action |
|---|---|
| `Ctrl+R` | Search full history (atuin) |
| `↑` / `↓` | Step through history matching what you've typed |
| `Tab` | Fuzzy completion with previews (fzf-tab); `<` / `>` switch groups |
| `Ctrl+T` | Fuzzy-pick a file into the command line |
| `Alt+C` | Fuzzy-cd into a subfolder |
| `z name` / `zi` | Jump to a frequent folder / pick interactively |
| `y` | yazi file manager, cd's to where you quit |
| `up` · `get pkg` · `un pkg` | Update (snapshots first) · install · remove |
| `quiet` · `balanced` · `perf` | ASUS power profile |
| `doctor` · `theme` | Health check · re-run colour sync |

## Neovim (after `./install.sh editor`)
| Keys | Action |
|---|---|
| `Space` (wait) | Show every mapping |
| `Space f` / `Space /` | Find file / search text |
| `Space b` / `Space r` | Open buffers / recent files |
| `Space e` | File explorer |
| `Space w` / `Space q` | Save / quit |
| `gd` · `Space a` · `Space n` | Go to definition · code action · rename (with an LSP; install servers with `:Mason`) |
