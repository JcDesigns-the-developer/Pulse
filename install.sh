#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}"
BACKUP_DIR="$STATE_DIR/pulse/backups/$(date +%Y%m%d-%H%M%S)"
PULSE_VERSION="3.1.0"

packages=()
while IFS= read -r pkg; do
    [[ -n "$pkg" && "$pkg" != \#* ]] && packages+=("$pkg")
done < "$REPO_DIR/packages.txt"

dry_run=false
if [[ "${1:-}" == "--dry-run" || "${1:-}" == "-n" ]]; then
    dry_run=true
fi

printf '== Pulse Ghost %s ==\nReadable dotfiles. Simple installer.\n\n' "$PULSE_VERSION"

if ! command -v pacman >/dev/null 2>&1; then
    echo "Pulse currently targets Arch Linux / EndeavourOS." >&2
    exit 1
fi

if [[ "$dry_run" == true ]]; then
    echo "DRY RUN - nothing will be changed."
    printf '\nPackages:\n'
    printf '  + %s\n' "${packages[@]}"
    printf '\nConfig source:\n  %s\n' "$REPO_DIR/.config"
    printf 'Local commands:\n  %s\n' "$REPO_DIR/local/bin"
    printf '\nWould link:\n'
    for source in "$REPO_DIR/.config"/*; do
        [[ -e "$source" ]] || continue
        printf '  %s -> %s\n' "$CONFIG_DIR/$(basename "$source")" "$source"
    done
    printf '  %s/* -> %s/*\n' "$HOME/.local/bin" "$REPO_DIR/local/bin"
    printf 'Would install session: %s\n' "/usr/share/wayland-sessions/pulse.desktop"
    exit 0
fi

sudo pacman -Syu --needed "${packages[@]}"

mkdir -p "$BACKUP_DIR" "$STATE_DIR/pulse" "$HOME/.local/bin"

backup_path() {
    local target="$1"
    [[ -e "$target" || -L "$target" ]] || return 0
    mkdir -p "$(dirname "$BACKUP_DIR/$target")"
    mv -- "$target" "$BACKUP_DIR/$target"
}

link_path() {
    local source="$1"
    local target="$2"

    if [[ -L "$target" && "$(readlink -f -- "$target" 2>/dev/null || true)" == "$(readlink -f -- "$source")" ]]; then
        return 0
    fi

    backup_path "$target"
    mkdir -p "$(dirname "$target")"
    ln -s -- "$source" "$target"
}

# The repository remains the source of truth for all dotfiles and commands.
for source in "$REPO_DIR/.config"/*; do
    [[ -e "$source" ]] || continue
    [[ "$(basename "$source")" == "systemd" ]] && continue
    link_path "$source" "$CONFIG_DIR/$(basename "$source")"
done

# Keep the systemd config directory real: systemctl writes timer enablement
# symlinks inside it, and those must never dirty the dotfiles checkout.
systemd_config="$CONFIG_DIR/systemd"
if [[ -L "$systemd_config" ]] &&
   [[ "$(readlink -f -- "$systemd_config" 2>/dev/null || true)" == "$REPO_DIR/.config/systemd" ]]; then
    backup_path "$systemd_config"
elif [[ -e "$systemd_config" && ! -d "$systemd_config" ]]; then
    backup_path "$systemd_config"
fi
legacy_timer_link="$REPO_DIR/.config/systemd/user/timers.target.wants/pulse-update.timer"
if [[ -L "$legacy_timer_link" ]] && [[ "$(readlink "$legacy_timer_link")" == "../pulse-update.timer" ]]; then
    rm -- "$legacy_timer_link"
    rmdir "$REPO_DIR/.config/systemd/user/timers.target.wants" 2>/dev/null || true
fi
mkdir -p "$systemd_config/user"
for source in "$REPO_DIR/.config/systemd/user"/*; do
    [[ -f "$source" ]] || continue
    link_path "$source" "$systemd_config/user/$(basename "$source")"
done

for source in "$REPO_DIR/local/bin"/*; do
    [[ -f "$source" ]] || continue
    chmod +x "$source"
    link_path "$source" "$HOME/.local/bin/$(basename "$source")"
done
find "$REPO_DIR/.config/hypr/scripts" -maxdepth 1 -type f -exec chmod +x {} +

add_path_line() {
    local file="$1"
    touch "$file"
    grep -qxF 'export PATH="$HOME/.local/bin:$PATH"' "$file" 2>/dev/null || \
        printf '\n# Pulse local commands\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$file"
}

add_path_line "$HOME/.bashrc"
if [[ -f "$HOME/.zshrc" || "${SHELL:-}" == */zsh ]]; then
    add_path_line "$HOME/.zshrc"
fi

# Install a discoverable system-wide Wayland session for SDDM and other display managers.
sudo install -d /usr/local/bin /usr/share/wayland-sessions "$BACKUP_DIR/system"

launcher="/usr/local/bin/pulse-session"
if [[ -e "$launcher" || -L "$launcher" ]]; then
    if [[ -d "$launcher" && ! -L "$launcher" ]]; then
        echo "Refusing to replace directory at $launcher." >&2
        exit 1
    fi
    if [[ "$(readlink -f -- "$launcher" 2>/dev/null || true)" != "$REPO_DIR/local/bin/pulse-session" ]]; then
        sudo cp -a -- "$launcher" "$BACKUP_DIR/system/pulse-session"
        sudo chown "$(id -u):$(id -g)" "$BACKUP_DIR/system/pulse-session"
        sudo rm -- "$launcher"
    fi
fi
sudo ln -sfn -- "$REPO_DIR/local/bin/pulse-session" "$launcher"

session_file="/usr/share/wayland-sessions/pulse.desktop"
if [[ -e "$session_file" || -L "$session_file" ]]; then
    if [[ -d "$session_file" && ! -L "$session_file" ]]; then
        echo "Refusing to replace directory at $session_file." >&2
        exit 1
    fi
    if [[ -L "$session_file" ]] ||
       ! grep -q '^Exec=/usr/local/bin/pulse-session$' "$session_file" 2>/dev/null ||
       ! grep -q '^Name=Pulse Ghost$' "$session_file" 2>/dev/null; then
        sudo cp -a -- "$session_file" "$BACKUP_DIR/system/pulse.desktop"
        sudo chown "$(id -u):$(id -g)" "$BACKUP_DIR/system/pulse.desktop"
        sudo rm -- "$session_file"
    fi
fi
sudo install -m 644 "$REPO_DIR/session/pulse.desktop" "$session_file"

mkdir -p "$HOME/Pictures/Screenshots" "$CONFIG_DIR/environment.d"
cat > "$CONFIG_DIR/environment.d/90-pulse.conf" <<'EOF'
XDG_SESSION_TYPE=wayland
XDG_CURRENT_DESKTOP=Hyprland
DESKTOP_SESSION=pulse
MOZ_ENABLE_WAYLAND=1
ELECTRON_OZONE_PLATFORM_HINT=auto
EOF

if command -v starship >/dev/null 2>&1; then
    grep -qxF 'eval "$(starship init bash)"' "$HOME/.bashrc" 2>/dev/null || \
        printf '\neval "$(starship init bash)"\n' >> "$HOME/.bashrc"
    if [[ -f "$HOME/.zshrc" || "${SHELL:-}" == */zsh ]]; then
        touch "$HOME/.zshrc"
        grep -qxF 'eval "$(starship init zsh)"' "$HOME/.zshrc" 2>/dev/null || \
            printf '\neval "$(starship init zsh)"\n' >> "$HOME/.zshrc"
    fi
fi

autostart_dir="$CONFIG_DIR/autostart"
mkdir -p "$autostart_dir"
cat > "$autostart_dir/pulse-nm-applet.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Pulse Network Applet
Exec=nm-applet --indicator
Terminal=false
X-GNOME-Autostart-enabled=true
EOF

timer_dir="$systemd_config/user/timers.target.wants"
mkdir -p "$timer_dir"
ln -sfn ../pulse-update.timer "$timer_dir/pulse-update.timer"

if [[ -n "${XDG_RUNTIME_DIR:-}" && -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
    systemctl --user daemon-reload || true
    systemctl --user enable --now pulse-update.timer || true
    systemctl --user enable --now pipewire.service pipewire-pulse.service wireplumber.service || true
else
    echo "Skipping immediate user-systemd activation: no user D-Bus session is available."
fi

sudo systemctl enable --now NetworkManager.service || true

cat <<EOF

Pulse Ghost $PULSE_VERSION installed.
Backup: $BACKUP_DIR

Repository is the source of truth:
  $CONFIG_DIR/*       -> $REPO_DIR/.config/*
  $HOME/.local/bin/*  -> $REPO_DIR/local/bin/*

The Pulse session is installed at:
  /usr/share/wayland-sessions/pulse.desktop

Commands:
  pulse
  pulse start
  pulse doctor
  pulse update
  pulse fix
  pulse fix/update

Log out and select "Pulse Ghost" from your display manager.
EOF
