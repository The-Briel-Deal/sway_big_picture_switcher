#!/bin/bash
# Install or update sway-bigpicture. Run as your normal user; it calls sudo.
set -euo pipefail
cd "$(dirname "$0")"

VT=8
user=$(id -un)
libexec=/usr/local/libexec/sway-bigpicture
unit=/etc/systemd/system/sway-bigpicture.service
rule=/etc/polkit-1/rules.d/49-sway-bigpicture.rules
user_units=${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user
config=${XDG_CONFIG_HOME:-$HOME/.config}/sway-bigpicture/config.sh

[[ $EUID -ne 0 ]] || { echo "Run this as your normal user, not root." >&2; exit 1; }

if [[ ${1:-} == --uninstall ]]; then
    systemctl --user disable --now sway-bigpicture-listener.service || true
    rm -f "$user_units/sway-bigpicture-listener.service"
    systemctl --user daemon-reload
    sudo systemctl stop sway-bigpicture.service || true
    sudo rm -rf "$libexec"
    sudo rm -f /usr/local/bin/{sway-bigpicture,steamos-session-select} "$unit" "$rule"
    sudo systemctl daemon-reload
    echo "Uninstalled. Your settings are still in $config"
    exit 0
fi

/usr/bin/python3 -c 'import evdev' || { echo "Missing python-evdev" >&2; exit 1; }

render() { sed -e "s/@USER@/$user/g" -e "s/@VT@/$VT/g" "$1"; }

sudo install -Dm755 -t /usr/local/bin bin/sway-bigpicture bin/steamos-session-select
sudo install -Dm755 -t "$libexec" libexec/vt libexec/listener
render systemd/sway-bigpicture.service.in | sudo install -Dm644 /dev/stdin "$unit"
render polkit/49-sway-bigpicture.rules.in | sudo install -m644 /dev/stdin "$rule"
sudo systemctl daemon-reload

[[ -e $config ]] || install -Dm644 config/config.sh "$config"
install -Dm644 -t "$user_units" systemd/sway-bigpicture-listener.service
systemctl --user daemon-reload
systemctl --user enable sway-bigpicture-listener.service
systemctl --user restart sway-bigpicture-listener.service

echo "Installed. Hold Start+Select+B (Circle) for Big Picture, Start+Select+A (Cross) for sway."
