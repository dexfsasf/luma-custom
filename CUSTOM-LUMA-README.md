# Luma — Serbian custom edition (source, based on 3.14.0)

This archive builds on the supplied Serbian-language source. It is not an installable IPK, and this revision has not been compiled or tested on an LG television. Back up your existing Luma preferences before installing a locally compiled package. Do not overwrite the original official package or change Home Chooser until the new build is tested as a regular app.

## Changes

- Serbian Latin UI language is retained. Select **Srpski (latinica)** in Luma's language settings. New strings are translated into Serbian and English; the newly added strings use English fallback text in the other languages. External applications and LG system menus are not translated by Luma.
- The Home screen clock is always `HH:MM`, with leading zeroes, 48px bold text (previously 24px), refreshed once a minute. Clock preferences still apply to the header on other pages.
- The primary Weather widget, in its large size, becomes a full-width seven-day forecast when forecast data is available. It reserves the middle of Home, between the greeting and dock. Other Home widgets are temporarily not displayed in this mode; switch the weather widget to compact mode to see them again. No weather data is fabricated when a request fails; the original weather summary is used until a real forecast arrives.
- In the Weather widget settings, choose **Sedmodnevna prognoza** (large) or **Kompaktni prikaz** (small). Select a location if one is not configured. Weather can still be disabled in Widgets. Weather cards show high/low temperature and actual weather codes. Press OK on any day to reveal the hourly row; today's initial focused tile is the current local hour and labeled Sada, later days start at midnight. Left/right scroll through available hourly data; Back closes the hourly row. Missing precipitation is displayed as a dash. Hourly data from the weather provider can be missing or have 23/25 hours around daylight saving transitions.
- Existing asynchronous weather worker and disk-cache writer are reused. One Open-Meteo request retrieves current, daily and hourly data. Existing cache expiry (6 hours), refresh interval (15 minutes), retries, request limits and Celsius storage are preserved. Old caches remain readable; the extended forecast appears on the next successful refresh. No new browser runtime is used.
- A native TV-icon **Kablovska** dock card appears whenever HDMI inventory reports a connected cable. It launches a uniquely connected input, or a remembered connected input, or the unique input reporting a signal. If ambiguous, it asks the user to choose via Luma's input menu. The remembered input survives restarts. The shortcut never represents a real installed app and does not uninstall or replace anything.

## Build

See `development.md` for the exact required Rust, Node, pnpm, SDL-webOS and ARM webOS SDK toolchain. The project provides a Nix environment and CI packaging workflow. From a correctly configured Linux environment:

```sh
pnpm install --frozen-lockfile
pnpm sdk
export WEBOS_NDK="$PWD/.build/toolchain/arm-webos-linux-gnueabi_sdk-buildroot"
pnpm format
pnpm check
pnpm test
pnpm run package
```

Run the existing desktop smoke tests and new forecast/input tests before installing. Screenshots in `docs/` are unchanged because the native renderer was unavailable. Only shell/JavaScript syntax and JSON/ZIP structure were checked in the editing environment; Rust compilation, runtime tests and IPK packaging are outstanding. Existing layout tests may require updates to account for the new dock tile and enlarged clock.

## Optional: cable television at power-on

The custom package includes `cable-startup.sh` and an updated native `luma-helper`. This feature is opt-in, because power-state events are firmware-dependent and should be validated before relying on them. It is not triggered by the Home button. The script subscribes to the TV power service, and on a cold boot or a detected standby/suspend-to-Active transition uses the actual HDMI inventory to launch cable. It skips launching if the selected HDMI is already foreground, and skips if it cannot determine an unambiguous connected input. It does not modify LG Home or EIM configuration.

After installing the custom IPK and confirming Kablovska works, enable from a root SSH terminal on the TV (over the same local network):

```sh
sh /media/developer/apps/usr/palm/applications/com.ecklf.luma/cable-startup.sh enable
```

This installation path is the developer-app path expected by the project's existing autostart script. If the app is installed elsewhere, do not run this command until the path in the hook has been adapted. The startup script installs a Homebrew init hook at `/var/lib/webosbrew/init.d/66-luma-cable` and starts its power-event subscription. It does not force an immediate input change on enable. On a full boot it waits 30 seconds for services plus a 3-second settling delay; standby wake waits approximately 3 seconds. The delay may be visible if Luma is shown first. During those seconds a manual app choice could be superseded; this policy is experimental. Do not enable Luma's separate cold-boot autostart or startup-home pinning alongside this policy unless tested for conflicts; keep your existing Home Chooser mapping to Luma. Keep the LG Home auto-launch disabled if that is your preferred behavior.

Test in this order: HDMI → standby → power on; YouTube → standby → power on; Netflix → standby → power on; full shutdown/power on; press Home from HDMI. The last action must remain in Luma. Test with the cable box powered and disconnected too. The power-state event sequence and foreground service need verification on firmware 05.40.97. Check the log with:

```sh
cat /tmp/luma-cable.log
```

Disable the feature without removing Luma or Home Chooser:

```sh
sh /media/developer/apps/usr/palm/applications/com.ecklf.luma/cable-startup.sh disable
```

Disable before uninstalling the custom package or reverting to the official package. An official update may replace this modified build. The subscription uses the documented `com.webos.service.tvpower/power/getPowerState` endpoint (https://www.webosbrew.org/pages/commands-cheatsheet.html), but it has not been tested on this TV.
