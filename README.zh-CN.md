# Cyan Copy

[双语首页 / Bilingual home](README.md) · [更新日志](CHANGELOG.zh-CN.md) · [安全说明](SECURITY.md)

**从副本开始下一版。** Cyan Copy 为 Premiere Pro 剪辑师复制素材箱及其直属序列，自动递进日期和版号；按 IN/OUT 区间或完整时长刷新序列名称，保留原剪辑。

**1.60.0 · macOS · Premiere Pro 2025+** | [安装](#macos-安装) · [中英对照 / Chinese and English](README.md)

## 视频教程 · 0:25

https://github.com/user-attachments/assets/e17ca4f6-b89d-4139-8250-a1476b105f18

### 品牌短片 · 0:24

https://github.com/user-attachments/assets/72f32ce7-2c39-44d6-9521-ec1894b27973

点 ▶ 即可播放。两支原片均有普通话和英语解说；若网页播放器不提供音轨切换，可下载 MP4 在本地选择。

下载原片：[视频教程](https://github.com/CyanChung/CyanCopy/raw/refs/heads/main/docs/Cyan-Copy-视频教程-中英双语.mp4) · [品牌短片](https://github.com/CyanChung/CyanCopy/raw/refs/heads/main/docs/Cyan-Copy-品牌短片-中英双语.mp4) · [全部图解](docs/images/)

视频和图解以序列版本管理为主；太阳新增的“三击收集原始素材”见下方「功能」。

## 图解教程 / Visual quick start

![Cyan Copy 三枚按钮概览](docs/images/01-overview.png)

![在 Premiere Pro 中打开 Cyan Copy](docs/images/02-open-panel.png)

![月亮 C 更新时长](docs/images/03-moon-duration.png)

![星星 C 复制与更新日期](docs/images/04-star-clone.png)

![Cyan Copy 安全规则](docs/images/05-safety.png)

## 功能

- **月亮 C**：按所选序列的 IN/OUT 区间更新名称中的时长；未完整设置 IN/OUT 时使用序列总时长。
- **星星 C**：克隆一个选中的素材箱及其直属序列，并更新副本名称中的有效 `MMDD` 日期。媒体、剪辑、效果、轨道和原序列均不会被修改。
- **太阳 C**：单击点亮。选中项目面板中的素材或素材箱，在 **1 秒内连续左击三次**，收集原始文件。右击太阳可勾选「使用预设目录」并选择／更换位置；不勾选时每次询问，取消不会复制。太阳后 1 秒内点星星仍播放“星漢燦爛”彩蛋。
- **左上角小圆点**：循环切换 Dark、Light、Darkest 三种底色，选择会本地保存。

打包会递归读取选中的素材箱，不跟随序列引用。每次新建独立目录：同一源路径去重，不同来源的同名文件分放在 `Media`、`Media-2` 等目录中，不改原名、不覆盖。只收集磁盘上的原始媒体，不生成工程、不转码、不重链接，也不额外复制代理、预览或旁车文件。离线、合并／多机位、识别出的卡式媒体和可能属于逐帧序列的编号图片会提示停止。复制中断时，未完成的包会提示位置并保留 `INCOMPLETE.txt`，请勿当成成品。

日期与版本规则：

- 仅使用 `MMDD`、`MMDD-2`、`MMDD-3` 等格式；版本号始终紧跟日期，不会生成 `0812-2-3`。
- 凌晨 00:00–05:59:59 按前一天日期执行；06:00 起按当天执行。
- 版本号仅在同一父级、同一完整名称系列的素材箱之间扫描，不会跨上级或扫描无关素材箱。

时长规则：

- 小于 60 秒：`53s`、`53s12f`。
- 大于等于 1 分钟：`1m01s`、`1m01s01f`、`2m06s`。
- 分钟后的个位秒和个位帧会补零；帧为 `00` 时不显示 `f`。

## 系统要求

- Adobe Premiere Pro 2025 或更高版本（25.x+）
- 随附 DMG 的安装方式需要 macOS 13 或更高版本
- 使用 CEP / ExtendScript，不使用 UXP

## macOS 安装

1. 在 Releases 下载 `Cyan-Copy-1.60.0-macOS.dmg`。
2. 打开后运行 **Install Cyan Copy**。
3. 重启 Premiere Pro，在 **窗口 → 扩展（旧版）→ Cyan Copy** 打开面板。

安装器只会更新 Cyan Copy。卸载器会同时核对目录名、安全标记、插件 ID 和面板 ID；仅将该扩展移入废纸篓，不扫描、不删除其他 Adobe 扩展。

从旧版升级请使用 DMG 安装器。它会核验旧插件，把它完整备份到 `~/Library/Application Support/Cyan Copy/Backups/`，不会留下两个已安装面板。如果旧版是手工解压且没有管理标记，安装器会停止，不会移动它。改名后可能需要重新打开面板，并重新选择底色或打包预设。

## 从源码构建

```zsh
./scripts/verify.sh
./scripts/package.sh
./scripts/build-dmg.sh
```

`package.sh` 输出 CEP ZIP，`build-dmg.sh` 输出 macOS 安装镜像。当前扩展目录和标识均为 `com.cyan.copy`。

## 隐私

Cyan Copy 不上传工程数据。打包只向所选目录复制文件；预设路径仅存于本机。

## 许可 / License

[MIT](LICENSE) © 2026 CyanChung
