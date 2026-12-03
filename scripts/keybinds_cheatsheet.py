#!/usr/bin/env python3
"""Interactive Hyprland keybinds cheatsheet powered by `hyprctl binds -j` + `fuzzel`."""
import json
import subprocess
import sys

MOD_FLAGS = [
    (64, "SUPER"),
    (4, "CTRL"),
    (8, "ALT"),
    (1, "SHIFT"),
]

KEY_ALIASES = {
    "Slash": "/",
    "Backslash": "\\",
    "Period": ".",
    "Minus": "-",
    "Equal": "=",
    "Semicolon": ";",
    "Apostrophe": "'",
    "BracketLeft": "[",
    "BracketRight": "]",
    "Return": "Enter",
    "Escape": "Esc",
    "mouse:272": "Chuột trái",
    "mouse:273": "Chuột phải",
    "mouse:274": "Chuột giữa",
    "mouse:275": "Chuột nút phụ 1",
    "mouse:276": "Chuột nút phụ 2",
    "mouse_up": "Lăn lên",
    "mouse_down": "Lăn xuống",
    "Left": "←",
    "Right": "→",
    "Up": "↑",
    "Down": "↓",
}


def format_mod(modmask: int) -> str:
    parts = [name for bit, name in MOD_FLAGS if modmask & bit]
    return " + ".join(parts)


def format_key(key: str, keycode: int) -> str:
    if not key and keycode:
        return f"code:{keycode}"
    return KEY_ALIASES.get(key, key)


def load_entries() -> list[str]:
    raw = subprocess.check_output(["hyprctl", "binds", "-j"], text=True)
    binds = json.loads(raw)

    seen = set()
    rows = []
    for b in binds:
        desc = (b.get("description") or "").strip()
        if not desc:
            continue
        mods = format_mod(b.get("modmask", 0))
        key = format_key(b.get("key", ""), b.get("keycode", 0))
        if not key:
            continue
        combo = f"{mods} + {key}" if mods else key
        sig = (combo, desc)
        if sig in seen:
            continue
        seen.add(sig)
        rows.append((combo, desc))

    if not rows:
        return []

    max_combo = min(max(len(c) for c, _ in rows), 34)
    return [f"{c:<{max_combo}}  │  {d}" for c, d in rows]


def main() -> None:
    entries = load_entries()
    if "--dry-run" in sys.argv:
        for line in entries:
            print(line)
        return

    # Toggle: if fuzzel is already running, close it and exit
    if subprocess.run(["pgrep", "-x", "fuzzel"], stdout=subprocess.DEVNULL).returncode == 0:
        subprocess.run(["pkill", "-x", "fuzzel"])
        return

    subprocess.run(
        [
            "fuzzel",
            "--dmenu",
            "--prompt=Phím tắt ❯ ",
            "--width=80",
            "--lines=22",
            "--placeholder=Gõ để tìm phím tắt (Esc để đóng)...",
        ],
        input="\n".join(entries),
        text=True,
        stdout=subprocess.DEVNULL,
    )


if __name__ == "__main__":
    main()
