import AppKit
import Foundation

let args = CommandLine.arguments
guard args.count == 4 || args.count == 5 else {
    fputs("Usage: generate-github-guides.swift <root> <output-dir> <version> [--without-icons]\n", stderr)
    exit(1)
}

let root = URL(fileURLWithPath: args[1], isDirectory: true)
let output = URL(fileURLWithPath: args[2], isDirectory: true)
let version = args[3]
let renderIcons = !args.contains("--without-icons")
let canvas = NSSize(width: 1920, height: 1080)

enum Palette {
    static let background = NSColor(srgbRed: 0.067, green: 0.098, blue: 0.137, alpha: 1)
    static let card = NSColor(srgbRed: 0.094, green: 0.141, blue: 0.200, alpha: 1)
    static let panel = NSColor(srgbRed: 0.196, green: 0.196, blue: 0.196, alpha: 1)
    static let inset = NSColor(srgbRed: 0.125, green: 0.196, blue: 0.278, alpha: 1)
    static let border = NSColor(srgbRed: 0.275, green: 0.396, blue: 0.502, alpha: 1)
    static let insetBorder = NSColor(srgbRed: 0.306, green: 0.471, blue: 0.596, alpha: 1)
    static let primary = NSColor(srgbRed: 0.949, green: 0.953, blue: 0.961, alpha: 1)
    static let muted = NSColor(srgbRed: 0.682, green: 0.749, blue: 0.816, alpha: 1)
    static let accent = NSColor(srgbRed: 0.384, green: 0.878, blue: 0.906, alpha: 1)
    static let yellow = NSColor(srgbRed: 1.000, green: 0.824, blue: 0.267, alpha: 1)
}

func roundedBox(_ rect: NSRect, fill: NSColor, border: NSColor? = nil, radius: CGFloat = 22, width: CGFloat = 2) {
    let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    fill.setFill()
    path.fill()
    if let border {
        border.setStroke()
        path.lineWidth = width
        path.stroke()
    }
}

func drawText(_ text: String, x: CGFloat, y: CGFloat, width: CGFloat = 1600, size: CGFloat, color: NSColor, weight: NSFont.Weight = .regular) {
    let style = NSMutableParagraphStyle()
    style.lineBreakMode = .byWordWrapping
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
        .foregroundColor: color,
        .paragraphStyle: style
    ]
    NSAttributedString(string: text, attributes: attributes).draw(in: NSRect(x: x, y: y, width: width, height: size * 1.5))
}

func drawIcon(_ image: NSImage, x: CGFloat, y: CGFloat, size: CGFloat) {
    guard renderIcons else { return }
    image.draw(in: NSRect(x: x, y: y, width: size, height: size), from: .zero, operation: .sourceOver, fraction: 1)
}

func write(_ image: NSImage, filename: String) throws {
    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "CyanCopyGuide", code: 1, userInfo: [NSLocalizedDescriptionKey: "Unable to encode PNG."])
    }
    try png.write(to: output.appendingPathComponent(filename))
}

func makeSlide(index: String, title: String, subtitle: String, content: () -> Void) -> NSImage {
    let image = NSImage(size: canvas)
    image.lockFocus()
    Palette.background.setFill()
    NSRect(origin: .zero, size: canvas).fill()
    roundedBox(NSRect(x: 72, y: 62, width: 1776, height: 956), fill: Palette.card, border: Palette.border, radius: 30, width: 3)
    drawText(index, x: 114, y: 934, size: 30, color: Palette.accent, weight: .medium)
    drawText(title, x: 114, y: 858, size: 58, color: Palette.primary, weight: .medium)
    drawText(subtitle, x: 114, y: 806, size: 32, color: Palette.muted)
    content()
    image.unlockFocus()
    return image
}

let moon = NSImage(contentsOf: root.appendingPathComponent("artwork/export/CClone-C-Moon-4096.png"))!
let star = NSImage(contentsOf: root.appendingPathComponent("artwork/export/CClone-C-Star-4096.png"))!
let sun = NSImage(contentsOf: root.appendingPathComponent("artwork/export/CClone-C-Sun-4096.png"))!

do {
    try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

    let overview = makeSlide(index: "01 / 05   ·   Cyan Copy \(version)", title: "Premiere Pro 2025+ 的三枚 C", subtitle: "Three focused tools for daily sequence versions") {
        roundedBox(NSRect(x: 114, y: 328, width: 1692, height: 414), fill: Palette.panel, border: Palette.border, radius: 24, width: 2)
        drawIcon(moon, x: 252, y: 445, size: 168)
        drawIcon(star, x: 876, y: 445, size: 168)
        drawIcon(sun, x: 1500, y: 445, size: 168)
        drawText("月亮 C", x: 294, y: 404, size: 36, color: Palette.primary, weight: .medium)
        drawText("更新时长  /  Update duration", x: 178, y: 366, width: 320, size: 22, color: Palette.muted)
        drawText("星星 C", x: 918, y: 404, size: 36, color: Palette.primary, weight: .medium)
        drawText("复制与更新日期  /  Clone date", x: 782, y: 366, width: 360, size: 22, color: Palette.muted)
        drawText("太阳 C", x: 1542, y: 404, size: 36, color: Palette.primary, weight: .medium)
        drawText("轻触动画  /  A touch of light", x: 1412, y: 366, width: 340, size: 22, color: Palette.muted)
        drawText("使用当前插件的真实按钮图标  /  Real panel artwork", x: 114, y: 230, size: 30, color: Palette.accent, weight: .medium)
        drawText("Cyan Copy makes the next daily sequence version without changing media or edits.", x: 114, y: 178, size: 26, color: Palette.muted)
    }
    try write(overview, filename: "01-overview.png")

    let openPanel = makeSlide(index: "02 / 05", title: "打开 Cyan Copy", subtitle: "Open Cyan Copy") {
        roundedBox(NSRect(x: 114, y: 290, width: 660, height: 460), fill: Palette.panel, border: Palette.border, radius: 24, width: 2)
        roundedBox(NSRect(x: 820, y: 290, width: 986, height: 460), fill: Palette.inset, border: Palette.insetBorder, radius: 24, width: 2)
        drawIcon(moon, x: 186, y: 430, size: 164)
        drawIcon(star, x: 362, y: 430, size: 164)
        drawIcon(sun, x: 538, y: 430, size: 164)
        drawText("1. 安装后重启 Premiere Pro", x: 878, y: 620, size: 34, color: Palette.primary, weight: .medium)
        drawText("2. 窗口 > 扩展（旧版）> Cyan Copy", x: 878, y: 536, size: 34, color: Palette.primary, weight: .medium)
        drawText("Restart Premiere Pro after installation.", x: 878, y: 438, size: 28, color: Palette.muted)
        drawText("Window > Extensions (Legacy) > Cyan Copy.", x: 878, y: 388, size: 28, color: Palette.muted)
        drawText("左上角小圆点：Dark / Light / Darkest 三种背景色", x: 114, y: 188, size: 29, color: Palette.accent, weight: .medium)
        drawText("The corner dot stores your panel theme locally.", x: 114, y: 140, size: 26, color: Palette.muted)
    }
    try write(openPanel, filename: "02-open-panel.png")

    let duration = makeSlide(index: "03 / 05", title: "月亮 C：更新时长", subtitle: "Moon C: update sequence duration") {
        roundedBox(NSRect(x: 114, y: 290, width: 420, height: 460), fill: Palette.inset, border: Palette.insetBorder, radius: 24, width: 2)
        roundedBox(NSRect(x: 590, y: 290, width: 1216, height: 460), fill: Palette.panel, border: Palette.border, radius: 24, width: 2)
        drawIcon(moon, x: 240, y: 430, size: 168)
        drawText("选中序列后点击；优先读取完整 IN / OUT。", x: 660, y: 620, size: 33, color: Palette.muted)
        drawText("Click a selected sequence; complete IN / OUT takes priority.", x: 660, y: 572, size: 25, color: Palette.muted)
        drawText("Sequence 1m38s_0908", x: 660, y: 466, size: 43, color: Palette.primary, weight: .medium)
        drawText("→", x: 1154, y: 466, size: 44, color: Palette.accent, weight: .medium)
        drawText("Sequence 1m52s_0908", x: 1205, y: 466, size: 43, color: Palette.primary, weight: .medium)
        drawText("仅改名称中的时长标注，不修改序列内容。", x: 660, y: 360, size: 31, color: Palette.yellow, weight: .medium)
        drawText("Only the duration label changes; the sequence stays untouched.", x: 660, y: 316, size: 24, color: Palette.muted)
        drawText("格式：53s12f · 1m01s · 2m06s", x: 114, y: 188, size: 30, color: Palette.accent, weight: .medium)
        drawText("Frames and one-digit seconds after minutes are zero-padded.", x: 114, y: 140, size: 25, color: Palette.muted)
    }
    try write(duration, filename: "03-moon-duration.png")

    let clone = makeSlide(index: "04 / 05", title: "星星 C：复制与更新日期", subtitle: "Star C: clone and update date") {
        roundedBox(NSRect(x: 114, y: 290, width: 420, height: 460), fill: Palette.inset, border: Palette.insetBorder, radius: 24, width: 2)
        roundedBox(NSRect(x: 590, y: 290, width: 1216, height: 460), fill: Palette.panel, border: Palette.border, radius: 24, width: 2)
        drawIcon(star, x: 240, y: 430, size: 168)
        drawText("选中一个素材箱，再点击星星 C。", x: 660, y: 620, size: 33, color: Palette.muted)
        drawText("Select one bin, then click Star C.", x: 660, y: 572, size: 25, color: Palette.muted)
        drawText("Bin_0908", x: 660, y: 466, size: 49, color: Palette.primary, weight: .medium)
        drawText("→", x: 970, y: 466, size: 48, color: Palette.accent, weight: .medium)
        drawText("Bin_0909", x: 1050, y: 466, size: 49, color: Palette.primary, weight: .medium)
        drawText("副本内的直属序列同步更新；原始内容不动。", x: 660, y: 360, size: 31, color: Palette.yellow, weight: .medium)
        drawText("Direct sequences in the copy update together; originals remain unchanged.", x: 660, y: 316, size: 24, color: Palette.muted)
        drawText("日期与版本：MMDD · MMDD-2 · MMDD-3", x: 114, y: 188, size: 30, color: Palette.accent, weight: .medium)
        drawText("Version lookup stays within sibling bins of the same full-name series.", x: 114, y: 140, size: 25, color: Palette.muted)
    }
    try write(clone, filename: "04-star-clone.png")

    let safety = makeSlide(index: "05 / 05", title: "安全与命名规则", subtitle: "Safety and naming rules") {
        roundedBox(NSRect(x: 114, y: 266, width: 1692, height: 490), fill: Palette.inset, border: Palette.insetBorder, radius: 24, width: 2)
        drawIcon(moon, x: 244, y: 414, size: 156)
        drawIcon(star, x: 488, y: 414, size: 156)
        drawIcon(sun, x: 732, y: 414, size: 156)
        drawText("不改媒体 · 不改剪辑 · 不改效果 · 不改轨道 · 不改原序列", x: 1030, y: 622, size: 30, color: Palette.primary, weight: .medium)
        drawText("Never changes media, clips, effects, tracks, or original sequences.", x: 1030, y: 578, size: 24, color: Palette.muted)
        drawText("00:00–05:59 按前一天日期；06:00 起按当天日期。", x: 1030, y: 488, size: 30, color: Palette.primary, weight: .medium)
        drawText("00:00–05:59 uses yesterday; 06:00 onward uses today.", x: 1030, y: 444, size: 24, color: Palette.muted)
        drawText("有效版本不会生成 0812-2-3 这样的连续后缀。", x: 1030, y: 354, size: 30, color: Palette.primary, weight: .medium)
        drawText("Valid naming never creates chained suffixes such as 0812-2-3.", x: 1030, y: 310, size: 24, color: Palette.muted)
        drawText("Cyan Copy \(version)  ·  Adobe Premiere Pro 2025+", x: 114, y: 152, size: 32, color: Palette.accent, weight: .medium)
    }
    try write(safety, filename: "05-safety.png")

    print("Created Cyan Copy \(version) guide images in \(output.path)")
} catch {
    fputs("Guide rendering failed: \(error.localizedDescription)\n", stderr)
    exit(1)
}
