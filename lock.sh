#!/bin/sh
# Locks the screen. The lock is its own process, so restarting the shell or
# changing the wallpaper does not touch it. Should it ever fail, hyprlock takes over.
# without its rules for passwords nobody would get back in
[ -e /etc/pam.d/hyprlock ] || [ -e /usr/lib/pam.d/hyprlock ] || exec hyprlock
exec 9>"$XDG_RUNTIME_DIR/quickshell-lock"
flock -n 9 || exit 0            # already locked
qs -p "$(dirname "$(readlink -f "$0")")/lock.qml" || hyprlock
