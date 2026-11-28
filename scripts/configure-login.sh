#!/usr/bin/env bash
# Configure a password-protected console greeter; enable it for the next boot.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
config=/etc/greetd/config.toml
source_config="$root/system/greetd/config.toml"

if ! command -v tuigreet >/dev/null || ! command -v start-hyprland >/dev/null; then
  echo 'Login greeter not configured: install the core desktop packages first.' >&2
  exit 0
fi

# Do not silently displace another installed display manager.
if [[ -e /etc/systemd/system/display-manager.service || -L /etc/systemd/system/display-manager.service ]]; then
  manager=$(readlink -f /etc/systemd/system/display-manager.service)
  if [[ $manager != */greetd.service ]]; then
    echo "Login greeter not enabled: another display manager is configured ($manager)." >&2
    echo 'Disable that display manager first, then rerun setup.sh.' >&2
    exit 0
  fi
fi

if ! sudo test -f "$config" || ! sudo cmp -s "$source_config" "$config"; then
  if sudo test -f "$config"; then
    backup=$(sudo mktemp /etc/greetd/config.toml.arch-setup-backup.XXXXXXXX)
    sudo cp -p -- "$config" "$backup"
    echo "Previous greetd configuration backed up to: $backup"
  fi
  sudo install -Dm644 -- "$source_config" "$config"
fi

# Do not start/restart the greeter during an active session or setup run.
sudo systemctl enable greetd.service
echo 'Password login enabled for the next boot; successful login starts Hyprland.'
