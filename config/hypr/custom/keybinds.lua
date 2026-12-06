hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )
hl.bind("SUPER + Comma", hl.dsp.exec_cmd("python3 ~/scripts/hypr_tweaks.py"), { description = "App: Hyprland Tweaks" })
hl.bind("SUPER + SHIFT + D", hl.dsp.exec_cmd("qs -c end4-pC ipc call showcase toggle"), { description = "Showcase: Toggle Sidebars, Media & Clock" })
