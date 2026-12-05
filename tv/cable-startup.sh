#!/bin/sh
# Optional power-on policy for rooted LG TVs. Never runs in response to Home.
# Enable once after installing the custom IPK, disable to restore stock behavior.
APP_DIR=/media/developer/apps/usr/palm/applications/com.ecklf.luma
SCRIPT="$APP_DIR/cable-startup.sh"
HOOK=/var/lib/webosbrew/init.d/66-luma-cable
STATE=/var/lib/luma-cable
MARKER="$STATE/enabled"
[ "$(id -u)" = 0 ] || { echo 'Run as root.' >&2; exit 1; }
case "${1:-boot}" in
 enable)
    [ -x "$APP_DIR/luma-helper" ] && [ -f "$SCRIPT" ] || { echo 'Install the custom IPK first.' >&2; exit 1; }
    [ ! -L "$STATE" ] || exit 1
    mkdir -p "$STATE" /var/lib/webosbrew/init.d || exit 1
    chmod 700 "$STATE" || exit 1
    if [ -e "$HOOK" ] || [ -L "$HOOK" ]; then
      [ "$(readlink "$HOOK")" = "$SCRIPT" ] || { echo 'Startup hook is already in use.' >&2; exit 1; }
    fi
    ln -sf "$SCRIPT" "$HOOK" || exit 1
    touch "$MARKER" || exit 1
    sh "$SCRIPT" attach
    echo 'Cable TV startup enabled. It will take effect on the next power-on.'
    exit 0 ;;
 disable)
    rm -f "$MARKER"
    if [ "$(readlink "$HOOK")" = "$SCRIPT" ]; then rm -f "$HOOK"; fi
    echo 'Cable TV startup disabled.'
    exit 0 ;;
 status)
    if [ -f "$MARKER" ]; then echo 'Enabled'; else echo 'Disabled'; fi
    exit 0 ;;
 boot|attach) ;;
 *) echo 'Usage: cable-startup.sh enable|disable|status' >&2; exit 1 ;;
esac
[ -f "$MARKER" ] || exit 0
MODE=${1:-boot}
(
    exec 9>/tmp/luma-cable.lock
    flock -n 9 || exit 0
    # On boot, wait for EIM/application manager and existing Home hooks to settle.
    if [ "$MODE" = boot ]; then sleep 30; fi
    first=1
    while [ -f "$MARKER" ]; do
        # Only explicit suspend/off -> Active transitions count, not screen saver or app focus.
        # One long-lived LS2 subscription; no periodic wake polling or browser process.
        /usr/bin/luna-send -i luna://com.webos.service.tvpower/power/getPowerState '{"subscribe":true}' 2>/dev/null |
        (
            previous=''
            while IFS= read -r line; do
                [ -f "$MARKER" ] || exit 0
                current=$(printf '%s\n' "$line" | sed -n 's/.*"state"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
                [ -n "$current" ] || continue
                trigger=0
                case "$previous:$current" in
                  'Suspend:Active'|'Power Off:Active'|'Active Standby:Active') trigger=1 ;;
                esac
                if [ "$first" = 1 ] && [ "$MODE" = boot ] && [ "$current" = Active ] && [ ! -e /tmp/luma-cable-boot-done ]; then
                    trigger=1
                    touch /tmp/luma-cable-boot-done
                fi
                first=0
                previous=$current
                if [ "$trigger" = 1 ]; then
                    sleep 3
                    [ -f "$MARKER" ] && "$APP_DIR/luma-helper" cable-switch
                fi
            done
        )
        first=0
        sleep 5
    done
) </dev/null >/tmp/luma-cable.log 2>&1 &
