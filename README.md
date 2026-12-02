# dotfiles

My Arch Linux desktop (Hyprland + KDE Plasma): configs, package lists and a script that rebuilds the whole system from a fresh Arch base install.

## Stack

| Category | Tool |
|---|---|
| Compositor | Hyprland (Lua config) / KDE Plasma (Wayland) |
| Status bar | Waybar |
| Terminal | Kitty |
| Shell | Bash |
| Launcher | Rofi |
| Wallpaper | awww |
| Notifications | Dunst |
| Idle / lock | hypridle + hyprlock |
| Desktop widgets | eww |
| Logout menu | wlogout |
| Editor | Neovim (LazyVim) |
| File managers | Superfile, Ranger, Dolphin |
| Login screen | SDDM (custom `hacker-theme`) |

## Widgets (workspace 6)

Two eww widgets that appear only on workspace 6 and sit behind all windows:

- **System**: CPU temp, GPU temp, RAM usage with live progress bars (updates every 3s)
- **Weather**: 7-day forecast via [Open-Meteo](https://open-meteo.com) (no API key; set your coordinates in `weather.sh`)

## Layout

| Path | What it is |
|---|---|
| `manifest.txt` | Every file/dir backed up from `$HOME` |
| `system-manifest.txt` | System files backed up (`/etc/pacman.conf`, journald cap, syslog-ng, SDDM theme) |
| `home/` | Copies of the `manifest.txt` paths, mirroring `$HOME` |
| `system/` | Copies of the `system-manifest.txt` paths, mirroring `/` |
| `packages/native.txt` | Explicitly installed repo packages (`pacman -Qqen`) |
| `packages/aur.txt` | Explicitly installed AUR packages (`pacman -Qqem`) |
| `services/` | Enabled system units and my own systemd user units |
| `groups.txt` | My user's group memberships |

## Restore on a fresh Arch install

From a minimal Arch base install (base, linux, linux-firmware, amd-ucode, networkmanager, sudo) with networking up:

```bash
sudo pacman -S --needed git
git clone https://github.com/Alchemestrum/dotfiles.git ~/dotfiles
cd ~/dotfiles && ./install.sh
```

The script:

1. Restores `pacman.conf` (multilib) and updates the system
2. Installs every repo package still available (and lists any that were dropped)
3. Builds `yay`, then **shows the AUR list and asks before installing**. yay still shows each PKGBUILD for review
4. Restores dotfiles, then system files (existing files are kept as `.bak`)
5. Enables system services and user units (it skips units whose program isn't present yet)
6. Restores group membership and patches eww's hwmon paths for this hardware

It then prints the manual steps: fstab mounts, weather coordinates, monitor names and secrets.

**Never in this repo** (it's public): SSH/GPG keys, the `pass` store, mail configs, bot tokens/webhooks, browser profiles. Restore those from a private backup.

## Backing up

After changing anything:

```bash
~/dotfiles/backup.sh
cd ~/dotfiles && git add -A && git commit -m "backup: $(date +%F)" && git push
```

`backup.sh` re-copies everything in the manifests, regenerates the package, service and group lists, scrubs the weather coordinates, and runs a **secrets scan**. If it finds a key, token, password, email address or private IP, it stops before you commit. To back up something new, add its path to `manifest.txt`.
