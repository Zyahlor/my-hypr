#!/usr/bin/env python3
"""Hyprland Control Center backend: live tweaks, per-app blur/opacity rules, gestures, and keybinds."""
import configparser
import glob
import json
import os
import re
import subprocess
import sys

STATE_PATH = os.path.expanduser("~/.config/hypr/custom/tweaks_state.json")
LUA_PATH = os.path.expanduser("~/.config/hypr/custom/tweaks.lua")
VARIABLES_PATH = os.path.expanduser("~/.config/hypr/custom/variables.lua")
II_CONFIG_PATH = os.path.expanduser("~/.config/illogical-impulse/config.json")

DEFAULT_APP_CATEGORIES = [
    {
        "id": "browser",
        "label": "Trình duyệt Web (SUPER + W & Link)",
        "icon": "public",
        "mimes": ["x-scheme-handler/http", "x-scheme-handler/https", "text/html"],
        "hyprVar": "browser",
    },
    {
        "id": "fileManager",
        "label": "Quản lý Tệp (SUPER + E & Thư mục)",
        "icon": "folder",
        "mimes": ["inode/directory"],
        "hyprVar": "fileManager",
    },
    {
        "id": "terminal",
        "label": "Terminal (SUPER + Enter / T)",
        "icon": "terminal",
        "mimes": [],
        "hyprVar": "terminal",
    },
    {
        "id": "image",
        "label": "Xem ảnh (PNG, JPG, WebP...)",
        "icon": "image",
        "mimes": ["image/png", "image/jpeg", "image/webp", "image/gif"],
        "hyprVar": "",
    },
    {
        "id": "video",
        "label": "Phát Video (MP4, MKV, WebM...)",
        "icon": "movie",
        "mimes": ["video/mp4", "video/x-matroska", "video/webm"],
        "hyprVar": "",
    },
    {
        "id": "pdf",
        "label": "Đọc tài liệu PDF",
        "icon": "picture_as_pdf",
        "mimes": ["application/pdf"],
        "hyprVar": "",
    },
    {
        "id": "text",
        "label": "Trình soạn văn bản (TXT, Log...)",
        "icon": "description",
        "mimes": ["text/plain"],
        "hyprVar": "",
    },
]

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
    ("decoration:blur:popups_ignorealpha", "float"),
    ("decoration:blur:input_methods", "bool"),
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


DEFAULT_ANIM = {
    "windowsSpeed": 3.0,
    "moveSpeed": 3.0,
    "workspaceSpeed": 7.0,
    "layerSpeed": 2.7,
    "workspaceStyle": "slide",
}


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


def _scan_desktop_entries() -> list[dict]:
    app_dirs = [
        os.path.expanduser("~/.local/share/applications"),
        "/usr/share/applications",
    ]
    entries = []
    seen = set()
    for d in app_dirs:
        if not os.path.isdir(d):
            continue
        for p in sorted(glob.glob(os.path.join(d, "*.desktop"))):
            bn = os.path.basename(p)
            if bn in seen:
                continue
            seen.add(bn)
            cp = configparser.ConfigParser(interpolation=None)
            try:
                cp.read(p, encoding="utf-8")
                sec = cp["Desktop Entry"]
            except Exception:
                continue
            if sec.get("NoDisplay", "").lower() == "true" or sec.get("Hidden", "").lower() == "true":
                continue
            raw_exec = sec.get("Exec", "").strip()
            cmd_bin = os.path.basename(raw_exec.split()[0]) if raw_exec else ""
            entries.append({
                "desktop": bn,
                "name": sec.get("Name", bn),
                "exec": cmd_bin,
                "mimes": set(x.strip() for x in sec.get("MimeType", "").split(";") if x.strip()),
                "cats": set(x.strip() for x in sec.get("Categories", "").split(";") if x.strip()),
            })
    return entries


def _read_hypr_var(var_name: str) -> str:
    if not var_name or not os.path.exists(VARIABLES_PATH):
        return ""
    try:
        txt = open(VARIABLES_PATH, "r", encoding="utf-8").read()
        m = re.search(rf'^\s*{re.escape(var_name)}\s*=\s*"([^"]*)"', txt, re.M)
        return m.group(1).strip() if m else ""
    except Exception:
        return ""


def _write_hypr_var(var_name: str, cmd_value: str) -> None:
    if not var_name or not cmd_value:
        return
    os.makedirs(os.path.dirname(VARIABLES_PATH), exist_ok=True)
    txt = ""
    if os.path.exists(VARIABLES_PATH):
        txt = open(VARIABLES_PATH, "r", encoding="utf-8").read()
    line = f'{var_name} = "{lua_escape(cmd_value)}"'
    pattern = re.compile(rf'^\s*{re.escape(var_name)}\s*=\s*"[^"]*"', re.M)
    if pattern.search(txt):
        txt = pattern.sub(line, txt)
    else:
        sep = "\n" if txt and not txt.endswith("\n") else ""
        txt = txt + sep + line + "\n"
    with open(VARIABLES_PATH, "w", encoding="utf-8") as f:
        f.write(txt)


def get_default_apps() -> list[dict]:
    entries = _scan_desktop_entries()
    result = []
    for cat in DEFAULT_APP_CATEGORIES:
        cid = cat["id"]
        mimes = cat["mimes"]
        hvar = cat["hyprVar"]

        if cid == "terminal":
            candidates = [e for e in entries if "TerminalEmulator" in e["cats"]]
            cur_cmd = _read_hypr_var("terminal") or "kitty"
            current = ""
            for e in candidates:
                if e["exec"] and e["exec"] == cur_cmd.split()[0]:
                    current = e["desktop"]
                    break
        else:
            primary_mime = mimes[0]
            candidates = [e for e in entries if primary_mime in e["mimes"]]
            try:
                current = subprocess.check_output(["xdg-mime", "query", "default", primary_mime], text=True).strip()
            except Exception:
                current = ""

        result.append({
            "id": cid,
            "label": cat["label"],
            "icon": cat["icon"],
            "current": current,
            "options": [
                {"name": e["name"], "desktop": e["desktop"], "exec": e["exec"]}
                for e in candidates
            ],
        })
    return result


def set_default_app(cat_id: str, desktop_id: str) -> dict:
    cat = next((c for c in DEFAULT_APP_CATEGORIES if c["id"] == cat_id), None)
    if not cat:
        return {"ok": False, "error": f"Unknown category: {cat_id}"}

    entries = _scan_desktop_entries()
    entry = next((e for e in entries if e["desktop"] == desktop_id), None)
    if not entry:
        return {"ok": False, "error": f"Desktop entry not found: {desktop_id}"}

    for m in cat["mimes"]:
        subprocess.run(["xdg-mime", "default", desktop_id, m], check=False)

    if cat_id == "browser":
        subprocess.run(["xdg-settings", "set", "default-web-browser", desktop_id], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    if cat["hyprVar"] and entry["exec"]:
        _write_hypr_var(cat["hyprVar"], entry["exec"])
        subprocess.run(["hyprctl", "reload"], check=False, stdout=subprocess.DEVNULL)

    return {"ok": True, "defaultApps": get_default_apps(), "selectedName": entry["name"]}


def read_shell_transparency() -> dict:
    default = {"enable": True, "bg": 0.11, "content": 0.57}
    if not os.path.exists(II_CONFIG_PATH):
        return default
    try:
        cfg = json.load(open(II_CONFIG_PATH, "r", encoding="utf-8"))
        tr = cfg.get("appearance", {}).get("transparency", {})
        return {
            "enable": bool(tr.get("enable", True)),
            "bg": round(float(tr.get("backgroundTransparency", 0.11)), 2),
            "content": round(float(tr.get("contentTransparency", 0.57)), 2),
        }
    except Exception:
        return default


def set_shell_transparency(enable: bool, bg: float, content: float) -> None:
    if not os.path.exists(II_CONFIG_PATH):
        return
    try:
        with open(II_CONFIG_PATH, "r", encoding="utf-8") as f:
            cfg = json.load(f)
        tr = cfg.setdefault("appearance", {}).setdefault("transparency", {})
        tr["enable"] = bool(enable)
        tr["automatic"] = False
        tr["backgroundTransparency"] = round(float(bg), 3)
        tr["contentTransparency"] = round(float(content), 3)
        with open(II_CONFIG_PATH, "w", encoding="utf-8") as f:
            json.dump(cfg, f, indent=2, ensure_ascii=False)
    except Exception:
        pass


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
        "blurPopupsAll": bool(saved.get("blurPopupsAll", False)),
        "layerIgnoreAlpha": round(float(saved.get("layerIgnoreAlpha", 0.20)), 2),
        "shellTransparency": read_shell_transparency(),
        "appRules": saved.get("appRules", []),
        "gestures": saved.get("gestures", DEFAULT_GESTURES),
        "keybinds": saved.get("keybinds", []),
        "anim": saved.get("anim", DEFAULT_ANIM),
        "defaultApps": get_default_apps(),
        "runningApps": get_running_apps(),
    }


def set_anim_live(field: str, raw_val: str) -> None:
    if field == "windowsSpeed":
        v = max(0.5, float(raw_val))
        v_out = max(0.5, round(v * 0.7, 2))
        for spec in (
            f"windowsIn,1,{v:.2f},emphasizedDecel,popin 80%",
            f"fadeIn,1,{v:.2f},emphasizedDecel",
            f"windowsOut,1,{v_out:.2f},emphasizedDecel,popin 90%",
            f"fadeOut,1,{v_out:.2f},emphasizedDecel",
        ):
            subprocess.run(["hyprctl", "keyword", "animation", spec], check=False, stdout=subprocess.DEVNULL)
    elif field == "moveSpeed":
        v = max(0.5, float(raw_val))
        subprocess.run(["hyprctl", "keyword", "animation", f"windowsMove,1,{v:.2f},emphasizedDecel,slide"], check=False, stdout=subprocess.DEVNULL)
    elif field == "workspaceSpeed":
        v = max(0.5, float(raw_val))
        style = "slide"
        if os.path.exists(STATE_PATH):
            try:
                style = json.load(open(STATE_PATH)).get("anim", {}).get("workspaceStyle", "slide")
            except Exception:
                pass
        subprocess.run(["hyprctl", "keyword", "animation", f"workspaces,1,{v:.2f},menu_decel,{style}"], check=False, stdout=subprocess.DEVNULL)
    elif field == "layerSpeed":
        v = max(0.5, float(raw_val))
        v_out = max(0.5, round(v * 0.9, 2))
        for spec in (
            f"layersIn,1,{v:.2f},emphasizedDecel,popin 93%",
            f"layersOut,1,{v_out:.2f},menu_accel,popin 94%",
        ):
            subprocess.run(["hyprctl", "keyword", "animation", spec], check=False, stdout=subprocess.DEVNULL)
    elif field == "workspaceStyle":
        style = raw_val
        v = 7.0
        if os.path.exists(STATE_PATH):
            try:
                v = float(json.load(open(STATE_PATH)).get("anim", {}).get("workspaceSpeed", 7.0))
            except Exception:
                pass
        subprocess.run(["hyprctl", "keyword", "animation", f"workspaces,1,{v:.2f},menu_decel,{style}"], check=False, stdout=subprocess.DEVNULL)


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

    # 2b. Blur all Menus, Sub-Popups & Quickshell layers
    if state.get("blurPopupsAll", False):
        ia = round(float(state.get("layerIgnoreAlpha", 0.20)), 2)
        lines.append("-- === Blur Menus, Sub-Popups & Quickshell Layers ===")
        lines.append('hl.window_rule({ match = { class = "^()$", title = "^()$" }, no_blur = false })')
        for ns in (
            "quickshell:.*",
            "quickshell:popup",
            "quickshell:popupMorph",
            "quickshell:mediaControls",
            "quickshell:overlay",
            "quickshell:notificationPopup",
            "quickshell:bar",
            "quickshell:dock",
            "quickshell:sidebarLeft",
            "quickshell:sidebarRight",
            "quickshell:overview",
            "quickshell:cheatsheet",
            "quickshell:hypr-tweaks",
            "gtk-layer-shell",
            "gtk4-layer-shell",
            "launcher",
            "notifications",
            "logout_dialog",
        ):
            lines.append(f'hl.layer_rule({{ match = {{ namespace = "{ns}" }}, blur = true, blur_popups = true, ignore_alpha = {ia:.2f} }})')
        lines.append('hl.layer_rule({ match = { namespace = "quickshell:background" }, blur = false })')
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

    # 6. Animation Speeds & Styles
    anim = state.get("anim", {})
    if anim:
        ws = max(0.5, float(anim.get("windowsSpeed", 3.0)))
        ws_out = max(0.5, round(ws * 0.7, 2))
        ms = max(0.5, float(anim.get("moveSpeed", 3.0)))
        wks = max(0.5, float(anim.get("workspaceSpeed", 7.0)))
        ls = max(0.5, float(anim.get("layerSpeed", 2.7)))
        ls_out = max(0.5, round(ls * 0.9, 2))
        wstyle = lua_escape(str(anim.get("workspaceStyle", "slide")))
        lines.append("-- === Animation Speeds ===")
        lines.append(f'hl.animation({{ leaf = "windowsIn", enabled = true, speed = {ws:.2f}, bezier = "emphasizedDecel", style = "popin 80%" }})')
        lines.append(f'hl.animation({{ leaf = "fadeIn", enabled = true, speed = {ws:.2f}, bezier = "emphasizedDecel" }})')
        lines.append(f'hl.animation({{ leaf = "windowsOut", enabled = true, speed = {ws_out:.2f}, bezier = "emphasizedDecel", style = "popin 90%" }})')
        lines.append(f'hl.animation({{ leaf = "fadeOut", enabled = true, speed = {ws_out:.2f}, bezier = "emphasizedDecel" }})')
        lines.append(f'hl.animation({{ leaf = "windowsMove", enabled = true, speed = {ms:.2f}, bezier = "emphasizedDecel", style = "slide" }})')
        lines.append(f'hl.animation({{ leaf = "layersIn", enabled = true, speed = {ls:.2f}, bezier = "emphasizedDecel", style = "popin 93%" }})')
        lines.append(f'hl.animation({{ leaf = "layersOut", enabled = true, speed = {ls_out:.2f}, bezier = "menu_accel", style = "popin 94%" }})')
        lines.append(f'hl.animation({{ leaf = "workspaces", enabled = true, speed = {wks:.2f}, bezier = "menu_decel", style = "{wstyle}" }})')
        lines.append("")

    return "\n".join(lines)


def save_state(json_str: str) -> None:
    state = json.loads(json_str)
    if "shellTransparency" in state:
        st_tr = state["shellTransparency"]
        set_shell_transparency(
            st_tr.get("enable", True),
            st_tr.get("bg", 0.35),
            st_tr.get("content", 0.55),
        )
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
    elif args[0] == "--set-anim" and len(args) >= 3:
        set_anim_live(args[1], args[2])
    elif args[0] == "--set-shell-tr" and len(args) >= 4:
        set_shell_transparency(args[1].lower() == "true", float(args[2]), float(args[3]))
    elif args[0] == "--default-apps":
        print(json.dumps(get_default_apps(), ensure_ascii=False))
    elif args[0] == "--set-default-app" and len(args) >= 3:
        print(json.dumps(set_default_app(args[1], args[2]), ensure_ascii=False))
    elif args[0] == "--save" and len(args) >= 2:
        save_state(args[1])
    elif args[0] == "--reset":
        reset_all()
    else:
        sys.exit("Usage: hypr_tweaks.py [--read | --clients | --set <k> <v> | --save <json> | --reset]")


if __name__ == "__main__":
    main()
