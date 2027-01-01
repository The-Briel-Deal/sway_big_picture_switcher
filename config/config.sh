# sway-bigpicture settings. Sourced by bash when Big Picture starts.
# Your copy lives at ~/.config/sway-bigpicture/config.sh

# Connectors to use, most preferred first (names from `swaymsg -t get_outputs`).
# HDMI-A-1 is the LG TV, DP-1 is the ASUS monitor.
OUTPUTS="HDMI-A-1,DP-1"

GAMESCOPE_ARGS=(
    -W 3840 -H 2160 -r 120
    --force-grab-cursor
    --steam
    --hdr-enabled
    --adaptive-sync
    -e -f
)

CLIENT=(steam -steamos3)
