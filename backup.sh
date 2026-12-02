#!/bin/bash
# ============================================================
# Snapshot this machine into the dotfiles repo.
#   - copies every path in manifest.txt        -> home/
#   - copies every path in system-manifest.txt -> system/
#   - regenerates package, service and group lists
#   - runs a secrets scan (this repo is PUBLIC)
# Run it whenever you change something you want to keep, then commit + push.
# ============================================================

set -e
DOTS="$(cd "$(dirname "$0")" && pwd)"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
info()    { echo -e "${CYAN}→ $*${NC}"; }
success() { echo -e "${GREEN}✓ $*${NC}"; }
warn()    { echo -e "${YELLOW}! $*${NC}"; }
die()     { echo -e "${RED}✗ $*${NC}"; exit 1; }

# Read a manifest, skipping comments and blank lines.
entries() { grep -vE '^\s*(#|$)' "$1"; }

# ── 1. Dotfiles ──────────────────────────────────────────────────────────────

info "Copying dotfiles..."
rm -rf "$DOTS/home"
while IFS= read -r p; do
    if [[ -e "$HOME/$p" ]]; then
        mkdir -p "$DOTS/home/$(dirname "$p")"
        cp -a "$HOME/$p" "$DOTS/home/$p"
    else
        warn "missing, skipped: ~/$p"
    fi
done < <(entries "$DOTS/manifest.txt")

# Don't nest other git repos (e.g. a plugin checkout) inside this one.
find "$DOTS/home" -name .git -prune -exec rm -rf {} +

# Scrub the weather location; install.sh reminds you to put yours back.
WEATHER="$DOTS/home/.config/eww/scripts/weather.sh"
[[ -f "$WEATHER" ]] && sed -i -E 's/latitude=[-0-9.]+&longitude=[-0-9.]+/latitude=LAT\&longitude=LON/' "$WEATHER"

success "Dotfiles copied"

# ── 2. System files ──────────────────────────────────────────────────────────

info "Copying system files..."
rm -rf "$DOTS/system"
while IFS= read -r p; do
    if [[ -r "$p" ]]; then
        mkdir -p "$DOTS/system$(dirname "$p")"
        cp -a "$p" "$DOTS/system$p"
    else
        warn "missing or unreadable, skipped: $p"
    fi
done < <(entries "$DOTS/system-manifest.txt")
success "System files copied"

# ── 3. Package, service and group lists ──────────────────────────────────────

info "Recording packages, services and groups..."
mkdir -p "$DOTS/packages" "$DOTS/services"

# Explicitly installed only; dependencies get pulled in automatically.
pacman -Qqen                          > "$DOTS/packages/native.txt"
pacman -Qqem | { grep -v -- "-debug$" || true; } > "$DOTS/packages/aur.txt"

# User-scope Flatpak apps (e.g. Vesktop); installed without sudo by install.sh.
flatpak list --user --app --columns=application 2>/dev/null > "$DOTS/packages/flatpak.txt" || true

# Enabled system units = symlinks in *.wants dirs, plus the display manager alias.
{
    find /etc/systemd/system -path '*.wants/*' -type l -printf '%f\n'
    dm=$(readlink /etc/systemd/system/display-manager.service 2>/dev/null) && basename "$dm"
} | sort -u > "$DOTS/services/system.txt"

# Only units you wrote yourself (~/.config/systemd/user), not distro defaults.
find "$HOME/.config/systemd/user" -path '*.wants/*' -type l -printf '%f\n' 2>/dev/null \
    | sort -u > "$DOTS/services/user.txt"

id -nG | tr " " "\n" | { grep -vx "$(id -un)" || true; } > "$DOTS/groups.txt"

success "$(wc -l < "$DOTS/packages/native.txt") repo packages, $(wc -l < "$DOTS/packages/aur.txt") AUR packages, $(wc -l < "$DOTS/packages/flatpak.txt") Flatpaks,$(wc -l < "$DOTS/services/system.txt") system units, $(wc -l < "$DOTS/services/user.txt") user units"

# ── 4. Secrets scan ──────────────────────────────────────────────────────────

info "Scanning for secrets (repo is public)..."

SECRET_PATTERNS='BEGIN [A-Z ]*PRIVATE KEY|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_|sk-[A-Za-z0-9_-]{20,}|xox[abpr]-|AKIA[0-9A-Z]{16}|discord(app)?\.com/api/webhooks|(password|passwd|api[_-]?key|secret)[[:space:]]*[:=][[:space:]]*[^[:space:]]{6,}|latitude=[-0-9]'
EMAIL_PATTERN='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
IP_PATTERN='\b(10\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}|192\.168\.[0-9]{1,3}\.[0-9]{1,3}|172\.(1[6-9]|2[0-9]|3[01])\.[0-9]{1,3}\.[0-9]{1,3})\b'
# Known-safe matches: vpnbrowser's own namespace subnet + Proton's public DNS,
# and generic addresses found in upstream LICENSE/README files.
ALLOW='passwordField\.text|10\.200\.200\.[0-9]+|10\.2\.0\.1\b|noreply|@users\.noreply|example\.(com|org)|with\.rezky@gmail\.com'

hits=$(
    {
        grep -rnIiE  "$SECRET_PATTERNS" "$DOTS/home" "$DOTS/system" 2>/dev/null
        grep -rnIoE  "$EMAIL_PATTERN"   "$DOTS/home" "$DOTS/system" 2>/dev/null
        grep -rnIoE  "$IP_PATTERN"      "$DOTS/home" "$DOTS/system" 2>/dev/null
    } | grep -vE "$ALLOW" | sed "s|$DOTS/||" | sort -u
) || true

if [[ -n "$hits" ]]; then
    echo "$hits"
    die "Possible secrets/personal data found above. Fix or allowlist (ALLOW in backup.sh) before committing."
fi
success "Secrets scan clean"

# ── Done ─────────────────────────────────────────────────────────────────────

echo ""
git -C "$DOTS" status --short | head -40
echo ""
success "Backup complete. Review, then commit and push:"
echo "    cd $DOTS && git add -A && git commit -m 'backup: $(date +%F)' && git push"
