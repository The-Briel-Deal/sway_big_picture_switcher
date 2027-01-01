# sway-bigpicture

Switch between sway and Steam Big Picture on embedded gamescope from a controller.

| Hold for half a second | Result |
| --- | --- |
| Start + Select + B (Circle) | Steam Big Picture |
| Start + Select + A (Cross) | Back to sway |

On DualSense, Start is Options and Select is Create. The same switches are
available as `sway-bigpicture gaming` and `sway-bigpicture desktop`, and Steam's
Power > Switch to Desktop also returns to sway.

## Install

Needs `gamescope`, `steam` and `python-evdev`. Your user must be in the `input` group.

    ./install.sh              # also updates an existing install
    ./install.sh --uninstall

Settings (display, resolution, gamescope flags) are in
`~/.config/sway-bigpicture/config.sh` and apply the next time Big Picture starts.

## How it works

- `sway-bigpicture-listener.service` (user unit) watches controllers in both modes.
- `sway-bigpicture.service` (system unit) runs gamescope as your user in its own
  login session on VT 8. Sway stays running, paused, on its own VT.
- Steam allows one instance, so a copy running in sway is asked to quit first. If
  it has not quit after 20 seconds the switch is cancelled.
- Switching back quits Steam, **including any running game**, then returns to sway's
  VT. The same happens if gamescope crashes or you exit Steam from its menu.
- Steam's Switch to Desktop runs `steamos-session-select`, a SteamOS command that
  this project provides in `/usr/local/bin`.
- A polkit rule lets your user start and stop that one unit without a password.

## Troubleshooting

    journalctl -b -u sway-bigpicture.service
    journalctl --user -b -u sway-bigpicture-listener.service

If the screen is stuck, Ctrl+Alt+F2 (or whichever VT sway is on) goes back to sway.

## Tests

    tests/test_listener.py & tests/test_switcher.sh; wait
