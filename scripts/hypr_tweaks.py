#!/usr/bin/env python3
"""Hyprland Tweaks backend: live get/set via hyprctl, persistent save to custom/general.lua, and UI toggle."""
import json
import os
import re
import subprocess
import sys

CUSTOM_GENERAL = os.path.expanduser("~/.config/hypr/custom/general.lua")
MARKER_START = "-- >>> hypr-tweaks (auto-managed) START"
MARKER_END = "-- <<< hypr-tweaks (auto-managed) END"

OPTIONS = [
    # Blur
    ("decoration:blur:enabled", "bool"),
    ("decoration:blur:size", "int"),
    ("decoration:blur:passes", "int"),
    ("decoration:blur:noise", "float"),
    ("decoration:blur:contrast", "float"),
    ("decoration:blur:brightness", "float"),
    ("decoration:blur:vibrancy", "float"),
    ("decoration:blur:xray", "bool"),
    ("decoration:blur:popups", "bool"),
    # Window & Borders
    ("decoration:rounding", "int"),
    ("decoration:rounding_power", "float"),
    ("general:gaps_in", "int"),
    ("general:gaps_out", "int"),
    ("general:border_size", "int"),
    ("decoration:active_opacity", "float"),
    ("decoration:inactive_opacity", "float"),
    # Shadow & Dim
    ("decoration:shadow:enabled", "bool"),
    ("decoration:shadow:range", "int"),
    ("decoration:shadow:render_power", "int"),
    ("decoration:dim_inactive", "bool"),
    ("decoration:dim_strength", "float"),
    ("decoration:dim_special", "float"),
    # Animations & Input
    ("animations:enabled", "bool"),
    ("cursor:zoom_factor", "float"),
    ("input:sensitivity", "float"),
    ("input:touchpad:scroll_factor", "float"),
    ("general:allow_tearing", "bool"),
]

OPTION_TYPES = dict(OPTIONS)


def get_option(key: str, typ: str):
    try:
        out = subprocess.check_output(["hyprctl", "getoption", key, "-j"], text=True)
        data = json.loads(out)
    except Exception:
        return False if typ == "bool" else (0 if typ == "int" else 0.0)

    if typ == "bool":
        if "bool" in data:
            return bool(data["bool"])
        if "int" in data:
            return bool(data["int"])
        return False
    if typ == "int":
        if "int" in data:
            return int(data["int"])
        if "css" in data:
            parts = str(data["css"]).strip().split()
            return int(float(parts[0])) if parts else 0
        if "custom" in data:
            parts = str(data["custom"]).strip().split()
            return int(float(parts[0])) if parts else 0
        return 0
    if typ == "float":
        if "float" in data:
            return round(float(data["float"]), 3)
        if "int" in data:
            return float(data["int"])
        return 0.0
    return None


def read_all() -> dict:
    return {k: get_option(k, t) for k, t in OPTIONS}


def set_live(key: str, raw_val: str) -> None:
    if key not in OPTION_TYPES:
        sys.exit(f"Unknown option: {key}")
    typ = OPTION_TYPES[key]
    if typ == "bool":
        val = "true" if str(raw_val).lower() in ("1", "true", "yes", "on") else "false"
    elif typ == "int":
        val = str(int(round(float(raw_val))))
    else:
        val = f"{float(raw_val):.3f}".rstrip("0").rstrip(".")
        if val in ("", "-0"):
            val = "0"
    subprocess.run(["hyprctl", "keyword", key, val], check=False, stdout=subprocess.DEVNULL)


def build_lua_block(values: dict) -> str:
    # Build nested dict from colon-separated keys (skip cursor:zoom_factor so zoom resets on reboot)
    tree: dict = {}
    for k, t in OPTIONS:
        if k == "cursor:zoom_factor" or k not in values:
            continue
        v = values[k]
        if t == "bool":
            lua_v = "true" if bool(v) else "false"
        elif t == "int":
            lua_v = str(int(round(float(v))))
        else:
            lua_v = f"{float(v):.3f}".rstrip("0").rstrip(".")
            if lua_v in ("", "-0"):
                lua_v = "0"
        parts = k.split(":")
        cur = tree
        for p in parts[:-1]:
            cur = cur.setdefault(p, {})
        cur[parts[-1]] = lua_v

    def render(d: dict, indent: int = 4) -> list[str]:
        lines = []
        pad = " " * indent
        items = list(d.items())
        for idx, (k, v) in enumerate(items):
            comma = "," if idx < len(items) - 1 else ""
            if isinstance(v, dict):
                lines.append(f"{pad}{k} = {{")
                lines.extend(render(v, indent + 4))
                lines.append(f"{pad}}}{comma}")
            else:
                lines.append(f"{pad}{k} = {v}{comma}")
        return lines

    out = [MARKER_START, "hl.config({"]
    out.extend(render(tree, 4))
    out.append("})")
    out.append(MARKER_END)
    return "\n".join(out)


def save_config(json_str: str) -> None:
    values = json.loads(json_str)
    block = build_lua_block(values)
    os.makedirs(os.path.dirname(CUSTOM_GENERAL), exist_ok=True)
    existing = ""
    if os.path.exists(CUSTOM_GENERAL):
        with open(CUSTOM_GENERAL, "r", encoding="utf-8") as f:
            existing = f.read()

    pattern = re.compile(
        re.escape(MARKER_START) + r".*?" + re.escape(MARKER_END),
        re.DOTALL,
    )
    if pattern.search(existing):
        updated = pattern.sub(block, existing)
    else:
        sep = "\n\n" if existing.strip() else ""
        updated = existing.rstrip() + sep + block + "\n"

    with open(CUSTOM_GENERAL, "w", encoding="utf-8") as f:
        f.write(updated)


def reset_config() -> None:
    if os.path.exists(CUSTOM_GENERAL):
        with open(CUSTOM_GENERAL, "r", encoding="utf-8") as f:
            existing = f.read()
        pattern = re.compile(
            r"\n*" + re.escape(MARKER_START) + r".*?" + re.escape(MARKER_END) + r"\n*",
            re.DOTALL,
        )
        updated = pattern.sub("\n", existing).rstrip() + "\n"
        with open(CUSTOM_GENERAL, "w", encoding="utf-8") as f:
            f.write(updated)
    subprocess.run(["hyprctl", "reload"], check=False, stdout=subprocess.DEVNULL)
    print(json.dumps(read_all()))


def toggle_ui() -> None:
    check = subprocess.run(
        ["pgrep", "-f", "qs -c hypr-tweaks"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    if check.returncode == 0:
        subprocess.run(["pkill", "-f", "qs -c hypr-tweaks"])
        return

    subprocess.Popen(
        ["qs", "-c", "hypr-tweaks"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )


def main() -> None:
    args = sys.argv[1:]
    if not args:
        toggle_ui()
    elif args[0] == "--read":
        print(json.dumps(read_all()))
    elif args[0] == "--set" and len(args) >= 3:
        set_live(args[1], args[2])
    elif args[0] == "--save" and len(args) >= 2:
        save_config(args[1])
        print("OK")
    elif args[0] == "--reset":
        reset_config()
    else:
        sys.exit("Usage: hypr_tweaks.py [--read | --set <key> <val> | --save <json> | --reset]")


if __name__ == "__main__":
    main()
