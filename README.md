# Spy Repeat for Civilization VI

[![Current Steam Workshop subscribers and public rating](https://raw.githubusercontent.com/civs6-mods/.github/main/assets/workshop/SpyRepeat.en.svg)](https://steamcommunity.com/sharedfiles/filedetails/?id=3852443670) [![Latest release](https://img.shields.io/github/v/release/civs6-mods/SpyRepeat?include_prereleases&sort=date&label=Latest%20release&color=2563a1)](https://github.com/civs6-mods/SpyRepeat/releases) [![GitHub downloads](https://img.shields.io/github/downloads-pre/civs6-mods/SpyRepeat/total?label=GitHub%20downloads&color=08765f)](https://github.com/civs6-mods/SpyRepeat/releases)

[简体中文](README.zh-CN.md) · **English** · [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3852443670) · [Download v1.0.0](https://github.com/civs6-mods/SpyRepeat/releases/tag/v1.0.0) · [Issues](https://github.com/civs6-mods/SpyRepeat/issues)

![Spy Repeat](workshop/media/01-banner.png)

More spies, fewer repeat orders. Renew the same mission automatically, with independent controls for each spy.

**Current version: 1.0.0.** Available on Steam Workshop. The GitHub installation package contains the same runtime files.

If Spy Repeat saves you time reassigning missions, please consider giving this open-source project a **⭐ Star**. Thank you!

## Features

- Repeat the same mission against the same target, even while the overview is closed.
- Control each spy separately. Turning repeat off leaves the current mission running.
- Keep counterspies protecting your chosen district.
- Pause for promotions, escape, travel or invalid targets. Hover over a switch to see its status.

Mission chances, rewards and risks remain unchanged. The mod does not choose promotions or escape routes, dismiss result popups, or repeat Gain Sources indefinitely.

## Screenshots

**Siphon Funds automatically starts its next round.**

![Automatic offensive mission renewal](workshop/media/02-offensive-repeat.jpg)

**Toggle repeat with the selected spy's unit-panel gear.**

![Unit-panel repeat gear](workshop/media/03-unit-gear.jpg)

**Manage each spy independently in the overview.**

![Five-spy overview](workshop/media/04-spy-overview.jpg)

[HD / BES overview screenshot](workshop/media/05-hd-switches.jpg) · [Image provenance and versions (Chinese)](workshop/media-guide.zh-CN.md)

## Install and use

Subscribe on [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3852443670), wait for the download, then enable **Spy Repeat** under Additional Content → Mods.

1. Select and accept a mission normally.
2. Enable repeat for that spy in **Espionage → Spies**, or click the selected spy's unit-panel gear.

The gear is gold when enabled and white when off. Its order from left to right is **+ | repeat gear | existing actions**. Mission briefings and counterspy district selection have no added checkboxes. Accepting a mission does not enable repeat automatically.

For manual installation, download **SpyRepeat-1.0.0.zip** from the [Release](https://github.com/civs6-mods/SpyRepeat/releases/tag/v1.0.0). Exit the game and extract its `SpyRepeat` folder into your game `Mods` directory. On Windows this is usually `Documents/My Games/Sid Meier's Civilization VI/Mods`. Confirm the manifest is at `Mods/SpyRepeat/SpyRepeat.modinfo`. Use either the manual copy or the Workshop subscription to avoid duplicate installations.

To install from source, copy the repository's `mod` folder and rename it `SpyRepeat`. Installation does not require Python or Node.js.

## Compatibility

Multiplayer and hotseat are not currently supported.

## Saves and languages

Saves that already used Spy Repeat retain their repeat settings when upgrading. Start a new game when adding the mod for the first time.

In-game text supports Simplified Chinese and English. The Workshop listing is available in 12 languages.

## Development and verification

Requires Python 3.10+ and Node.js 20+. From the repository root:

```sh
npm ci
python scripts/verify.py
python scripts/test.py
python scripts/package.py
```

The package is written to `dist/SpyRepeat-1.0.0.zip`. `release-manifest.json` records SHA-256 hashes for the eight release runtime files; their original bytes and line endings are preserved. GitHub Actions runs verification, offline regressions and packaging.

`mod/` contains installable source, `tests/` contains offline regressions, `docs/` contains behavior and historical test evidence, and `workshop/` contains the published localized copy and images.

[Changelog](CHANGELOG.md) · [Behavior and UI integration (Chinese)](docs/BEHAVIOR.zh-CN.md) · [Verification scope (Chinese)](docs/VERIFICATION.zh-CN.md)

## Feedback and contributing

Report problems in Workshop comments or [GitHub Issues](https://github.com/civs6-mods/SpyRepeat/issues), including active mods, reproduction steps and relevant `Lua.log` / `Modding.log` errors. Translations, tests and Lua/UI improvements are welcome; see [Contributing](CONTRIBUTING.md).

Original code is [MIT licensed](LICENSE). Civilization VI assets and screenshots remain the property of their respective rights holders. This is not an official Firaxis, 2K, Aspyr or HD release.
