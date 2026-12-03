-- This file sources other files in `hyprland` and `custom` folders
-- You wanna add your stuff in files in `custom`

-- Internal stuff --
require("hyprland.lib")
require("hyprland.services")

-- Environment variables --
require("hyprland.env")
if is_file_exists(HOME .. "/.config/hypr/custom/env.lua") then
    require("custom.env")
end

-- Default configurations --
require("hyprland.execs")
require("hyprland.general")
require("hyprland.rules")
require("hyprland.colors")
require("hyprland.keybinds")

-- Custom configurations --
if is_file_exists(HOME .. "/.config/hypr/custom/execs.lua") then
    require("custom.execs")
end
if is_file_exists(HOME .. "/.config/hypr/custom/general.lua") then
    require("custom.general")
end
if is_file_exists(HOME .. "/.config/hypr/custom/rules.lua") then
    require("custom.rules")
end
if is_file_exists(HOME .. "/.config/hypr/custom/keybinds.lua") then
    require("custom.keybinds")
end

-- nwg-displays support --
if is_file_exists(HOME .. "/.config/hypr/workspaces.lua") then
    require("workspaces")
end
if is_file_exists(HOME .. "/.config/hypr/monitors.lua") then
    require("monitors")
end

-- Shell overrides --
require("hyprland.shellOverrides.main")

-- Hyprland Tweaks overrides (takes priority over defaults & shellOverrides) --
if is_file_exists(HOME .. "/.config/hypr/custom/tweaks.lua") then
    require("custom.tweaks")
end

-- >>> hyprland-infinite-desktop-v2 (auto-installed) START
-- mainMod detected/used: "SUPER"
    hl.on("hyprland.start", function()
        hl.exec_cmd("python3 ~/scripts/infinite_desktop_core.py 1.6 > /tmp/infinite-desktop.log 2>&1")
    end)

-- Infinite desktop keybinds
hl.bind("SUPER + Z", hl.dsp.focus({ workspace = "-1" }), { description = "Workspace: Previous (-1)" })
hl.bind("SUPER + X", hl.dsp.focus({ workspace = "+1" }), { description = "Workspace: Next (+1)" })
hl.bind("SUPER + SHIFT + Z", hl.dsp.window.move({ workspace = "-1" }), { description = "Window: Move to workspace -1" })
hl.bind("SUPER + SHIFT + X", hl.dsp.window.move({ workspace = "+1" }), { description = "Window: Move to workspace +1" })
hl.bind("SUPER + D", hl.dsp.exec_cmd("python3 ~/scripts/floating_tile_toggle.py"), { description = "Infinite Desktop: Toggle Float/Tile" })
hl.bind("SUPER + Left", hl.dsp.exec_cmd("python3 ~/scripts/navigate_windows.py left"), { description = "Infinite Desktop: Focus Left" })
hl.bind("SUPER + ALT + Left", hl.dsp.exec_cmd("python3 ~/scripts/move_window_tiled.py left"), { description = "Infinite Desktop: Tile Move Left" })
hl.bind("SUPER + SHIFT + Left", hl.dsp.exec_cmd("python3 ~/scripts/move_window.py left"), { repeating = true, description = "Infinite Desktop: Move Left" })
hl.bind("SUPER + CTRL + Left", hl.dsp.exec_cmd("python3 ~/scripts/resize_window.py left"), { repeating = true, description = "Infinite Desktop: Resize Left" })
hl.bind("SUPER + Right", hl.dsp.exec_cmd("python3 ~/scripts/navigate_windows.py right"), { description = "Infinite Desktop: Focus Right" })
hl.bind("SUPER + ALT + Right", hl.dsp.exec_cmd("python3 ~/scripts/move_window_tiled.py right"), { description = "Infinite Desktop: Tile Move Right" })
hl.bind("SUPER + SHIFT + Right", hl.dsp.exec_cmd("python3 ~/scripts/move_window.py right"), { repeating = true, description = "Infinite Desktop: Move Right" })
hl.bind("SUPER + CTRL + Right", hl.dsp.exec_cmd("python3 ~/scripts/resize_window.py right"), { repeating = true, description = "Infinite Desktop: Resize Right" })
hl.bind("SUPER + Up", hl.dsp.exec_cmd("python3 ~/scripts/navigate_windows.py up"), { description = "Infinite Desktop: Focus Up" })
hl.bind("SUPER + ALT + Up", hl.dsp.exec_cmd("python3 ~/scripts/move_window_tiled.py up"), { description = "Infinite Desktop: Tile Move Up" })
hl.bind("SUPER + SHIFT + Up", hl.dsp.exec_cmd("python3 ~/scripts/move_window.py up"), { repeating = true, description = "Infinite Desktop: Move Up" })
hl.bind("SUPER + CTRL + Up", hl.dsp.exec_cmd("python3 ~/scripts/resize_window.py up"), { repeating = true, description = "Infinite Desktop: Resize Up" })
hl.bind("SUPER + Down", hl.dsp.exec_cmd("python3 ~/scripts/navigate_windows.py down"), { description = "Infinite Desktop: Focus Down" })
hl.bind("SUPER + ALT + Down", hl.dsp.exec_cmd("python3 ~/scripts/move_window_tiled.py down"), { description = "Infinite Desktop: Tile Move Down" })
hl.bind("SUPER + SHIFT + Down", hl.dsp.exec_cmd("python3 ~/scripts/move_window.py down"), { repeating = true, description = "Infinite Desktop: Move Down" })
hl.bind("SUPER + CTRL + Down", hl.dsp.exec_cmd("python3 ~/scripts/resize_window.py down"), { repeating = true, description = "Infinite Desktop: Resize Down" })
-- <<< hyprland-infinite-desktop-v2 (auto-installed) END

