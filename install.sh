#!/usr/bin/env bash
# Installs atshell and everything it needs on Arch Linux, Fedora (44 or newer) and
# Ubuntu (26.10 or newer) or Debian (when it has Hyprland 0.55), and what is based on them.
#
#   git clone https://github.com/artemtsitronov/atshell && cd atshell && ./install.sh
#
# Safe to run again. A file of yours that has to change is copied to
# <file>.before-atshell first, and Hyprland settings are only added to.
set -euo pipefail

usage() {
  cat <<'U'
usage: ./install.sh [options]
  -y, --yes        do not ask, take the default answers
  -n, --dry-run    only show what would happen
  --no-packages    leave the packages alone, only set up the files
  -h, --help       this text
U
}

yes=0 dry=0 packages=1
for arg in "$@"; do
  case $arg in
    -y|--yes) yes=1 ;;
    -n|--dry-run) dry=1 ;;
    --no-packages) packages=0 ;;
    -h|--help) usage; exit ;;
    *) usage >&2; exit 2 ;;
  esac
done

here="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
config="${XDG_CONFIG_HOME:-$HOME/.config}"
shell="$HOME/.config/quickshell/atshell"        # setwall and Hyprland look for it here
bin="$HOME/.local/bin"
walls="$HOME/Desktop/wallpapers"             # where shuffle takes them from
notes=()

step() { printf '\n\e[1m%s\e[0m\n' "$*"; }
say() { printf '  %s\n' "$*"; }
note() { notes+=("$*"); say "! $*"; }
die() { printf '\n\e[31m%s\e[0m\n' "$*" >&2; exit 1; }
run() { if ((dry)); then say "would run: $*"; else "$@"; fi; }
have() { command -v "$1" >/dev/null 2>&1; }
ask() {
  ((yes || dry)) && return 0
  local answer
  read -rp "  $1 [Y/n] " answer </dev/tty || return 1
  [[ ! $answer =~ ^[Nn] ]]
}

# put <from> <to> [mode]: copies a file, keeping a copy of a different one that was there
put() {
  local from=$1 to=$2 mode=${3:-644}
  if [ -e "$to" ] && cmp -s "$from" "$to"; then return; fi
  if ((dry)); then say "would write $to"; return; fi
  mkdir -p "$(dirname "$to")"
  if [ -e "$to" ] && [ ! -e "$to.before-atshell" ]; then
    cp -p "$to" "$to.before-atshell"
    say "kept your old $(basename "$to") as $to.before-atshell"
  fi
  # next to it and then moved, so nothing ever reads half a file
  install -m "$mode" "$from" "$to.new"
  mv -f "$to.new" "$to"
  say "wrote $to"
}

[ "$(id -u)" != 0 ] || die "Run this as yourself, not as root. It asks for sudo when it needs it."
[ -f "$here/shell.qml" ] || die "shell.qml is not next to install.sh. Run this from the cloned folder."

# ---------------------------------------------------------------- packages

# hyprland.lua, which all of this is written for, came with 0.55
need_hyprland=0.55
need_quickshell=0.3

# what is not packaged everywhere, straight from the people who make it
wallr_version=0.8.4
wallr_sha=b6ad0191fa65001286fca0723e44eb6a3865f1ca2a3811d2cb1c897faaa235f3
matugen_version=4.2.0
matugen_sha=a2e3b50e49ed6439999ba3c252ed04fabd98ee4e9d12e5e5dff2e66370569751
font_version=3.5.1
font_sha=04d5e8f903693f9dd13e16f867e994834e681eb3c72c0d337a770dcda09010cf

family=other distro="this system" codename=""
if [ -r /etc/os-release ]; then
  # in subshells, it sets a lot of names
  distro="$(. /etc/os-release; echo "${PRETTY_NAME:-$ID}")"
  codename="$(. /etc/os-release; echo "${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}")"
fi
if have pacman; then family=arch
elif have dnf; then family=fedora
elif have apt-get; then family=debian; fi

# newer <version> <than>: true when equal too
newer() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | sed -n 1p)" = "$2" ]; }
number() { sed -nE 's/^[^0-9]*([0-9]+(\.[0-9]+)+).*/\1/p' | sed -n 1p; }
hyprland_version() { { Hyprland --version 2>/dev/null || true; } | number; }
quickshell_version() { { qs --version 2>/dev/null || true; } | number; }

# fetch <url> <sha256> <file>
fetch() {
  curl -fL --retry 3 --progress-bar -o "$3" "$1" || return 1
  echo "$2  $3" | sha256sum -c --quiet - || { rm -f "$3"; return 1; }
}

# program_from <url> <sha256> <program>...: puts programs from a tar.gz in /usr/local/bin,
# because ~/.local/bin is not in the PATH of every login
program_from() {
  local url=$1 sha=$2 dir ok=1 name file; shift 2
  [ "$(uname -m)" = x86_64 ] || return 1
  if ((dry)); then say "would download $url"; return; fi
  dir="$(mktemp -d)"
  if fetch "$url" "$sha" "$dir/a.tar.gz" && tar xzf "$dir/a.tar.gz" -C "$dir"; then
    ok=0
    for name in "$@"; do
      file="$(find "$dir" -type f -name "$name" | sed -n 1p)"
      { [ -n "$file" ] && sudo install -Dm755 "$file" "/usr/local/bin/$name"; } || ok=1
    done
  fi
  rm -rf "$dir"
  return $ok
}

# A package is there already when its program is, whatever it came from:
# rustup for rust, quickshell-git for quickshell, and so on.
declare -A program=([quickshell]=qs [rust]=rustc [rustc]=rustc [matugen]=matugen [hyprland]=Hyprland)

common=(
  hyprland hypridle hyprlock hyprsunset hyprpicker xdg-desktop-portal-hyprland
  quickshell jq papirus-icon-theme
  pipewire wireplumber playerctl brightnessctl bluez upower
  grim slurp wf-recorder wl-clipboard cliphist
  xdg-utils xdg-user-dirs curl tar fontconfig util-linux
  foot dolphin                                        # terminal and files for the launcher
)
case $family in
  arch)
    want=("${common[@]}" qt6-wayland qt6-declarative qt6-svg qt6-imageformats matugen rust
      ttf-jetbrains-mono-nerd noto-fonts noto-fonts-emoji pipewire-pulse
      networkmanager bluez-utils power-profiles-daemon python-dbus python-gobject libnotify polkit procps-ng)
    installed() { pacman -T "$1" >/dev/null 2>&1; }
    ;;
  fedora)
    want=("${common[@]}" qt6-qtwayland qt6-qtdeclarative qt6-qtsvg qt6-qtimageformats matugen rust
      google-noto-sans-fonts google-noto-color-emoji-fonts pipewire-pulseaudio
      NetworkManager-wifi tuned-ppd python3-dbus python3-gobject libnotify polkit procps-ng xz)
    installed() { rpm -q --whatprovides "$1" >/dev/null 2>&1; }
    ;;
  debian)
    want=("${common[@]}" qt6-wayland qml6-module-qtquick qml6-module-qtquick-effects qml6-module-qtquick-shapes
      qt6-svg-plugins qt6-image-formats-plugins rustc
      fonts-noto-core fonts-noto-color-emoji pipewire-pulse
      network-manager power-profiles-daemon python3-dbus python3-gi libnotify-bin polkitd procps xz-utils)
    installed() { [ "$(dpkg-query -W -f='${db:Status-Status}' "$1" 2>/dev/null)" = installed ]; }
    ;;
esac

# drop <package>: do not install it
drop() { local keep=() name; for name in "${want[@]}"; do [ "$name" = "$1" ] || keep+=("$name"); done; want=("${keep[@]}"); }

too_old() {
  die "$distro has Hyprland ${1:-(none)}, and this needs $need_hyprland or newer. Nothing was installed. $2"
}

if ((packages)); then
  step "Packages for $distro"
  [ ! -e /run/ostree-booted ] || die "This system can not be changed with dnf (Silverblue and the like). Install the packages listed in install.sh with rpm-ostree and use --no-packages."

  # some things exclude each other, keep the one that is there
  for other in tuned-ppd tlp power-profiles-daemon; do
    if [ $family != other ] && installed $other; then drop power-profiles-daemon; drop tuned-ppd; fi
  done
  if [ $family != other ] && installed pulseaudio; then
    drop pipewire-pulse; drop pipewire-pulseaudio
    note "Your sound runs on PulseAudio. The volume controls need PipeWire, so switch to pipewire-pulse for those."
  fi

  ((dry)) || have sudo || die "This needs sudo to install packages. Set it up for your user first."

  yesflag=()
  case $family in
    arch) ((yes)) && yesflag=(--noconfirm) ;;
    fedora|debian) ((yes)) && yesflag=(-y) ;;
    *) die "I know pacman, dnf and apt, and $distro has none of them. Install the packages listed in install.sh yourself and use --no-packages." ;;
  esac

  # Hyprland first: without a new enough one the rest is no use
  current="$(hyprland_version)"
  if [ -n "$current" ] && ! newer "$current" $need_hyprland && [ $family = other ]; then too_old "$current" ""; fi
  if [ -z "$current" ] || ! newer "$current" $need_hyprland; then
    case $family in
      fedora)
        release="$(rpm -E %fedora 2>/dev/null)"
        if [[ $release =~ ^[0-9]+$ ]] && ((release < 44)); then
          die "This is Fedora $release. Hyprland $need_hyprland is built for Fedora 44 and newer, so upgrade Fedora first. Nothing was installed."
        fi ;;
      debian)
        run sudo apt-get update || note "apt-get update had errors, going on with what it knows"
        candidate="$(apt-cache policy hyprland 2>/dev/null | sed -nE 's/^ *Candidate: *([0-9]+:)?//p' | number)"
        if [ -z "$candidate" ] || ! newer "$candidate" $need_hyprland; then
          too_old "$candidate" "On Ubuntu that means 26.10 or newer. With a newer Hyprland of your own, run this again."
        fi ;;
    esac
  fi

  missing=()
  for name in "${want[@]}"; do
    installed "$name" && continue
    [ -n "${program[$name]:-}" ] && have "${program[$name]}" && continue
    missing+=("$name")
  done
  # there, but from before Lua
  if [ -n "$current" ] && ! newer "$current" $need_hyprland; then missing+=(hyprland); fi

  if ((${#missing[@]})); then
    say "missing: ${missing[*]}"
    case $family in
      arch)
        ask "Install them? This also updates the system, which Arch needs to stay consistent." || die "Nothing was changed."
        run sudo pacman -Syu --needed ${yesflag[@]+"${yesflag[@]}"} "${missing[@]}"
        ;;
      fedora)
        # Fedora itself does not have Hyprland. This one has it, Quickshell and matugen, built together
        ask "Install them? Hyprland and Quickshell come from the COPR lionheartp/Hyprland, which is not run by Fedora." || die "Nothing was changed."
        dnf copr --help >/dev/null 2>&1 || run sudo dnf install -y 'dnf-command(copr)'
        run sudo dnf copr enable -y lionheartp/Hyprland
        run sudo dnf install ${yesflag[@]+"${yesflag[@]}"} --refresh "${missing[@]}"
        ;;
      debian)
        ppa=ppa:avengemedia/danklinux
        have curl || run sudo apt-get install -y curl ca-certificates      # a fresh Ubuntu has none
        if curl -fsIL -m 15 "https://ppa.launchpadcontent.net/avengemedia/danklinux/ubuntu/dists/${codename:-none}/Release" >/dev/null 2>&1 \
          && [ -n "$codename" ] && ask "Take Quickshell and matugen from $ppa, which Quickshell's own guide points to? They are newer there."; then
          have add-apt-repository || run sudo apt-get install -y software-properties-common
          run sudo add-apt-repository -y $ppa
          run sudo apt-get update
          have matugen || missing+=(matugen)
        fi
        ask "Install them?" || die "Stopped before installing."
        run sudo apt-get install ${yesflag[@]+"${yesflag[@]}"} "${missing[@]}"
        ;;
    esac
  else
    say "everything from the repositories is there"
  fi

  if ! have matugen && [ $family = debian ]; then
    if ((dry)) || program_from "https://github.com/InioX/matugen/releases/download/v$matugen_version/matugen-$matugen_version-x86_64.tar.gz" $matugen_sha matugen; then
      say "matugen $matugen_version from GitHub"
    else die "matugen could not be installed, and the colours come from it. Install it (cargo install matugen) and run this again."; fi
  fi

  if [ $family != arch ] && [[ "$(fc-list 2>/dev/null)" != *"JetBrainsMono Nerd Font"* ]]; then
    fonts="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/JetBrainsMonoNerd"
    if ((dry)); then say "would download the JetBrainsMono Nerd Font to $fonts"
    else
      dir="$(mktemp -d)"
      if fetch "https://github.com/ryanoasis/nerd-fonts/releases/download/v$font_version/JetBrainsMono.tar.xz" $font_sha "$dir/font.tar.xz" \
        && mkdir -p "$fonts" && tar xJf "$dir/font.tar.xz" -C "$fonts" && fc-cache -f "$fonts"; then say "font in $fonts"
      else note "The font could not be downloaded. Get JetBrainsMono from nerdfonts.com."; fi
      rm -rf "$dir"
    fi
  fi

  if have wallr; then
    say "wallr is there"
  elif ask "Install wallr? It animates the wallpaper."; then
    fail="wallr could not be installed. The shell draws the wallpaper itself, without the animation."
    if [ $family != arch ]; then
      if program_from "https://github.com/programmersd21/wallr/releases/download/v$wallr_version/wallr-linux-amd64.tar.gz" $wallr_sha wallr wallr-daemon; then
        say "wallr $wallr_version from GitHub"
      else note "$fail"; fi
    else
      helper=""
      for h in paru yay; do have $h && { helper=$h; break; }; done
      if [ -n "$helper" ]; then
        run "$helper" -S --needed ${yesflag[@]+"${yesflag[@]}"} wallr-bin || note "$fail"
      elif ((dry)); then
        say "would build wallr-bin from the AUR with makepkg"
      else
        build="$(mktemp -d)"
        # makepkg needs these
        if { { have git && have fakeroot; } || sudo pacman -S --needed --noconfirm git base-devel; } \
          && git clone -q --depth 1 https://aur.archlinux.org/wallr-bin.git "$build/wallr-bin" \
          && (cd "$build/wallr-bin" && makepkg -si --needed --noconfirm); then say "installed wallr"
        else note "$fail"; fi
        rm -rf "$build"
      fi
    fi
  fi
fi

# rustup comes without a compiler until one is chosen
if have rustup && ! rustc --version >/dev/null 2>&1; then
  if ((packages)); then run rustup default stable || note "rustup could not get a compiler. Run: rustup default stable"
  else note "Rust has no compiler yet. Run: rustup default stable"; fi
fi

# ---------------------------------------------------------------- services

if ((packages)) && have systemctl && [ -d /run/systemd/system ]; then
  step "Services"
  on() { systemctl is-enabled -q "$1" 2>/dev/null || { run sudo systemctl enable --now "$1" && say "started $1"; } || note "$1 could not be started"; }
  on bluetooth.service
  # two of these at once fight over the same hardware
  other=""
  for unit in iwd systemd-networkd connman dhcpcd; do systemctl is-active -q $unit && other=$unit; done
  if [ -n "$other" ] && ! systemctl is-active -q NetworkManager; then
    note "$other runs your network, so NetworkManager stays off. The Wi-Fi page needs NetworkManager."
  else on NetworkManager.service; fi
  exists() { systemctl cat "$1" >/dev/null 2>&1; }
  if systemctl is-active -q tlp; then
    note "tlp manages power, so the power mode tile does nothing."
  elif exists tuned-ppd.service; then on tuned-ppd.service      # the same thing, on Fedora
  elif exists power-profiles-daemon.service; then on power-profiles-daemon.service; fi
fi

# ---------------------------------------------------------------- the shell

step "Shell"
if [ "$here" = "$(readlink -f "$shell" 2>/dev/null)" ]; then
  say "already in $shell"
elif [ -d "$shell" ] && diff -rq -x .git -x colors.json -x .qmlls.ini "$here" "$shell" >/dev/null 2>&1; then
  say "$shell is up to date"
else
  if [ -e "$shell" ]; then
    ask "$shell exists. Move it aside and install this one?" || die "Stopped, your $shell is untouched."
    old="$shell.before-$(date +%Y%m%d-%H%M%S)"
    run mv "$shell" "$old"
    say "moved the old one to $old"
  fi
  run mkdir -p "$(dirname "$shell")"
  run cp -r "$here" "$shell"
  # the palette it had
  if [ -n "${old:-}" ] && [ -f "$old/colors.json" ]; then run cp "$old/colors.json" "$shell/colors.json"; fi
  say "copied to $shell"
fi
run chmod +x "$shell/lock.sh" "$shell/install.sh"

put "$here/extras/bin/setwall" "$bin/setwall" 755
put "$here/extras/bin/shufflewall" "$bin/shufflewall" 755
case ":$PATH:" in *":$bin:"*) ;; *) note "$bin is not in your PATH, so call setwall as ~/.local/bin/setwall or add it." ;; esac

# ---------------------------------------------------------------- hyprland

step "Hyprland"
lua="$config/hypr/hyprland.lua"
line='require("atshell")'
if [ ! -e "$lua" ] && [ -e "$config/hypr/hyprland.conf" ]; then
  # a new hyprland.lua would win from the .conf and hide all of it
  note "You use hyprland.conf. The shell's settings are for hyprland.lua: see $shell/extras/hypr/atshell.lua and add them by hand."
else
  put "$here/extras/hypr/atshell.lua" "$config/hypr/atshell.lua"
  if [ ! -e "$lua" ]; then
    if ((dry)); then say "would write $lua from Hyprland's example"
    elif [ -f /usr/share/hypr/hyprland.lua ]; then
      mkdir -p "$config/hypr"
      # Hyprland's own example, with a terminal that is installed
      sed -E 's/^(local terminal *= *)"[^"]*"/\1"foot"/; s/^(local menu *= *)"[^"]*"/\1"hyprctl dispatch '"'hl.dsp.global(\\\\\"quickshell:launcher\\\\\")'"'"/' \
        /usr/share/hypr/hyprland.lua >"$lua"
      fresh=1
      printf '\n-- icons for the shell and the launcher\nhl.env("QS_ICON_THEME", "Papirus-Dark")\n' >>"$lua"
      say "wrote $lua from Hyprland's example (Super + Q terminal, Super + C close, Super + E files)"
    else
      put "$here/extras/hypr/start.lua" "$lua"
      fresh=1
      printf '\n-- icons for the shell and the launcher\nhl.env("QS_ICON_THEME", "Papirus-Dark")\n' >>"$lua"
      say "a small one: Super + Q terminal, Super + C close, Super + E files, Super + M leave"
    fi
  fi
  if [ -f "$lua" ] && grep -qE '^[^-]*require\("atshell"\)' "$lua"; then
    say "hyprland.lua already loads the shell"
  elif ((dry)); then
    say "would add $line to $lua"
  else
    ((${fresh:-0})) || [ -e "$lua.before-atshell" ] || cp -p "$lua" "$lua.before-atshell"
    printf '\n-- the shell: shortcuts, autostart\n%s\n' "$line" >>"$lua"
    say "added $line to hyprland.lua"
  fi
fi
others="$({ grep -rhE --include='*.lua' '^[^-]*exec_cmd' "$config/hypr" 2>/dev/null || true; } \
  | { grep -oE '\b(waybar|dunst|mako|swaync|hyprpanel|qs -c [^" ;&|]+)' || true; } | sort -u | paste -sd, | sed 's/,/, /g')"
[ -z "$others" ] || note "Hyprland also starts: $others. Two bars or notification programs get in each other's way, so take the old one out."
if [ -e "$config/hypr/hypridle.conf" ]; then
  say "kept your hypridle.conf"
else
  put "$here/extras/hypr/hypridle.conf" "$config/hypr/hypridle.conf"
fi

# ---------------------------------------------------------------- finishing

step "Files"
if ((!dry)) && have xdg-user-dirs-update; then xdg-user-dirs-update || true; fi
if have xdg-mime && [ -z "$(xdg-mime query default inode/directory 2>/dev/null)" ] && [ -f /usr/share/applications/org.kde.dolphin.desktop ]; then
  run xdg-mime default org.kde.dolphin.desktop inode/directory
  say "folders open in Dolphin"
fi

pictures() { find "$walls" -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) 2>/dev/null | sort; }
run mkdir -p "$walls"
if [ -z "$(pictures)" ]; then
  found=0
  for picture in /usr/share/hypr/wall[0-9].png; do
    [ -f "$picture" ] || continue
    run cp "$picture" "$walls/hyprland-$(basename "$picture")"
    found=1
  done
  if ((found)); then say "put Hyprland's own wallpapers in $walls, add yours there"
  else say "add your wallpapers to $walls"; fi
fi

# the finder, so the first launcher search does not wait for the compiler
if have rustc && ((!dry)); then
  test_dir="$(mktemp -d)"
  if rustc -O -o "$test_dir/finder" "$shell/finder/finder.rs" 2>"$test_dir/log"; then say "the file finder builds"
  else note "The file finder does not build, so the launcher will not find files: $(tail -n1 "$test_dir/log")"; fi
  rm -rf "$test_dir"
fi

step "Colours"
if [ -f "$shell/colors.json" ]; then
  say "kept the palette and wallpaper you have"
elif ((dry)); then
  say "would take the palette from the first wallpaper"
else
  first="$(pictures)"
  first="${first%%$'\n'*}"
  # only the colours: the shell and wallr start with Hyprland
  if [ -n "$first" ] && SETWALL_START=0 QS_DIR="$shell" "$shell/extras/bin/setwall" "$first" >/dev/null; then say "palette from $(basename "$first")"
  else note "No palette yet. Run: setwall /path/to/picture"; fi
fi

# ---------------------------------------------------------------- check

step "Check"
bad=0
if ((!dry)); then
  for c in qs Hyprland hypridle hyprlock hyprsunset hyprpicker matugen jq rustc wpctl playerctl brightnessctl nmcli bluetoothctl pgrep curl \
           grim slurp wf-recorder wl-copy cliphist notify-send xdg-open foot python3 flock; do
    have $c || { note "missing program: $c"; bad=1; }
  done
  python3 -c 'import dbus, gi' 2>/dev/null || { note "missing python modules dbus and gi, Bluetooth pairing needs them"; bad=1; }
  if have fc-list && [[ "$(fc-list)" != *"JetBrainsMono Nerd Font"* ]]; then note "missing font: JetBrainsMono Nerd Font"; bad=1; fi
  v="$(hyprland_version)"
  if [ -n "$v" ] && ! newer "$v" $need_hyprland; then note "Hyprland $v is too old, this needs $need_hyprland"; bad=1; fi
  v="$(quickshell_version)"
  if [ -n "$v" ] && ! newer "$v" $need_quickshell; then note "Quickshell $v is too old, this needs $need_quickshell"; bad=1; fi
  if [ ! -e /etc/pam.d/hyprlock ] && [ ! -e /usr/lib/pam.d/hyprlock ]; then note "No /etc/pam.d/hyprlock, so locking uses hyprlock itself instead of the shell's lock screen."; fi
  [ -f "$shell/icons/wifi.svg" ] || { note "missing icons in $shell/icons"; bad=1; }
  ((bad)) || say "all programs, fonts and icons are there"
fi

step "$( ((dry)) && echo 'Nothing was changed.' || { ((bad)) && echo 'Done, but something is missing.' || echo 'Done.'; } )"
if ((${#notes[@]})); then printf '  - %s\n' "${notes[@]}"; fi
if ((!dry)); then
  if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then say "Log out and in again to start the shell."
  else say "Start Hyprland to see it: start-hyprland"; fi
  say "Super: launcher   Super + Space: control center   Super + L: lock   setwall <picture>: wallpaper and colours"
fi
exit $bad
