<p align="center"><img src="App/Resources/Assets.xcassets/AppIcon.appiconset/icon_256x256.png" width="96" height="96" alt="MenuHush"></p>

# MenuHush

[简体中文](README.md) · [English](README.en.md)

Keep occasional-use menu bar icons out of the way and bring them back with a click. MenuHush uses macOS’s per-app menu bar switches without Accessibility or Screen Recording permission. The app interface is currently in Simplified Chinese. Localization contributions are welcome.

![macOS 26+](https://img.shields.io/badge/macOS-26%2B-444) ![Liquid Glass](https://img.shields.io/badge/UI-Liquid%20Glass-64849C) ![Swift 6](https://img.shields.io/badge/Swift-6-E65A32) [![GPL-3.0-only](https://img.shields.io/badge/license-GPL--3.0--only-blue)](LICENSE) [![CI](https://github.com/bobboobibob/MenuHush/actions/workflows/ci.yml/badge.svg)](https://github.com/bobboobibob/MenuHush/actions/workflows/ci.yml)

![Light and dark menu bar panels showing four sections populated with synthetic system app examples](docs/images/showcase.png)

<details>
<summary>View settings and backup location</summary>

![Settings for reveal duration, launch at login, recovery and the original backup](docs/images/settings.png)

</details>

## When do icons appear?

| Group | Normally | Click to reveal | Reveal all from panel |
| --- | --- | --- | --- |
| Visible | Shown | Shown | Shown |
| Hidden | Hidden | Shown | Shown |
| Always hidden | Hidden | Hidden | Shown |

Click the MenuHush menu bar button to reveal or conceal hidden apps. Right-click or Control-click to open the panel. Its eye button includes always-hidden apps. Choose a reveal duration of 5, 10, 20 or 30 seconds, or keep icons visible until the next click.

- **Click a tile** to switch between visible and hidden, or return an always-hidden app to the menu bar. Option-click to move an app into or out of Always hidden.
- **Drag a tile** to another group. The drop targets at the bottom provide shortcuts to Visible or Hidden. The Always hidden header also accepts drops.
- **Use the context menu or VoiceOver actions** to choose a group directly. Changes to an app under Not running apply the next time it runs. A gear badge identifies a background helper.

## Install

The release runs on Apple silicon and targets macOS 26 or later. Local verification used macOS 27.2. The OS must also provide a compatible Control Center interface and preference format.

1. Download the DMG or ZIP and the matching `SHA256SUMS.txt` from the [latest release](https://github.com/bobboobibob/MenuHush/releases/latest). In the download directory, run `shasum -a 256 MenuHush-v0.1.0-arm64.dmg` (substitute the ZIP filename if needed). Compare the result with the matching line in the checksum file.
2. Drag MenuHush from the disk image or extracted folder to Applications. Public builds are ad-hoc signed and have no Apple notarization. After verifying the download and checksum, use the commands below if macOS blocks the app because it was downloaded.
3. Enable MenuHush under **System Settings → Privacy & Security → Full Disk Access**. If access stops working after an update, turn the entry off and on, or remove it and add `/Applications/MenuHush.app` again.

```sh
xattr -cr /Applications/MenuHush.app
open /Applications/MenuHush.app
```

To build from source, install Xcode 26.3 or later and XcodeGen. Run `./scripts/build.sh Release` at the repository root. The ad-hoc signed app is at `build/Build/Products/Release/MenuHush.app`. See the [contributing guide](CONTRIBUTING.md) for local development signing.

## Data and recovery

Within the Control Center preferences domain, `group.com.apple.controlcenter`, MenuHush accesses only the `trackedApplications` key. Ordinary group changes update the visibility switch for recognized entries, validate the data before writing and read it back to verify the result. Local processes and app bundles supply names, icons and helper status. MenuHush makes no network requests.

After the first successful read and before making changes, MenuHush saves the original state to `~/Library/Application Support/MenuHush/trackedApplications.original.bplist`. **Reset groups** allows all recognized apps and clears their groups. **Restore backup** restores the full initial snapshot, which can remove entries added later. Both actions preserve the backup and keep MenuHush visible.

Grouping applies to the entire app, including apps with multiple icons. A matching process can be running even when it has no icon on screen. Private system interfaces can change after an OS update. Missing interfaces, insufficient access or an unrecognized structure stop the corresponding operation.

[Changelog](CHANGELOG.md) · [Security and privacy](SECURITY.md) · [GPL-3.0-only license](LICENSE)
