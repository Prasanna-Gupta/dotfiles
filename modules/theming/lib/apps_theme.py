#!/usr/bin/env python3
"""Render wallpaper-driven themes for CLI apps from colors.json.

usage: apps_theme.py COLORS_JSON STATE_DIR

Writes (only when the target is missing or carries the generated marker):
  ~/.config/btop/themes/prasanna.theme
  ~/.config/yazi/theme.toml
  ~/.config/fastfetch/config.jsonc
  STATE_DIR/lazygit-theme.yml     (merged in via LG_CONFIG_FILE in zshrc)
  STATE_DIR/fzf-colors            (appended to FZF_DEFAULT_OPTS in zshrc)
"""
import json
import os
import sys
from pathlib import Path

MARK = "prasanna-os:generated"
HOME = Path.home()
CONF = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config"))


def ours(path: Path) -> bool:
    if not path.exists():
        return True
    try:
        return MARK in path.read_text(errors="ignore")[:400]
    except OSError:
        return False


def write(path: Path, text: str) -> None:
    if not ours(path):
        print(f"skip {path} (hand-written; delete it to opt in)")
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(text)
    tmp.replace(path)
    print(f"wrote {path}")


def ansi(hex_: str) -> str:
    h = hex_.lstrip("#")
    return "38;2;{};{};{}".format(int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def main() -> None:
    c = json.load(open(sys.argv[1]))
    state = Path(sys.argv[2])
    p, on_p = c["primary"], c["on_primary"]
    pc, on_pc = c["primary_container"], c["on_primary_container"]
    sec, ter, err = c["secondary"], c["tertiary"], c["error"]
    fg, fg2 = c["on_surface"], c["on_surface_variant"]
    sc, sch = c["surface_container"], c["surface_container_high"]
    ol, olv = c["outline"], c["outline_variant"]

    # ── btop ──────────────────────────────────────────────────────────────
    write(CONF / "btop/themes/prasanna.theme", f"""# {MARK} — wallpaper colours (hook 07)
theme[main_bg]=""
theme[main_fg]="{fg}"
theme[title]="{fg}"
theme[hi_fg]="{p}"
theme[selected_bg]="{pc}"
theme[selected_fg]="{on_pc}"
theme[inactive_fg]="{ol}"
theme[graph_text]="{fg2}"
theme[meter_bg]="{sch}"
theme[proc_misc]="{p}"
theme[cpu_box]="{olv}"
theme[mem_box]="{olv}"
theme[net_box]="{olv}"
theme[proc_box]="{olv}"
theme[div_line]="{olv}"
theme[temp_start]="{p}"
theme[temp_mid]="{ter}"
theme[temp_end]="{err}"
theme[cpu_start]="{p}"
theme[cpu_mid]="{ter}"
theme[cpu_end]="{err}"
theme[free_start]="{sec}"
theme[free_mid]="{sec}"
theme[free_end]="{p}"
theme[cached_start]="{ter}"
theme[cached_mid]="{ter}"
theme[cached_end]="{p}"
theme[available_start]="{sec}"
theme[available_mid]="{p}"
theme[available_end]="{p}"
theme[used_start]="{p}"
theme[used_mid]="{ter}"
theme[used_end]="{err}"
theme[download_start]="{sec}"
theme[download_mid]="{p}"
theme[download_end]="{ter}"
theme[upload_start]="{sec}"
theme[upload_mid]="{p}"
theme[upload_end]="{ter}"
theme[process_start]="{p}"
theme[process_mid]="{ter}"
theme[process_end]="{err}"
""")

    # ── yazi (merged over the built-in preset, so only the accents) ──────
    write(CONF / "yazi/theme.toml", f"""# {MARK} — wallpaper colours (hook 07). Delete this file to use your own.
[mgr]
cwd          = {{ fg = "{p}", bold = true }}
border_style = {{ fg = "{olv}" }}

[mode]
normal_main = {{ fg = "{on_p}", bg = "{p}", bold = true }}
normal_alt  = {{ fg = "{p}", bg = "{sch}" }}
select_main = {{ fg = "{on_pc}", bg = "{pc}", bold = true }}
select_alt  = {{ fg = "{pc}", bg = "{sch}" }}
unset_main  = {{ fg = "{on_p}", bg = "{ter}", bold = true }}
unset_alt   = {{ fg = "{ter}", bg = "{sch}" }}
""")

    # ── fastfetch ────────────────────────────────────────────────────────
    write(CONF / "fastfetch/config.jsonc", f"""// {MARK} — wallpaper colours (hook 07). Delete this line to keep your edits.
{{
  "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
  "logo": {{ "padding": {{ "top": 1, "right": 3 }} }},
  "display": {{
    "separator": "  ",
    "color": {{ "keys": "{ansi(p)}", "title": "{ansi(p)}" }},
    "key": {{ "width": 12 }}
  }},
  "modules": [
    "title",
    {{ "type": "custom", "format": "\\u001b[{ansi(olv)}m──────────────────────────────" }},
    {{ "type": "os",       "key": "  os" }},
    {{ "type": "host",     "key": "  host" }},
    {{ "type": "kernel",   "key": "  kernel" }},
    {{ "type": "uptime",   "key": "  uptime" }},
    {{ "type": "packages", "key": "  packages" }},
    {{ "type": "de",       "key": "  desktop" }},
    {{ "type": "wm",       "key": "  compositor" }},
    {{ "type": "terminal", "key": "  terminal" }},
    {{ "type": "shell",    "key": "  shell" }},
    {{ "type": "cpu",      "key": "  cpu" }},
    {{ "type": "gpu",      "key": "  gpu" }},
    {{ "type": "memory",   "key": "  memory" }},
    {{ "type": "swap",     "key": "  swap" }},
    {{ "type": "disk",     "key": "  disk", "folders": "/" }},
    {{ "type": "battery",  "key": "  battery" }},
    "break",
    {{ "type": "colors", "symbol": "circle" }}
  ]
}}
""")

    # ── lazygit (merged via LG_CONFIG_FILE, your config.yml still wins) ──
    write(state / "lazygit-theme.yml", f"""# {MARK}
gui:
  nerdFontsVersion: "3"
  border: rounded
  theme:
    activeBorderColor: ["{p}", bold]
    inactiveBorderColor: ["{olv}"]
    searchingActiveBorderColor: ["{ter}", bold]
    optionsTextColor: ["{p}"]
    selectedLineBgColor: ["{sch}"]
    inactiveViewSelectedLineBgColor: ["{sc}"]
    cherryPickedCommitFgColor: ["{on_pc}"]
    cherryPickedCommitBgColor: ["{pc}"]
    markedBaseCommitFgColor: ["{on_pc}"]
    markedBaseCommitBgColor: ["{ter}"]
    unstagedChangesColor: ["{err}"]
    defaultFgColor: ["{fg}"]
""")

    # ── fzf (also used by fzf-tab) ────────────────────────────────────────
    write(state / "fzf-colors", (
        f"# {MARK}\n"
        f"--color=fg:{fg2},fg+:{fg},bg:-1,bg+:{sch},hl:{p},hl+:{p}"
        f",info:{ol},prompt:{p},pointer:{p},marker:{ter},spinner:{p}"
        f",header:{ter},border:{olv},label:{p},query:{fg},gutter:-1\n"
    ))


if __name__ == "__main__":
    main()
