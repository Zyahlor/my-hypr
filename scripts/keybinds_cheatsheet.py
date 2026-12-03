#!/usr/bin/env python3
"""Hyprland Keybinds Cheatsheet backend + launcher for Quickshell Material You UI."""
import json
import os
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
    "Delete": "Del",
    "Page_Up": "PgUp",
    "Page_Down": "PgDn",
    "SUPER_L": "Super",
    "SUPER_R": "Super",
    "mouse:272": "LMB",
    "mouse:273": "RMB",
    "mouse:274": "MMB",
    "mouse:275": "Mouse4",
    "mouse:276": "Mouse5",
    "mouse_up": "Scroll ↑",
    "mouse_down": "Scroll ↓",
    "Left": "←",
    "Right": "→",
    "Up": "↑",
    "Down": "↓",
}

CATEGORY_ORDER = [
    ("Infinite Desktop", "open_with"),
    ("Shell", "space_dashboard"),
    ("Window", "web_asset"),
    ("Workspace", "grid_view"),
    ("App", "apps"),
    ("Utilities", "build"),
    ("Media", "music_note"),
    ("Screen", "desktop_windows"),
    ("Session", "power_settings_new"),
    ("Other", "keyboard"),
]

CATEGORY_ICONS = dict(CATEGORY_ORDER)


def format_keys(modmask: int, key: str, keycode: int) -> list[str]:
    parts = [name for bit, name in MOD_FLAGS if modmask & bit]
    k = f"code:{keycode}" if (not key and keycode) else KEY_ALIASES.get(key, key)
    if k and not (k == "Super" and "SUPER" in parts):
        parts.append(k)
    return parts


def parse_category(desc: str) -> tuple[str, str]:
    if ":" in desc:
        cat, label = desc.split(":", 1)
        cat = cat.strip()
        label = label.strip()
        if cat in CATEGORY_ICONS:
            return cat, label
    return "Other", desc.strip()


def load_grouped_binds() -> list[dict]:
    raw = subprocess.check_output(["hyprctl", "binds", "-j"], text=True)
    binds = json.loads(raw)

    grouped: dict[str, list[dict]] = {}
    seen = set()

    for b in binds:
        desc = (b.get("description") or "").strip()
        if not desc:
            continue
        keys = format_keys(b.get("modmask", 0), b.get("key", ""), b.get("keycode", 0))
        if not keys:
            continue
        cat, label = parse_category(desc)
        sig = (cat, tuple(keys), label)
        if sig in seen:
            continue
        seen.add(sig)
        grouped.setdefault(cat, []).append({"keys": keys, "desc": label})

    # Compact repetitive workspace 1..10 rows into a single clean row
    for cat in ("Workspace", "Window"):
        if cat not in grouped:
            continue
        items = grouped[cat]
        ws_focus = [x for x in items if x["desc"].startswith("Focus ") and x["desc"][6:].isdigit()]
        ws_send = [x for x in items if x["desc"].startswith("Send to workspace ") and x["desc"][18:].isdigit()]
        new_items = []
        added_focus = False
        added_send = False
        for x in items:
            if x in ws_focus:
                if not added_focus:
                    new_items.append({"keys": ["SUPER", "1..0"], "desc": "Focus workspace 1–10"})
                    added_focus = True
            elif x in ws_send:
                if not added_send:
                    new_items.append({"keys": ["SUPER", "ALT", "1..0"], "desc": "Send to workspace 1–10"})
                    added_send = True
            else:
                new_items.append(x)
        grouped[cat] = new_items

    result = []
    for cat, icon in CATEGORY_ORDER:
        if cat in grouped and grouped[cat]:
            result.append({"category": cat, "icon": icon, "items": grouped[cat]})
    return result


def toggle_ui() -> None:
    # If cheatsheet quickshell instance is running, close it
    check = subprocess.run(
        ["pgrep", "-f", "qs -c cheatsheet"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    if check.returncode == 0:
        subprocess.run(["pkill", "-f", "qs -c cheatsheet"])
        return

    subprocess.Popen(
        ["qs", "-c", "cheatsheet"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )


def main() -> None:
    if "--json" in sys.argv:
        print(json.dumps(load_grouped_binds(), ensure_ascii=False))
        return
    toggle_ui()


if __name__ == "__main__":
    main()
