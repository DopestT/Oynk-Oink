# Releasing OINKOYNK on itch.io

Export presets live in `godot/export_presets.cfg` (Web, Windows, macOS). Build everything with
`tools/build_itch.sh` (Godot 4.7.2 stable plus its official export templates installed).
It writes three uploads to `build/upload/`:

| File | itch.io "kind" | Notes |
|---|---|---|
| oinkoynk-web.zip | HTML (playable in browser) | `index.html` at the zip root. No threads, so leave itch's SharedArrayBuffer option off. Suggested embed size 1280x800, with fullscreen button on and "mobile friendly" on. |
| oinkoynk-windows.zip | Windows | One `OINKOYNK.exe` with the game data built in. Unsigned, so Windows SmartScreen may warn on first run ("More info" then "Run anyway"). |
| oinkoynk-macos.zip | macOS | Universal app (Intel and Apple Silicon), ad-hoc signed only. |

## Settings worth knowing
- `textures/vram_compression/import_etc2_astc=true` is on so the web build has phone-friendly textures (iPhone Safari needs ETC2/ASTC).
- Test and audit scripts (`*_audit.gd` and a few `*_test.gd`) are left out of exports.

## macOS signing
The Mac build is ad-hoc signed, not notarized. Players will see "can't be opened because Apple cannot check it";
they can right-click the app and choose Open, or allow it in System Settings > Privacy & Security.
To ship it without that warning you need:
1. An Apple Developer Program membership (99 USD a year).
2. A "Developer ID Application" certificate in the Mac's keychain, and the team ID.
3. In the macOS preset: `codesign/codesign` = Xcode codesign (on a Mac) or rcodesign, `codesign/identity`, `codesign/apple_team_id`,
   and `notarization/notarization` with an App Store Connect API key or Apple ID app-specific password.
4. Export on a Mac with Xcode command line tools, then staple the notarization ticket.

## Phones
- The level HUD shows the on-screen stick and buttons when the browser reports a touchscreen.
- Download is about 22 MB zipped (wasm is about 40 MB unpacked, 10 MB gzipped), so first load on mobile data is slow.
- itch.io serves the files as uploaded, so there is no extra compression on its side.
