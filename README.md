# atshell

My desktop shell for Hyprland, made with [Quickshell](https://quickshell.org): a bar that opens into a control center, a launcher, notifications, an on-screen indicator and a lock screen, all coloured by the wallpaper.

## Install

| | |
|---|---|
| Arch and based on it | yes |
| Fedora | 44 or newer |
| Ubuntu | 26.10 or newer, 26.04 has a Hyprland from before Lua configs |
| Debian | when it has Hyprland 0.55 or newer |

As your normal user:

```sh
git clone https://github.com/artemtsitronov/atshell
cd atshell
./install.sh
```

It installs the packages, fonts and wallr, copies the shell to `~/.config/quickshell/atshell`, and adds one line to `~/.config/hypr/hyprland.lua`. Files of yours that it has to replace are kept as `<file>.before-atshell`. Use `./install.sh --dry-run` to see what it would do first.

## Use

| | |
|---|---|
| `Super` | launcher: apps, files, commands, sums, web (`;` clipboard, `>` run, `?` web) |
| `Super + Space` | control center, or move the mouse to the ends of the bar |
| `Super + L` | lock |
| `setwall picture.jpg` | wallpaper and colours |
| `shufflewall` | a new wallpaper from `~/Desktop/wallpapers` every two minutes |

## Remove

Take `require("atshell")` out of `~/.config/hypr/hyprland.lua` and delete `~/.config/quickshell/atshell`.

Icons: [Material Symbols](https://github.com/google/material-design-icons) by Google, Apache License 2.0. Lyrics: [lrclib.net](https://lrclib.net).

## License

[MIT](LICENSE), except the icons, which keep their own license.
