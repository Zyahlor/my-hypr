#!/usr/bin/env python3
"""Hyprland Control Center backend: live tweaks, per-app blur/opacity rules, gestures, and keybinds."""
import json
import os
import subprocess
import sys

STATE_PATH = os.path.expanduser("~/.config/hypr/custom/tweaks_state.json")
LUA_PATH = os.path.expanduser("~/.config/hypr/custom/tweaks.lua")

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
    ("decoration:blur:ignore_opacity", "bool"),
    # Window & Borders
    ("decoration:rounding", "int"),
    ("decoration:rounding_power", "float"),
    ("general:gaps_in", "int"),
    ("general:gaps_out", "int"),
    ("general:border_size", "int"),
    ("decoration:active_opacity", "float"),
    ("decoration:inactive_opacity", "float"),
    ("input:follow_mouse", "int"),
    # Shadow & Dim
    ("decoration:shadow:enabled", "bool"),
    ("decoration:shadow:range", "int"),
    ("decoration:shadow:render_power", "int"),
    ("decoration:dim_inactive", "bool"),
    ("decoration:dim_strength", "float"),
    ("decoration:dim_special", "float"),
    # Touchpad & Gestures
    ("input:sensitivity", "float"),
    ("input:touchpad:scroll_factor", "float"),
    ("input:touchpad:natural_scroll", "bool"),
    ("input:touchpad:tap-to-click", "bool"),
    ("input:touchpad:disable_while_typing", "bool"),
    ("gestures:workspace_swipe_distance", "int"),
    ("gestures:workspace_swipe_invert", "bool"),
    ("gestures:workspace_swipe_forever", "bool"),
    # Animations & Misc
    ("animations:enabled", "bool"),
    ("cursor:zoom_factor", "float"),
    ("general:allow_tearing", "bool"),
]

OPTION_TYPES = dict(OPTIONS)

DEFAULT_GESTURES = [
    {"fingers": 3, "direction": "horizontal", "action": "workspace"},
    {"fingers": 3, "direction": "pinch", "action": "fullscreen"},
    {"fingers": 4, "direction": "horizontal", "action": "move"},
    {"fingers": 4, "direction": "up", "action": "overview"},
    {"fingers": 4, "direction": "down", "action": "overview"},
]


def lua_escape(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", " ")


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


def get_running_apps() -> list[str]:
    try:
        raw = subprocess.check_output(["hyprctl", "clients", "-j"], text=True)
        clients = json.loads(raw)
        classes = sorted({c.get("class", "").strip() for c in clients if c.get("class", "").strip()})
        return classes
    except Exception:
        return []


def read_state() -> dict:
    live_options = {k: get_option(k, t) for k, t in OPTIONS}
    saved = {}
    if os.path.exists(STATE_PATH):
        try:
            with open(STATE_PATH, "r", encoding="utf-8") as f:
                saved = json.load(f)
        except Exception:
            saved = {}

    return {
        "options": live_options,
        "blurAllApps": bool(saved.get("blurAllApps", False)),
        "appRules": saved.get("appRules", []),
        "gestures": saved.get("gestures", DEFAULT_GESTURES),
        "keybinds": saved.get("keybinds", []),
        "runningApps": get_running_apps(),
    }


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


def fmt_lua_num(val, typ: str) -> str:
    if typ == "bool":
        return "true" if bool(val) else "false"
    if typ == "int":
        return str(int(round(float(val))))
    s = f"{float(val):.3f}".rstrip("0").rstrip(".")
    return "0" if s in ("", "-0") else s


def render_lua_table(d: dict, indent: int = 4) -> list[str]:
    lines = []
    pad = " " * indent
    items = list(d.items())
    for idx, (k, v) in enumerate(items):
        comma = "," if idx < len(items) - 1 else ""
        key_expr = k.replace("-", "_")
        if isinstance(v, dict):
            lines.append(f"{pad}{key_expr} = {{")
            lines.extend(render_lua_table(v, indent + 4))
            lines.append(f"{pad}}}{comma}")
        else:
            lines.append(f"{pad}{key_expr} = {v}{comma}")
    return lines


def generate_lua(state: dict) -> str:
    lines = [
        "-- Auto-generated by Hyprland Tweaks (SUPER + ,)",
        "-- Do not edit manually; changes are managed via tweaks_state.json",
        "",
    ]

    # 1. Global options
    opts = state.get("options", {})
    tree: dict = {}
    for k, t in OPTIONS:
        if k == "cursor:zoom_factor" or k not in opts:
            continue
        parts = k.split(":")
        cur = tree
        for p in parts[:-1]:
            cur = cur.setdefault(p, {})
        cur[parts[-1]] = fmt_lua_num(opts[k], t)

    if tree:
        lines.append("-- === Global Config ===")
        lines.append("hl.config({")
        lines.extend(render_lua_table(tree, 4))
        lines.append("})")
        lines.append("")

    # 2. Global blur override for all apps (overrides illogical-impulse default no_blur = true)
    if state.get("blurAllApps", False):
        lines.append("-- === Allow Blur on All Windows ===")
        lines.append('hl.window_rule({ match = { class = ".*" }, no_blur = false })')
        lines.append("")

    # 3. Per-app Window Rules (Blur, Active/Inactive Opacity, Float, No Dim)
    app_rules = state.get("appRules", [])
    if app_rules:
        lines.append("-- === Per-App Blur & Opacity Rules ===")
        for r in app_rules:
            cls = str(r.get("class", "")).strip()
            if not cls:
                continue
            cls_esc = lua_escape(cls)
            mode = r.get("blurMode", "default")
            act = round(float(r.get("activeOpacity", 0.90)), 2)
            inact = round(float(r.get("inactiveOpacity", 0.82)), 2)

            props = [f'match = {{ class = "^({cls_esc})$" }}']
            if mode == "both":
                props.append("no_blur = false")
                props.append(f'opacity = "{act:.2f} override {inact:.2f} override 1.00 override"')
            elif mode == "inactive":
                props.append("no_blur = false")
                props.append(f'opacity = "1.00 override {inact:.2f} override 1.00 override"')
            elif mode == "off":
                props.append("no_blur = true")
                props.append('opacity = "1.00 override 1.00 override 1.00 override"')

            if r.get("float", False):
                props.append("float = true")
            if r.get("noDim", False):
                props.append("no_dim = true")

            if len(props) > 1:
                lines.append("hl.window_rule({ " + ", ".join(props) + " })")
        lines.append("")

    # 4. Touchpad Gestures
    gestures = state.get("gestures", [])
    if gestures:
        lines.append("-- === Touchpad Gestures ===")
        for g in gestures:
            fingers = int(g.get("fingers", 3))
            direction = lua_escape(str(g.get("direction", "horizontal")))
            action = str(g.get("action", "workspace"))
            if action == "overview":
                lines.append(
                    f'hl.gesture({{ fingers = {fingers}, direction = "{direction}", '
                    f'action = function() hl.exec_cmd("qs -c $qsConfig ipc call search workspacesToggle") end }})'
                )
            else:
                act_esc = lua_escape(action)
                lines.append(
                    f'hl.gesture({{ fingers = {fingers}, direction = "{direction}", action = "{act_esc}" }})'
                )
        lines.append("")

    # 5. Custom Keybinds
    keybinds = state.get("keybinds", [])
    if keybinds:
        lines.append("-- === Custom Keybinds ===")
        for kb in keybinds:
            mods = str(kb.get("mods", "")).strip()
            key = str(kb.get("key", "")).strip()
            if not key:
                continue
            combo = f"{mods} + {key}" if mods else key
            combo_esc = lua_escape(combo)
            atype = str(kb.get("actionType", "exec"))
            arg = lua_escape(str(kb.get("arg", "")).strip())
            desc = lua_escape(str(kb.get("desc", "")).strip() or f"Custom: {arg or atype}")

            if atype == "exec" and arg:
                dsp = f'hl.dsp.exec_cmd("{arg}")'
            elif atype == "close":
                dsp = "hl.dsp.window.close()"
            elif atype == "fullscreen":
                dsp = 'hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })'
            elif atype == "float":
                dsp = 'hl.dsp.window.float({ action = "toggle" })'
            elif atype == "workspace" and arg:
                dsp = f'hl.dsp.focus({{ workspace = "{arg}" }})'
            else:
                continue

            lines.append(f'hl.bind("{combo_esc}", {dsp}, {{ description = "{desc}" }})')
        lines.append("")

    return "\n".join(lines)


def save_state(json_str: str) -> None:
    state = json.loads(json_str)
    os.makedirs(os.path.dirname(STATE_PATH), exist_ok=True)
    with open(STATE_PATH, "w", encoding="utf-8") as f:
        json.dump(state, f, indent=2, ensure_ascii=False)

    lua_code = generate_lua(state)
    with open(LUA_PATH, "w", encoding="utf-8") as f:
        f.write(lua_code)

    subprocess.run(["hyprctl", "reload"], check=False, stdout=subprocess.DEVNULL)
    errs = subprocess.check_output(["hyprctl", "configerrors"], text=True).strip()
    if errs:
        print(json.dumps({"ok": False, "error": errs}))
    else:
        print(json.dumps({"ok": True}))


def reset_all() -> None:
    for p in (STATE_PATH, LUA_PATH):
        if os.path.exists(p):
            os.remove(p)
    subprocess.run(["hyprctl", "reload"], check=False, stdout=subprocess.DEVNULL)
    print(json.dumps(read_state(), ensure_ascii=False))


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
        print(json.dumps(read_state(), ensure_ascii=False))
    elif args[0] == "--clients":
        print(json.dumps(get_running_apps(), ensure_ascii=False))
    elif args[0] == "--set" and len(args) >= 3:
        set_live(args[1], args[2])
    elif args[0] == "--save" and len(args) >= 2:
        save_state(args[1])
    elif args[0] == "--reset":
        reset_all()
    else:
        sys.exit("Usage: hypr_tweaks.py [--read | --clients | --set <k> <v> | --save <json> | --reset]")


if __name__ == "__main__":
    main()
