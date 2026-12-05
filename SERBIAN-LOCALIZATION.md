# Serbian Latin localization

Based on the supplied Luma 3.14.0 source archive (commit 281c5defca77bfcc3edd74975fd0be78a7f90aac).

- Adds Srpski (latinica) to the existing language picker, code `sr`.
- Translates all 330 bundled catalog entries, dates, greetings, weather, clock periods and the generic Mass Storage Device label. Other languages and custom names are preserved.
- Select Settings > General > Language > Srpski (latinica). Select the 24-hour clock separately if desired.
- External LG menus, third-party apps, and the separate phone/browser wallpaper and shortcut editors are not translated by this patch.

Static checks: complete catalog coverage, unchanged original language strings, matching placeholders, Serbian glyph coverage in the bundled Inter font. Rust tests were added/adjusted but not run: Rust and the webOS SDK are not installed in the editing environment. Build and test on target hardware before installation.

Build according to readme.md, using Nix and pnpm. This archive is source code, not an installable IPK. The upstream application ID and version are unchanged.
