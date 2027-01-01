#!/bin/bash
# Exercise bin/sway-bigpicture with a fake Steam, systemctl and a throwaway HOME.
# gamescope is real but headless, so nothing touches the display.
set -u
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$tmp"' EXIT
export HOME=$tmp CALLS=$tmp/calls XDG_CONFIG_HOME=$tmp/.config
export PATH=$tmp/bin:/usr/bin
mkdir -p "$tmp"/{bin,.steam,.config/sway-bigpicture}
failed=0
check() { if "${@:2}"; then echo "ok: $1"; else echo "FAIL: $1"; failed=1; fi; }

# `steam` runs until `steam -shutdown`, unless STUBBORN is set.
cat >"$tmp/bin/steam" <<'S'
#!/bin/bash
if [[ ${1:-} == -shutdown ]]; then
    echo steam-shutdown >>"$CALLS"
    [[ -n ${STUBBORN:-} ]] || kill "$(cat "$HOME/.steam/steam.pid")"
    exit
fi
echo $$ >"$HOME/.steam/steam.pid"
echo "steam-start $*" >>"$CALLS"
while :; do sleep 0.1; done
S
cat >"$tmp/bin/systemctl" <<'S'
#!/bin/bash
[[ $1 == is-active ]] && exit 3
echo "systemctl $*" >>"$CALLS"
S
printf '#!/bin/sh\n' >"$tmp/bin/notify-send"
chmod +x "$tmp"/bin/*
cat >"$tmp/.config/sway-bigpicture/config.sh" <<'S'
GAMESCOPE_ARGS=(--backend headless -W 640 -H 480 --steam)
CLIENT=(steam -steamos3)
S

: >"$CALLS"
bin/sway-bigpicture gaming
check "no Steam: starts straight away" \
    test "$(cat "$CALLS")" == "systemctl --no-ask-password start sway-bigpicture.service"

: >"$CALLS"
steam & sleep 0.5
bin/sway-bigpicture gaming 2>/dev/null
check "running Steam quits before the unit starts" \
    test "$(cut -d' ' -f1 "$CALLS" | xargs)" == "steam-start steam-shutdown systemctl"

: >"$CALLS"
steam & sleep 0.5
STUBBORN=1 STEAM_QUIT_TIMEOUT=1 bin/sway-bigpicture gaming 2>/dev/null
check "switch aborts if Steam will not quit" test $? -ne 0
check "unit was not started" bash -c '! grep -q systemctl "$CALLS"'
kill "$(cat "$HOME/.steam/steam.pid")"; sleep 0.3

: >"$CALLS"
bin/steamos-session-select plasma
check "Switch to Desktop stops the unit without waiting" \
    test "$(cat "$CALLS")" == "systemctl --no-ask-password --no-block stop sway-bigpicture.service"

: >"$CALLS"
bin/sway-bigpicture run >"$tmp/log" 2>&1 & runner=$!
for _ in {1..50}; do grep -q steam-start "$CALLS" && break; sleep 0.2; done
check "gamescope launches Steam" grep -q "steam-start -steamos3" "$CALLS"
kill -TERM "$runner"; wait "$runner"
check "stopping quits Steam cleanly" grep -q steam-shutdown "$CALLS"
check "gamescope exited" grep -q "gamescope exited" "$tmp/log"
check "no processes left behind" bash -c '! pgrep -f "^/bin/bash $HOME/bin/steam" >/dev/null'
((failed == 0)) || cat "$tmp/log"
exit "$failed"
