#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN_DIR="$HOME/.local/bin"
removed=0
kept=0

remove_repo_link() {
    local target="$1"
    if [[ -L "$target" ]]; then
        local resolved
        resolved="$(readlink -f -- "$target" 2>/dev/null || true)"
        case "$resolved" in
            "$REPO_DIR"/*)
                rm -- "$target"
                printf 'Removed Pulse link: %s\n' "$target"
                removed=$((removed + 1))
                ;;
            *)
                printf 'Kept unrelated symlink: %s\n' "$target"
                kept=$((kept + 1))
                ;;
        esac
    fi
}

for source in "$REPO_DIR/.config"/*; do
    [[ -e "$source" ]] || continue
    remove_repo_link "$CONFIG_DIR/$(basename "$source")"
done

for source in "$REPO_DIR/local/bin"/*; do
    [[ -f "$source" ]] || continue
    remove_repo_link "$BIN_DIR/$(basename "$source")"
done

session_file="/usr/share/wayland-sessions/pulse.desktop"
if [[ -f "$session_file" ]] && grep -q '^Exec=/usr/local/bin/pulse-session

timer_link="$CONFIG_DIR/systemd/user/timers.target.wants/pulse-update.timer"
if [[ -L "$timer_link" ]] && [[ "$(readlink "$timer_link")" == "../pulse-update.timer" ]]; then
    rm -- "$timer_link"
    printf 'Removed Pulse update timer enablement.\n'
    removed=$((removed + 1))
fi

for managed_file in \
    "$CONFIG_DIR/environment.d/90-pulse.conf" \
    "$CONFIG_DIR/autostart/pulse-nm-applet.desktop"; do
    if [[ -f "$managed_file" ]] && grep -Eq 'Pulse|DESKTOP_SESSION=pulse' "$managed_file"; then
        rm -- "$managed_file"
        printf 'Removed Pulse-managed file: %s\n' "$managed_file"
        removed=$((removed + 1))
    fi
done

if command -v systemctl >/dev/null 2>&1 && [[ -n "${XDG_RUNTIME_DIR:-}" ]]; then
    systemctl --user disable --now pulse-update.timer >/dev/null 2>&1 || true
    systemctl --user daemon-reload >/dev/null 2>&1 || true
fi

printf '\nPulse uninstall finished. Removed %d managed entries; kept %d unrelated links.\n' "$removed" "$kept"
printf 'Backups, logs, screenshots, packages, and NetworkManager settings were left untouched.\n'
printf 'Remove the repository manually when you no longer need it: %s\n' "$REPO_DIR"
 "$session_file" && grep -q '^Name=Pulse Ghost

timer_link="$CONFIG_DIR/systemd/user/timers.target.wants/pulse-update.timer"
if [[ -L "$timer_link" ]] && [[ "$(readlink "$timer_link")" == "../pulse-update.timer" ]]; then
    rm -- "$timer_link"
    printf 'Removed Pulse update timer enablement.\n'
    removed=$((removed + 1))
fi

for managed_file in \
    "$CONFIG_DIR/environment.d/90-pulse.conf" \
    "$CONFIG_DIR/autostart/pulse-nm-applet.desktop"; do
    if [[ -f "$managed_file" ]] && grep -q 'Pulse' "$managed_file"; then
        rm -- "$managed_file"
        printf 'Removed Pulse-managed file: %s\n' "$managed_file"
        removed=$((removed + 1))
    fi
done

if command -v systemctl >/dev/null 2>&1 && [[ -n "${XDG_RUNTIME_DIR:-}" ]]; then
    systemctl --user disable --now pulse-update.timer >/dev/null 2>&1 || true
    systemctl --user daemon-reload >/dev/null 2>&1 || true
fi

printf '\nPulse uninstall finished. Removed %d managed entries; kept %d unrelated links.\n' "$removed" "$kept"
printf 'Backups, logs, screenshots, packages, and NetworkManager settings were left untouched.\n'
printf 'Remove the repository manually when you no longer need it: %s\n' "$REPO_DIR"
 "$session_file"; then
    sudo rm -- "$session_file"
    printf 'Removed Pulse display-manager session entry.\n'
    removed=$((removed + 1))
fi

session_launcher="/usr/local/bin/pulse-session"
if [[ -L "$session_launcher" ]] && [[ "$(readlink -f -- "$session_launcher" 2>/dev/null || true)" == "$REPO_DIR/local/bin/pulse-session" ]]; then
    sudo rm -- "$session_launcher"
    printf 'Removed Pulse system launcher link.\n'
    removed=$((removed + 1))
fi

timer_link="$CONFIG_DIR/systemd/user/timers.target.wants/pulse-update.timer"
if [[ -L "$timer_link" ]] && [[ "$(readlink "$timer_link")" == "../pulse-update.timer" ]]; then
    rm -- "$timer_link"
    printf 'Removed Pulse update timer enablement.\n'
    removed=$((removed + 1))
fi

for managed_file in \
    "$CONFIG_DIR/environment.d/90-pulse.conf" \
    "$CONFIG_DIR/autostart/pulse-nm-applet.desktop"; do
    if [[ -f "$managed_file" ]] && grep -q 'Pulse' "$managed_file"; then
        rm -- "$managed_file"
        printf 'Removed Pulse-managed file: %s\n' "$managed_file"
        removed=$((removed + 1))
    fi
done

if command -v systemctl >/dev/null 2>&1 && [[ -n "${XDG_RUNTIME_DIR:-}" ]]; then
    systemctl --user disable --now pulse-update.timer >/dev/null 2>&1 || true
    systemctl --user daemon-reload >/dev/null 2>&1 || true
fi

printf '\nPulse uninstall finished. Removed %d managed entries; kept %d unrelated links.\n' "$removed" "$kept"
printf 'Backups, logs, screenshots, packages, and NetworkManager settings were left untouched.\n'
printf 'Remove the repository manually when you no longer need it: %s\n' "$REPO_DIR"
