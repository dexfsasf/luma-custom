# Luma custom: readability and cable startup update

Apply these files on top of the build-ready custom Luma 3.14.0 project, including the previous clock fix. The files in this ZIP are complete replacement files, not fragments. Preserve the existing .github/workflows/build-custom.yml. Do not overwrite your repository with the original upstream archive.

## New defaults and controls

- General settings: **Veličina teksta na početnom ekranu** cycles Normalno / Veliko / Veoma veliko. Veliko is the new default. This changes the large Home clock, weekly forecast, hourly forecast, and the date above the greeting. The greeting size and dock geometry remain intact. The cable tile has a larger label; Bolli (`org.bolli.youtube`) uses the built-in YouTube wordmark. Today's card is distinguished even when another card is selected.
- Reduced motion is enabled once on existing TVs by the new preferences migration; you can turn it back off. The existing renderer already skips unchanged frames, so no speculative graphics rewrite is included.
- **Zapamti poslednju aplikaciju** is optional and off by default. With it off, pressing Home selects Kablovska if a connected HDMI is available. With it on, a previously opened visible dock app may be selected; this never launches it automatically. Cable-at-power-on is independent of this preference.
- **Kablovska pri uključivanju** defaults to on. Open Luma once after installing the IPK so the background platform worker can configure the packaged root power-event monitor through Homebrew Channel. No separate terminal command is intended. A notification is shown if configuration fails. Select Kablovska once while your cable box is attached to save the intended HDMI (especially important with multiple devices). The policy skips ambiguous or disconnected inputs instead of switching to a random HDMI. It checks foreground app identity before switching. Ordinary Home button presses do not trigger the monitor.

## Power-on validation (real TV required)

1. Launch Luma after updating. Confirm the new setting is enabled and there is no startup-configuration error. Select Kablovska once.
2. Turn the TV off on Kablovska; turn it on. It should stay on that HDMI.
3. Open Netflix or Bolli, turn the TV off, then turn it on. It should switch to the cable input after the power-state notification and a short settling delay.
4. Press Home from cable. Luma must stay open until you intentionally select an app/input. Check both standby wake and a full power cycle. A cold boot has an additional service-readiness delay.
5. If the monitor is incompatible with the firmware or it unexpectedly switches inputs, disable **Kablovska pri uključivanju** in General settings and keep the existing Home Chooser configuration. Avoid enabling a second startup script that launches Luma afterward.

The root service uses a separate transient systemd unit so the Homebrew execution call does not need to remain open. The persistent init hook is removed and the monitor stopped when the setting is disabled. No hardcoded HDMI port is used. The monitor does not promise detection of wake transitions when firmware does not deliver the relevant events. Turn the setting off before uninstalling/replacing the custom package with official Luma; the hook refers to the installed custom app.

## Build and publish

Extract the replacement files directly into the GitHub Desktop local repository. Commit and push, run Build Custom Luma IPK on main, download the newly built artifact, and update the GitHub release IPK and repository manifest checksum. App version remains 3.14.0; reinstall from the custom Homebrew entry after refreshing. Keep the old working IPK and manifest together for rollback. The project has not been compiled or tested in this editing environment.
