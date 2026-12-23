-- The Hyprland side of the shell. install.sh puts this in ~/.config/hypr and adds
--   require("atshell")
-- to the end of hyprland.lua. Take that line out to turn it all off.

-- a tap on Super opens the launcher, whatever was on it before
hl.unbind("SUPER + SUPER_L")
hl.unbind("SUPER + SUPER_R")
hl.bind("SUPER + SUPER_L", hl.dsp.global("quickshell:launcher"), { release = true, description = "Shell: Launcher" })
hl.bind("SUPER + SUPER_R", hl.dsp.global("quickshell:launcher"), { release = true })

hl.unbind("SUPER + Space")
hl.bind("SUPER + Space", hl.dsp.global("quickshell:controlCenter"), { description = "Shell: Toggle control center" })

hl.unbind("SUPER + L")
hl.bind("SUPER + L", hl.dsp.global("quickshell:lock"), { description = "Shell: Lock the screen" })

-- shows when caps lock changes, the key itself keeps working
hl.bind("Caps_Lock", hl.dsp.global("quickshell:capsLock"), { non_consuming = true, locked = true, ignore_mods = true })

-- the launcher should just be there, without a fade from Hyprland
hl.layer_rule({ match = { namespace = "quickshell:launcher" }, no_anim = true })

hl.on("hyprland.start", function ()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    hl.exec_cmd("pidof hypridle || hypridle")
    hl.exec_cmd("pidof hyprsunset || hyprsunset --identity")       -- night light
    hl.exec_cmd("pgrep -f '^wl-paste --type text' || wl-paste --type text --watch cliphist store")
    hl.exec_cmd("pgrep -f '^wl-paste --type image' || wl-paste --type image --watch cliphist store")
    hl.exec_cmd("qs -p ~/.config/quickshell/atshell/shell.qml")
end)
