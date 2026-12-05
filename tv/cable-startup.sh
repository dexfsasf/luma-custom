#!/bin/sh
# Persistent power-event monitor. Installing/enabling never switches input immediately.
# Only cold boot or a reported power-state transition triggers cable-switch.
set -u
STATE=/var/lib/luma-cable
MARKER="$STATE/enabled"
HOOK=/var/lib/webosbrew/init.d/66-luma-cable
UNIT=luma-cable-monitor.service
# Resolve the init-hook symlink back to the installed application, not its hook directory.
SCRIPT=$(readlink -f "$0") || exit 1
APP_DIR=$(dirname "$SCRIPT")
[ "$(id -u)" = 0 ] || { echo 'Run as root.' >&2; exit 1; }
[ -x "$APP_DIR/luma-helper" ] || { echo 'Missing Luma helper.' >&2; exit 1; }
start_monitor() {
    # Homebrew exec terminates its children when the call returns; use a separate unit.
    if systemctl is-active --quiet "$UNIT"; then return 0; fi
    systemctl reset-failed "$UNIT" >/dev/null 2>&1 || :
    systemd-run --unit=luma-cable-monitor /bin/sh "$SCRIPT" monitor "$1" >/dev/null || return 1
}
case "${1:-boot}" in
 enable)
    [ ! -L "$STATE" ] || exit 1
    mkdir -p "$STATE" /var/lib/webosbrew/init.d || exit 1
    chmod 700 "$STATE" || exit 1
    if [ -e "$HOOK" ] || [ -L "$HOOK" ]; then
        [ "$(readlink "$HOOK")" = "$SCRIPT" ] || { echo 'Startup hook is already in use.' >&2; exit 1; }
    fi
    chmod 755 "$SCRIPT" || exit 1
    ln -sf "$SCRIPT" "$HOOK" || exit 1
    touch "$MARKER" || exit 1
    if ! start_monitor attach; then
        rm -f "$MARKER"
        [ "$(readlink "$HOOK")" != "$SCRIPT" ] || rm -f "$HOOK"
        echo 'Unable to start cable monitor.' >&2
        exit 1
    fi
    printf '%s\n' '{"returnValue":true,"enabled":true}'
    exit 0 ;;
 disable)
    rm -f "$MARKER"
    if [ "$(readlink "$HOOK")" = "$SCRIPT" ]; then rm -f "$HOOK"; fi
    systemctl stop "$UNIT" >/dev/null 2>&1 || :
    printf '%s\n' '{"returnValue":true,"enabled":false}'
    exit 0 ;;
 status)
    if [ -f "$MARKER" ]; then printf '%s\n' '{"returnValue":true,"enabled":true}'; else printf '%s\n' '{"returnValue":true,"enabled":false}'; fi
    exit 0 ;;
 boot)
    [ -f "$MARKER" ] || exit 0
    start_monitor boot
    exit $? ;;
 monitor) ;;
 *) echo 'Usage: cable-startup.sh enable|disable|status' >&2; exit 1 ;;
esac
[ -f "$MARKER" ] || exit 0
MODE=${2:-attach}
exec 9>/tmp/luma-cable.lock
flock -n 9 || exit 0
exec >>/tmp/luma-cable.log 2>&1
# Service availability varies after a full reboot. Allow the normal TV restore to finish.
if [ "$MODE" = boot ]; then sleep 20; fi
while [ -f "$MARKER" ]; do
    /usr/bin/luna-send -i luna://com.webos.service.tvpower/power/getPowerState '{"subscribe":true}' 2>/dev/null |
    (
        pending_wake=0
        first=1
        while IFS= read -r line; do
            [ -f "$MARKER" ] || exit 0
            current=$(printf '%s\n' "$line" | sed -n 's/.*"state"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
            [ -n "$current" ] || continue
            trigger=0
            case "$current" in
                'Suspend'|'Power Off'|'Active Standby'|'PowerOff'|'Standby') pending_wake=1 ;;
                Active) if [ "$pending_wake" = 1 ]; then trigger=1; pending_wake=0; fi ;;
            esac
            if [ "$first" = 1 ] && [ "$MODE" = boot ] && [ "$current" = Active ] && [ ! -e /tmp/luma-cable-boot-done ]; then
                trigger=1
            fi
            first=0
            if [ "$trigger" = 1 ]; then
                touch /tmp/luma-cable-boot-done
                sleep 2
                [ -f "$MARKER" ] && "$APP_DIR/luma-helper" cable-switch
            fi
        done
    )
    sleep 5
    # Subsequent reconnects must not treat an ordinary Active reply as a new boot.
    if [ -e /tmp/luma-cable-boot-done ]; then MODE=attach; fi
done
