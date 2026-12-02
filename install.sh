#!/bin/bash
# ============================================================
# Rebuild this desktop on a fresh Arch base install.
#
#   sudo pacman -S --needed git
#   git clone https://github.com/Alchemestrum/dotfiles.git ~/dotfiles
#   cd ~/dotfiles && ./install.sh
#
# Run as your normal user (NOT root); uses sudo internally.
# Assumes the base install already has: base, linux, linux-firmware,
# amd-ucode, networkmanager, sudo, and a working network connection.
# ============================================================

set -e

DOTS="$(cd "$(dirname "$0")" && pwd)"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
info()    { echo -e "${CYAN}→ $*${NC}"; }
success() { echo -e "${GREEN}✓ $*${NC}"; }
warn()    { echo -e "${YELLOW}! $*${NC}"; }
die()     { echo -e "${RED}✗ $*${NC}"; exit 1; }

entries() { grep -vE '^\s*(#|$)' "$1"; }

[[ "$EUID" -eq 0 ]] && die "Do not run as root."
[[ ! -f /etc/arch-release ]] && die "This script is for Arch Linux only."

# Copy src to dst, keeping a one-time .bak of whatever was there.
restore() {
    local src="$1" dst="$2" sudo="$3"
    $sudo mkdir -p "$(dirname "$dst")"
    if [[ -e "$dst" && ! -e "$dst.bak" ]]; then
        $sudo cp -a "$dst" "$dst.bak"
    fi
    if [[ -d "$src" ]]; then
        $sudo mkdir -p "$dst"
        $sudo cp -a "$src/." "$dst/"
    else
        $sudo cp -a "$src" "$dst"
    fi
}

# ── 1. pacman.conf first (enables multilib for Steam/Wine/lib32 packages) ────

if [[ -f "$DOTS/system/etc/pacman.conf" ]]; then
    info "Restoring /etc/pacman.conf..."
    restore "$DOTS/system/etc/pacman.conf" /etc/pacman.conf sudo
fi

# ── 2. Repo packages ─────────────────────────────────────────────────────────

info "Updating system..."
sudo pacman -Syu --noconfirm

info "Installing repo packages..."
# Only ask for packages that still exist in the repos; report the rest.
available=$(comm -12 <(sort -u "$DOTS/packages/native.txt") <(pacman -Slq | sort -u))
gone=$(comm -23 <(sort -u "$DOTS/packages/native.txt") <(pacman -Slq | sort -u))
[[ -n "$gone" ]] && warn "No longer in the repos, skipped: $(echo $gone)"
# shellcheck disable=SC2086
sudo pacman -S --needed --noconfirm $available
success "Repo packages installed"

# ── 3. yay ───────────────────────────────────────────────────────────────────

if ! command -v yay &>/dev/null; then
    info "Building yay from the AUR..."
    tmp=$(mktemp -d)
    git clone https://aur.archlinux.org/yay.git "$tmp/yay"
    (cd "$tmp/yay" && makepkg -si --noconfirm)
    rm -rf "$tmp"
    success "yay installed"
fi

# ── 4. AUR packages (reviewed, never blind) ──────────────────────────────────

mapfile -t AUR_PKGS < <(grep -vx 'yay' "$DOTS/packages/aur.txt")
if (( ${#AUR_PKGS[@]} )); then
    echo ""
    warn "AUR packages to install (${#AUR_PKGS[@]}):"
    printf '    %s\n' "${AUR_PKGS[@]}"
    echo ""
    warn "AUR packages are user-submitted and there has been active AUR malware."
    warn "Check https://aur.archlinux.org for anything flagged/orphaned before continuing."
    read -rp "Install these now? yay will still show each PKGBUILD for review [y/N] " ans
    if [[ "$ans" =~ ^[Yy]$ ]]; then
        yay -S --needed "${AUR_PKGS[@]}" || warn "Some AUR packages failed; check the output above"
    else
        warn "Skipped AUR packages. Run later: yay -S --needed \$(grep -vx yay $DOTS/packages/aur.txt)"
    fi
fi

# ── 4b. Flatpak apps (user scope, no sudo) ───────────────────────────────────

if [[ -s "$DOTS/packages/flatpak.txt" ]] && command -v flatpak &>/dev/null; then
    info "Installing Flatpak apps (user scope)..."
    flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    while IFS= read -r app; do
        flatpak install --user -y --noninteractive flathub "$app" || warn "could not install $app"
    done < "$DOTS/packages/flatpak.txt"
    success "Flatpak apps installed"
fi

# ── 5. Dotfiles ──────────────────────────────────────────────────────────────

info "Restoring dotfiles..."
while IFS= read -r p; do
    [[ -e "$DOTS/home/$p" ]] && restore "$DOTS/home/$p" "$HOME/$p" ""
done < <(entries "$DOTS/manifest.txt")
success "Dotfiles restored (originals kept as .bak)"

# ── 6. System files (after packages, so pacman doesn't hit file conflicts) ───

info "Restoring system files..."
while IFS= read -r p; do
    [[ "$p" == /etc/pacman.conf ]] && continue
    [[ -e "$DOTS/system$p" ]] && restore "$DOTS/system$p" "$p" sudo
done < <(entries "$DOTS/system-manifest.txt")
success "System files restored"

# ── 7. Services ──────────────────────────────────────────────────────────────

info "Enabling system services..."
while IFS= read -r unit; do
    sudo systemctl enable "$unit" &>/dev/null || warn "could not enable $unit"
done < "$DOTS/services/system.txt"

info "Enabling user services..."
systemctl --user daemon-reload
while IFS= read -r unit; do
    # Skip units whose program isn't here yet (e.g. lives on an unmounted drive);
    # some of these restart forever if enabled with a missing binary.
    exe=$(grep -m1 '^ExecStart=' "$HOME/.config/systemd/user/$unit" 2>/dev/null \
          | sed -E 's/^ExecStart=//; s/ .*//; s|%h|'"$HOME"'|')
    if [[ "$unit" == *.timer || -x "$exe" ]]; then
        systemctl --user enable "$unit" &>/dev/null || warn "could not enable $unit"
    else
        warn "skipped $unit (missing $exe). Enable later: systemctl --user enable --now $unit"
    fi
done < "$DOTS/services/user.txt"
success "Services enabled"

# ── 8. Groups ────────────────────────────────────────────────────────────────

info "Restoring group membership..."
while IFS= read -r g; do
    getent group "$g" &>/dev/null && sudo usermod -aG "$g" "$USER"
done < "$DOTS/groups.txt"
success "Groups: $(tr '\n' ' ' < "$DOTS/groups.txt")"

# ── 9. Hardware-specific fixups ──────────────────────────────────────────────

info "Detecting CPU/GPU hwmon paths for eww..."
CPU_HWMON=""; GPU_HWMON=""
for name_file in /sys/class/hwmon/hwmon*/name; do
    dev=$(dirname "$name_file")
    case "$(cat "$name_file" 2>/dev/null)" in
        k10temp) CPU_HWMON="$dev/temp1_input" ;;
        amdgpu)  [[ -f "$dev/fan1_input" ]] && GPU_HWMON="$dev/temp1_input" ;;
    esac
done
YUCK="$HOME/.config/eww/eww.yuck"
if [[ -n "$CPU_HWMON" && -n "$GPU_HWMON" && -f "$YUCK" ]]; then
    sed -i -E "/defpoll cpu-temp/,/\`\)/ s|/sys/class/hwmon/hwmon[0-9]+/temp1_input|$CPU_HWMON|" "$YUCK"
    sed -i -E "/defpoll gpu-temp/,/\`\)/ s|/sys/class/hwmon/hwmon[0-9]+/temp1_input|$GPU_HWMON|" "$YUCK"
    success "eww: CPU $CPU_HWMON, GPU $GPU_HWMON"
else
    warn "Could not auto-detect hwmon paths; check eww.yuck and waybar config by hand"
fi

sudo sensors-detect --auto &>/dev/null || true

# ── Done ─────────────────────────────────────────────────────────────────────

echo ""
success "Installation complete!"
echo ""
echo -e "${YELLOW}Not in this repo on purpose. Restore these from your private backup:${NC}"
echo "  - ~/.ssh, ~/.gnupg, ~/.password-store (pass)"
echo "  - mail: ~/.mbsyncrc, ~/.msmtprc, ~/.config/neomutt"
echo "  - browser profiles (LibreWolf/Firefox/Brave): sign in to sync, or copy from backup"
echo ""
echo -e "${YELLOW}Manual steps:${NC}"
echo "  1. Add /etc/fstab entries for /mnt/vault, /mnt/archive, /mnt/vms, /mnt/warp, then: sudo mount -a"
echo "     (the wallpaper lives on /mnt/vault)"
echo "  2. Put your coordinates back in ~/.config/eww/scripts/weather.sh (LAT / LON placeholders)"
echo "  3. Check monitor names in ~/.config/hypr/hyprland.lua: hyprctl monitors"
echo "  4. Reboot (picks up groups, services and the SDDM theme), then log in via SDDM"
echo "  5. First launch: nvim (LazyVim installs plugins), betterdiscordctl install"
echo "  6. Vesktop: log in to Discord (theme, plugins and settings are already restored)"
