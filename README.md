# Cyan Copy

[中文](README.zh-CN.md) · [Changelog](CHANGELOG.md) · [Security](SECURITY.md)

**Sequence versioning for Premiere Pro.** Start the next cut from a copy: keep the original edit intact, advance the date and version, and label sequences by their actual duration.

**为 Premiere Pro 剪辑师做的序列版本工具。** 从副本开始下一版：保留原剪辑，递进日期和版号，按实际时长更新序列名称。

**1.60.0 · macOS · Premiere Pro 2025+** | [安装 / Installation](#install-on-macos) · [中文完整说明](README.zh-CN.md)

Watch: [product film with selectable Mandarin and English voice-over tracks](docs/Cyan-Copy-品牌短片-中英双语.mp4) · [visual quick-start images](docs/images/) · [detailed bilingual tutorial video](docs/Cyan-Copy-视频教程-中英双语.mp4). The three button icons shown in both videos come directly from the current plugin artwork.

The film and quick-start focus on sequence versioning. For Sun’s newer media collection gesture, see **What it does** below.

## Visual quick start / 图解教程

![Cyan Copy three-button overview](docs/images/01-overview.png)

![Open Cyan Copy in Premiere Pro](docs/images/02-open-panel.png)

![Moon C duration update](docs/images/03-moon-duration.png)

![Star C date-clone workflow](docs/images/04-star-clone.png)

![Cyan Copy safety rules](docs/images/05-safety.png)

## What it does

- **Moon C** — updates the duration label in selected sequence names from the active IN/OUT range, or the complete sequence duration when there is no complete range.
- **Star C** — clones one selected bin and its direct sequences, then updates the valid `MMDD` date in the copied bin and sequence names. Media, clips, effects, tracks, and original sequences are not changed.
- **Sun C** — click to animate; triple-click within one second to collect original media from selected Project panel items and bins. Right-click Sun to choose and enable a saved destination. With the checkbox off, the folder picker opens each time. Sun followed by Star still plays the seal-script easter egg.

Collection recurses into selected bins, not sequence dependencies. Each run creates a fresh folder; repeated source paths are deduplicated and filename collisions use separate media folders without renaming files. No project copy, transcode, relink, proxies, previews or sidecars. Offline or unsupported sources (including ambiguous numbered stills and recognized card media) stop the operation. An interrupted copy leaves an incomplete package with an `INCOMPLETE.txt` marker.
- **Theme dot** — cycles Dark, Light, and Darkest panel backgrounds and stores the choice locally.

Date and version rules:

- Valid forms are `MMDD`, `MMDD-2`, `MMDD-3`, and so on. A version always follows the date; chained forms such as `0812-2-3` are never created.
- Between 00:00 and 05:59:59, the previous calendar date is used. From 06:00 onward, the current date is used.
- Version lookup is limited to sibling bins in the same complete name series. Unrelated parent folders or bins are not scanned.

Duration rules:

- Under 60 seconds: `53s` or `53s12f`.
- From one minute: `1m01s`, `1m01s01f`, `2m06s`.
- A one-digit frame count and a one-digit second count after minutes are zero-padded; `f` is omitted when frames are zero.

## Requirements

- Adobe Premiere Pro 2025 or later (25.x+)
- macOS 13 or later for the included installer DMG
- CEP / ExtendScript; Cyan Copy does not use UXP

## Install on macOS

1. Download `Cyan-Copy-1.60.0-macOS.dmg` from Releases.
2. Open the image and run **Install Cyan Copy**.
3. Restart Premiere Pro, then open **Window → Extensions (Legacy) → Cyan Copy**.

The installer only updates Cyan Copy. The included uninstaller verifies the folder name, its management marker, bundle ID, and panel ID before moving only Cyan Copy to Trash. It never scans or removes other Adobe extensions.

To upgrade, use the DMG installer. It verifies the old plugin and moves it intact to `~/Library/Application Support/Cyan Copy/Backups/`, outside Premiere’s extensions folder. An unmarked manual installation is left untouched and the upgrade stops. You may need to reopen the panel and reselect its theme or collection destination after the ID change.

## Build from source

```zsh
./scripts/verify.sh
./scripts/package.sh
./scripts/build-dmg.sh
```

`package.sh` creates the CEP ZIP; `build-dmg.sh` creates the installer image. The current extension folder and bundle ID are both `com.cyan.copy`.

## Privacy

Cyan Copy does not upload project data. Media collection writes copies only to the chosen destination; the optional destination preference is stored locally.

## License

[MIT](LICENSE)
