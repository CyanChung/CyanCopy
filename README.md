# Cyan Copy

从副本开始下一版。Cyan Copy 为 Premiere Pro 剪辑师复制素材箱和序列，按日期编排版本，并用实际时长更新序列名。原剪辑保持不变。

Start the next cut from a copy. Cyan Copy duplicates bins and sequences in Premiere Pro, dates each revision, and keeps sequence names in step with their running time. The original edit stays intact.

**v1.60.0 · macOS · Premiere Pro 2025+**

[下载安装包 / Download installer](https://github.com/CyanChung/CyanCopy/releases/download/v1.60.0/Cyan-Copy-1.60.0-macOS.dmg) · [所有版本 / Releases](https://github.com/CyanChung/CyanCopy/releases) · [纯中文说明](README.zh-CN.md) · 更新日志 / Changelog：[中文](CHANGELOG.zh-CN.md) / [English](CHANGELOG.md)

[▶ 观看 25 秒教程 / Watch the 25-second tutorial](#video-tutorial)

## 快速上手 / Quick start

| 按钮 / Control | 中文 | English |
| --- | --- | --- |
| 星星 C / Star C | 在项目面板选中一个素材箱，单击星星。它会复制素材箱及其直属序列，更新副本名称中的日期和版号；不改原序列、剪辑、效果、轨道或媒体。 | Select one bin in the Project panel and click Star. It clones the bin and its direct sequences, updating dates and versions in the copies’ names. Original sequences, edits, effects, tracks, and media stay untouched. |
| 月亮 C / Moon C | 选中序列，单击月亮。名称中的时长取自序列入点到出点；未完整设置入点和出点时取整条序列时长。只改名称。 | Select a sequence and click Moon. It updates only the duration label in the name, using the sequence’s In/Out range or the full duration if either point is missing. |
| 太阳 C / Sun C | 在项目面板选中素材或素材箱，**1 秒内连击三次**太阳，收集原始文件。右击太阳可启用预设目录；未勾选时，每次选择位置。 | Select media or bins in the Project panel and **triple-click Sun within one second** to collect the source files. Right-click Sun to set a saved destination, or leave it unchecked to choose each time. |
| 主题圆点 / Theme dot | 单击左上角圆点，依次切换 Dark、Light、Darkest。选择保存在本机。 | Click the dot in the upper-left corner to cycle through Dark, Light, and Darkest. Your choice is saved locally. |

单击太阳可播放动画；点太阳后 1 秒内点星星，会显示小篆「星漢燦爛」。

A single click animates Sun. Click Star within one second of Sun to reveal the seal-script inscription *星漢燦爛*.

## 命名规则 / Naming rules

| 规则 / Rule | 中文 | English |
| --- | --- | --- |
| 日期 / Date | 以本机时间 06:00 为换日界线：00:00 至 06:00 前仍按前一天命名。 | The naming day starts at 06:00 local time. From midnight until then, copies use the previous day’s date. |
| 版本 / Version | 使用 `MMDD`、`MMDD-2`、`MMDD-3`。版号紧跟日期，保留名称中的其他文字，不叠加成 `0812-2-3`。只在同一父级、同一完整名称系列内查找版本，不跨目录。 | Versions follow the date: `MMDD`, `MMDD-2`, `MMDD-3`. Other text is preserved; suffixes never stack. Version lookup is limited to the matching full-name series in sibling bins under the same parent. |
| 时长 / Duration | 不足 1 分钟写作 `53s` 或 `53s12f`；满 1 分钟写作 `1m00s`、`1m01s01f` 或 `2m06s`。分钟后的秒数和非零帧数均补足两位，零帧省略。 | Below a minute: `53s` or `53s12f`. From one minute: `1m00s`, `1m01s01f`, or `2m06s`. Seconds after minutes and nonzero frames use two digits; zero frames are omitted. |

## 素材收集范围 / What Sun collects

- **选区 / Selection** — 递归收集所选素材箱中的原始文件，不追踪序列引用，也不生成工程。 / Sun collects original files recursively from selected bins. It does not follow sequence dependencies or create a project copy.
- **同名文件 / File names** — 每次新建打包目录。同一路径只复制一次；不同路径的同名文件分放在 `Media`、`Media-2` 等目录，不改名、不覆盖。 / Each run creates a new package. The same source path is copied once; files with matching names go into separate media folders without renaming or overwriting.
- **限制 / Limits** — 不转码、不重链接，也不额外复制代理、预览或旁车文件。遇到离线素材、合并或多机位素材、识别出的卡式媒体或有歧义的编号静帧会停止。 / Sun does not transcode, relink, or include proxies, previews, or sidecars. It stops on offline or unsupported sources, including merged or multicam items, recognized card media, and ambiguous numbered stills.
- **未完成 / Interrupted copies** — 中断的包带有 `INCOMPLETE.txt`，请勿作为成品交付。 / A package marked `INCOMPLETE.txt` is incomplete; do not deliver it as a finished collection.

## 安装与升级 / Install and upgrade

**环境 / Requirements:** Adobe Premiere Pro 2025+ (25.x+) · macOS 13+（DMG 安装器 / DMG installer）· CEP / ExtendScript（非 UXP / not UXP）。

1. 下载 [macOS 安装包 / macOS installer](https://github.com/CyanChung/CyanCopy/releases/download/v1.60.0/Cyan-Copy-1.60.0-macOS.dmg)。 / Download the linked DMG.
2. 打开 DMG，运行 **Install Cyan Copy**。 / Open the DMG and run **Install Cyan Copy**.
3. 重启 Premiere Pro，在 **窗口 → 扩展（旧版）→ Cyan Copy** 打开面板。 / Restart Premiere Pro and open **Window → Extensions (Legacy) → Cyan Copy**.

**升级 / Upgrade** — DMG 会核验并备份旧插件至 `~/Library/Application Support/Cyan Copy/Backups/`。遇到无管理标记的手动安装会停止，不移动旧目录。插件标识变更后，可能需重新打开面板并选择主题或打包目录。

The installer verifies a managed previous installation and backs it up outside Premiere’s extensions folder at the path above. It stops rather than moving an unmarked manual installation. After the ID change you may need to reopen the panel and reselect your theme or collection folder.

**卸载 / Uninstall** — 运行 DMG 中的 **Uninstall Cyan Copy**。它会核对目录名、管理标记、插件 ID 与面板 ID，只把 Cyan Copy 移入废纸篓，不扫描或删除其他扩展。

Run **Uninstall Cyan Copy** from the DMG. It checks the folder name, management marker, bundle ID, and panel ID before moving only Cyan Copy to Trash. It does not scan or remove other extensions.

## 图解与视频 / Guides and videos

<a id="video-tutorial"></a>

### 视频教程 / Video tutorial · 0:25

https://github.com/user-attachments/assets/e17ca4f6-b89d-4139-8250-a1476b105f18

### 品牌短片 / Product film · 0:24

https://github.com/user-attachments/assets/72f32ce7-2c39-44d6-9521-ec1894b27973

点 ▶ 即可播放。两支原片均有普通话和英语解说；若网页播放器没有音轨选项，可下载 MP4 在本地切换。视频演示序列版本管理；太阳的三击打包操作见上方「快速上手」。

Press ▶ to watch here. Both originals have Mandarin and English narration. If the web player has no audio-track selector, download the MP4 and switch tracks locally. For Sun’s triple-click media collection, see **Quick start** above.

下载原片 / Download MP4: [教程 / Tutorial](https://github.com/CyanChung/CyanCopy/raw/refs/heads/main/docs/Cyan-Copy-视频教程-中英双语.mp4) · [短片 / Film](https://github.com/CyanChung/CyanCopy/raw/refs/heads/main/docs/Cyan-Copy-品牌短片-中英双语.mp4) · [全部图解 / Visual guides](docs/images/)

![三个按钮概览 / Three-button overview](docs/images/01-overview.png)

<details>
<summary>展开其余四张图解 / Show the four step-by-step guides</summary>

![打开面板 / Open the panel](docs/images/02-open-panel.png)

![月亮：更新时长 / Moon: update the duration](docs/images/03-moon-duration.png)

![星星：复制版本 / Star: clone a version](docs/images/04-star-clone.png)

![安全规则 / Safety rules](docs/images/05-safety.png)

</details>

## 从源码构建 / Build from source

```zsh
./scripts/verify.sh
./scripts/package.sh
./scripts/build-dmg.sh
```

以上命令依次校验源码、打包 CEP ZIP、生成 macOS 安装镜像。扩展目录名和插件 ID 均为 `com.cyan.copy`。

These commands verify the source, package the CEP ZIP, and build the macOS installer image. The extension directory and bundle ID are both `com.cyan.copy`.

## 隐私与安全 / Privacy and security

Cyan Copy 不上传工程数据。打包时只向指定目录复制文件；预设路径仅保存在本机。

Cyan Copy does not upload project data. It copies media only to your chosen destination and stores the optional folder preference locally.

[安全问题反馈 / Report a security issue](SECURITY.md)

## 许可 / License

[MIT](LICENSE) © 2026 CyanChung
