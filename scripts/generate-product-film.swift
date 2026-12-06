import AppKit
import Foundation

// A short product-film renderer.  It deliberately uses the exported production
// button artwork rather than redrawing a substitute logo for the video.

let args = CommandLine.arguments
guard args.count == 4 else {
    fputs("Usage: generate-product-film.swift <extension-root> <ffmpeg-path> <output-mp4>\n", stderr)
    exit(1)
}

let root = URL(fileURLWithPath: args[1], isDirectory: true)
let ffmpegPath = args[2]
let output = URL(fileURLWithPath: args[3])
let canvas = NSSize(width: 1920, height: 1080)
let fps = 30
let duration = 24.0
let frameCount = Int(duration * Double(fps))

guard let moon = NSImage(contentsOf: root.appendingPathComponent("artwork/export/CClone-C-Moon-4096.png")),
      let star = NSImage(contentsOf: root.appendingPathComponent("artwork/export/CClone-C-Star-4096.png")),
      let sun = NSImage(contentsOf: root.appendingPathComponent("artwork/export/CClone-C-Sun-4096.png")) else {
    fputs("Missing exported Cyan Copy icon artwork.\n", stderr)
    exit(1)
}

enum Ink {
    static let midnight = NSColor(srgbRed: 0.031, green: 0.051, blue: 0.078, alpha: 1)
    static let navy = NSColor(srgbRed: 0.056, green: 0.094, blue: 0.137, alpha: 1)
    static let bluePanel = NSColor(srgbRed: 0.078, green: 0.125, blue: 0.181, alpha: 1)
    static let premiere = NSColor(srgbRed: 0.196, green: 0.196, blue: 0.196, alpha: 1)
    static let premiereDark = NSColor(srgbRed: 0.122, green: 0.122, blue: 0.122, alpha: 1)
    static let white = NSColor(srgbRed: 0.965, green: 0.973, blue: 0.988, alpha: 1)
    static let mist = NSColor(srgbRed: 0.678, green: 0.741, blue: 0.812, alpha: 1)
    static let cyan = NSColor(srgbRed: 0.196, green: 0.827, blue: 0.855, alpha: 1)
    static let cyanSoft = NSColor(srgbRed: 0.112, green: 0.427, blue: 0.514, alpha: 1)
    static let yellow = NSColor(srgbRed: 1.0, green: 0.824, blue: 0.267, alpha: 1)
    static let blue = NSColor(srgbRed: 0.125, green: 0.471, blue: 0.784, alpha: 1)
}

func clamp(_ value: CGFloat, _ low: CGFloat = 0, _ high: CGFloat = 1) -> CGFloat {
    min(max(value, low), high)
}

func smooth(_ value: CGFloat) -> CGFloat {
    let v = clamp(value)
    return v * v * (3 - 2 * v)
}

func fade(_ time: Double, _ begin: Double, _ end: Double, edge: Double = 0.55) -> CGFloat {
    let enter = smooth(CGFloat((time - begin) / edge))
    let leave = 1 - smooth(CGFloat((time - (end - edge)) / edge))
    return clamp(enter) * clamp(leave)
}

func spring(_ time: CGFloat) -> CGFloat {
    let t = clamp(time)
    return 1 + 0.13 * exp(-9 * t) * sin(18 * t)
}

func chineseFont(_ size: CGFloat, _ weight: NSFont.Weight = .regular) -> NSFont {
    let candidate: String
    switch weight {
    case .bold, .heavy, .semibold: candidate = "PingFang SC Semibold"
    case .medium: candidate = "PingFang SC Medium"
    default: candidate = "PingFang SC Regular"
    }
    return NSFont(name: candidate, size: size) ?? NSFont.systemFont(ofSize: size, weight: weight)
}

func displayFont(_ size: CGFloat, _ weight: NSFont.Weight = .regular) -> NSFont {
    NSFont(name: "SF Pro Display", size: size) ?? NSFont.systemFont(ofSize: size, weight: weight)
}

func rounded(_ rect: NSRect, radius: CGFloat, fill: NSColor, stroke: NSColor? = nil, width: CGFloat = 1) {
    let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    fill.setFill()
    path.fill()
    if let stroke {
        stroke.setStroke()
        path.lineWidth = width
        path.stroke()
    }
}

func line(_ start: NSPoint, _ end: NSPoint, color: NSColor, width: CGFloat = 1, alpha: CGFloat = 1) {
    let path = NSBezierPath()
    path.move(to: start)
    path.line(to: end)
    color.withAlphaComponent(alpha).setStroke()
    path.lineWidth = width
    path.stroke()
}

func gradient(_ rect: NSRect, from: NSColor, to: NSColor, angle: CGFloat = 0) {
    NSGradient(starting: from, ending: to)?.draw(in: rect, angle: angle)
}

func text(_ content: String, rect: NSRect, size: CGFloat, color: NSColor, weight: NSFont.Weight = .regular, cjk: Bool = false, tracking: CGFloat = 0, alignment: NSTextAlignment = .left, alpha: CGFloat = 1) {
    let style = NSMutableParagraphStyle()
    style.alignment = alignment
    style.lineBreakMode = .byTruncatingTail
    let attributes: [NSAttributedString.Key: Any] = [
        .font: cjk ? chineseFont(size, weight) : displayFont(size, weight),
        .foregroundColor: color.withAlphaComponent(alpha),
        .kern: tracking,
        .paragraphStyle: style
    ]
    NSAttributedString(string: content, attributes: attributes).draw(in: rect)
}

func glowingText(_ content: String, rect: NSRect, size: CGFloat, color: NSColor, cjk: Bool = false, alpha: CGFloat = 1) {
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = color.withAlphaComponent(0.42 * alpha)
    shadow.shadowBlurRadius = 18
    shadow.shadowOffset = .zero
    shadow.set()
    text(content, rect: rect, size: size, color: color, weight: .medium, cjk: cjk, tracking: 1.5, alpha: alpha)
    NSGraphicsContext.restoreGraphicsState()
}

func drawIcon(_ image: NSImage, center: NSPoint, size: CGFloat, scale: CGFloat = 1, rotation: CGFloat = 0, alpha: CGFloat = 1, glow: NSColor? = nil) {
    NSGraphicsContext.saveGraphicsState()
    if let glow {
        let shadow = NSShadow()
        shadow.shadowColor = glow.withAlphaComponent(0.52 * alpha)
        shadow.shadowBlurRadius = 30 * scale
        shadow.shadowOffset = .zero
        shadow.set()
    }
    let transform = NSAffineTransform()
    transform.translateX(by: center.x, yBy: center.y)
    transform.rotate(byDegrees: rotation)
    transform.scale(by: scale)
    transform.translateX(by: -size / 2, yBy: -size / 2)
    transform.concat()
    image.draw(in: NSRect(x: 0, y: 0, width: size, height: size), from: .zero, operation: .sourceOver, fraction: alpha)
    NSGraphicsContext.restoreGraphicsState()
}

func circle(_ center: NSPoint, radius: CGFloat, color: NSColor, alpha: CGFloat = 1, stroke: Bool = false, width: CGFloat = 1) {
    let path = NSBezierPath(ovalIn: NSRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    if stroke {
        color.withAlphaComponent(alpha).setStroke()
        path.lineWidth = width
        path.stroke()
    } else {
        color.withAlphaComponent(alpha).setFill()
        path.fill()
    }
}

func capsule(_ title: String, rect: NSRect, fill: NSColor, foreground: NSColor, cjk: Bool = false, alpha: CGFloat = 1) {
    rounded(rect, radius: rect.height / 2, fill: fill.withAlphaComponent(alpha))
    text(title, rect: NSRect(x: rect.origin.x + 16, y: rect.origin.y + 6, width: rect.width - 32, height: rect.height - 10), size: rect.height * 0.43, color: foreground, weight: .medium, cjk: cjk, alignment: .center, alpha: alpha)
}

func drawBackground(_ time: Double) {
    gradient(NSRect(origin: .zero, size: canvas), from: Ink.midnight, to: Ink.navy, angle: 26)
    let wave = CGFloat(sin(time * 0.45))
    let bloomCenter = NSPoint(x: 1320 + wave * 90, y: 850)
    for index in stride(from: 10, through: 1, by: -1) {
        let amount = CGFloat(index) / 10
        circle(bloomCenter, radius: 110 + amount * 300, color: Ink.cyan, alpha: 0.0045 * amount)
    }
    let amberCenter = NSPoint(x: 1680 - wave * 45, y: 215)
    for index in stride(from: 7, through: 1, by: -1) {
        let amount = CGFloat(index) / 7
        circle(amberCenter, radius: 75 + amount * 190, color: Ink.yellow, alpha: 0.0035 * amount)
    }
    for index in 0..<24 {
        let i = Double(index)
        let x = CGFloat((sin(i * 77.2 + time * 0.23) * 0.5 + 0.5) * 1920)
        let y = CGFloat((sin(i * 23.7 + time * 0.37 + 1.2) * 0.5 + 0.5) * 1080)
        circle(NSPoint(x: x, y: y), radius: index % 3 == 0 ? 1.8 : 1.0, color: index % 4 == 0 ? Ink.cyan : Ink.white, alpha: 0.12)
    }
    for x in stride(from: CGFloat(0), through: canvas.width, by: 160) {
        line(NSPoint(x: x, y: 0), NSPoint(x: x, y: canvas.height), color: Ink.white, width: 1, alpha: 0.018)
    }
    for y in stride(from: CGFloat(0), through: canvas.height, by: 135) {
        line(NSPoint(x: 0, y: y), NSPoint(x: canvas.width, y: y), color: Ink.white, width: 1, alpha: 0.014)
    }
}

func drawScanlines(_ time: Double, alpha: CGFloat = 1) {
    let offset = CGFloat(Int(time * 38) % 6)
    for y in stride(from: offset, through: canvas.height, by: 6) {
        line(NSPoint(x: 0, y: y), NSPoint(x: canvas.width, y: y), color: Ink.white, width: 1, alpha: 0.014 * alpha)
    }
    let sweep = CGFloat(fmod(time * 84, 1320)) - 180
    gradient(NSRect(x: 0, y: sweep, width: canvas.width, height: 74), from: Ink.cyan.withAlphaComponent(0), to: Ink.cyan.withAlphaComponent(0.055 * alpha), angle: 90)
}

func drawGlitchText(_ content: String, rect: NSRect, size: CGFloat, cjk: Bool, alpha: CGFloat, phase: CGFloat = 0, alignment: NSTextAlignment = .center) {
    let jitter = sin(phase * 17.0) * 4.0
    text(content, rect: rect.offsetBy(dx: -jitter, dy: 0), size: size, color: Ink.cyan, weight: .medium, cjk: cjk, tracking: 2.2, alignment: alignment, alpha: alpha * 0.36)
    text(content, rect: rect.offsetBy(dx: jitter, dy: 1.5), size: size, color: Ink.yellow, weight: .medium, cjk: cjk, tracking: 2.2, alignment: alignment, alpha: alpha * 0.26)
    text(content, rect: rect, size: size, color: Ink.white, weight: .medium, cjk: cjk, tracking: 2.2, alignment: alignment, alpha: alpha)
}

func drawMarker(_ center: NSPoint, color: NSColor, alpha: CGFloat, radius: CGFloat = 4) {
    circle(center, radius: radius, color: color, alpha: alpha)
    line(NSPoint(x: center.x - 18, y: center.y), NSPoint(x: center.x - 7, y: center.y), color: color, width: 1, alpha: alpha * 0.56)
    line(NSPoint(x: center.x + 7, y: center.y), NSPoint(x: center.x + 18, y: center.y), color: color, width: 1, alpha: alpha * 0.56)
}

func drawTimecode(_ code: String, origin: NSPoint, size: CGFloat, color: NSColor, alpha: CGFloat, tracking: CGFloat = 2) {
    text(code, rect: NSRect(x: origin.x, y: origin.y, width: 1160, height: size * 1.2), size: size, color: color, weight: .medium, tracking: tracking, alpha: alpha)
}

func drawCinematicBars(_ alpha: CGFloat = 1) {
    NSColor.black.withAlphaComponent(0.72 * alpha).setFill()
    NSRect(x: 0, y: 0, width: canvas.width, height: 34).fill()
    NSRect(x: 0, y: canvas.height - 34, width: canvas.width, height: 34).fill()
}

func drawWindowChrome(_ rect: NSRect, alpha: CGFloat = 1) {
    rounded(rect, radius: 26, fill: Ink.premiereDark.withAlphaComponent(alpha), stroke: Ink.white.withAlphaComponent(0.10 * alpha), width: 1)
    rounded(NSRect(x: rect.origin.x, y: rect.maxY - 54, width: rect.width, height: 54), radius: 25, fill: NSColor(white: 0.12, alpha: alpha))
    rounded(NSRect(x: rect.origin.x, y: rect.maxY - 54, width: rect.width, height: 28), radius: 0, fill: NSColor(white: 0.12, alpha: alpha))
    circle(NSPoint(x: rect.origin.x + 31, y: rect.maxY - 27), radius: 6, color: NSColor(srgbRed: 0.97, green: 0.39, blue: 0.38, alpha: 1), alpha: alpha)
    circle(NSPoint(x: rect.origin.x + 52, y: rect.maxY - 27), radius: 6, color: Ink.yellow, alpha: alpha)
    circle(NSPoint(x: rect.origin.x + 73, y: rect.maxY - 27), radius: 6, color: NSColor(srgbRed: 0.36, green: 0.83, blue: 0.45, alpha: 1), alpha: alpha)
}

func drawPremierePanel(_ rect: NSRect, time: Double, alpha: CGFloat = 1) {
    drawWindowChrome(rect, alpha: alpha)
    let content = NSRect(x: rect.origin.x + 16, y: rect.origin.y + 16, width: rect.width - 32, height: rect.height - 86)
    let left = NSRect(x: content.origin.x, y: content.origin.y, width: content.width * 0.66, height: content.height)
    let right = NSRect(x: left.maxX + 12, y: content.origin.y, width: content.maxX - left.maxX - 12, height: content.height)
    rounded(left, radius: 13, fill: NSColor(white: 0.15, alpha: alpha))
    rounded(right, radius: 13, fill: Ink.premiere.withAlphaComponent(alpha))
    text("EDIT", rect: NSRect(x: left.origin.x + 24, y: left.maxY - 44, width: 120, height: 28), size: 15, color: Ink.mist, weight: .medium, tracking: 2.4, alpha: alpha)
    let preview = NSRect(x: left.origin.x + 24, y: left.maxY - 278, width: left.width - 48, height: 204)
    gradient(preview, from: NSColor(srgbRed: 0.055, green: 0.114, blue: 0.18, alpha: alpha), to: NSColor(srgbRed: 0.026, green: 0.050, blue: 0.084, alpha: alpha), angle: 22)
    for n in 0..<5 {
        let x = preview.origin.x + CGFloat(n) * 94
        rounded(NSRect(x: x, y: preview.origin.y + 34, width: 68, height: 115), radius: 4, fill: (n == 2 ? Ink.cyanSoft : NSColor(white: 0.20, alpha: 1)).withAlphaComponent(alpha))
    }
    let timeline = NSRect(x: left.origin.x + 24, y: left.origin.y + 28, width: left.width - 48, height: 182)
    for row in 0..<4 {
        let y = timeline.origin.y + CGFloat(row) * 37
        rounded(NSRect(x: timeline.origin.x, y: y, width: timeline.width, height: 27), radius: 4, fill: NSColor(white: row == 1 ? 0.13 : 0.115, alpha: alpha))
        for clip in 0..<4 {
            let w = CGFloat(80 + (clip * 17) % 61)
            let x = timeline.origin.x + CGFloat(clip) * 145 + CGFloat(row % 2) * 22
            rounded(NSRect(x: x, y: y + 3, width: w, height: 21), radius: 3, fill: (row == 1 ? Ink.blue : NSColor(srgbRed: 0.16, green: 0.27, blue: 0.40, alpha: 1)).withAlphaComponent(alpha))
        }
    }
    let playheadX = timeline.origin.x + 230 + CGFloat(sin(time * 3.2)) * 12
    line(NSPoint(x: playheadX, y: timeline.origin.y - 8), NSPoint(x: playheadX, y: timeline.maxY + 6), color: Ink.cyan, width: 2, alpha: 0.86 * alpha)
    text("Cyan Copy", rect: NSRect(x: right.origin.x + 20, y: right.maxY - 50, width: right.width - 42, height: 28), size: 20, color: Ink.white, weight: .medium, alpha: alpha)
    line(NSPoint(x: right.origin.x + 20, y: right.maxY - 65), NSPoint(x: right.maxX - 20, y: right.maxY - 65), color: Ink.white, alpha: 0.12 * alpha)
    let centers = [NSPoint(x: right.origin.x + 62, y: right.maxY - 132), NSPoint(x: right.origin.x + 133, y: right.maxY - 132), NSPoint(x: right.origin.x + 204, y: right.maxY - 132)]
    let pulse = CGFloat((sin(time * 5) + 1) / 2)
    drawIcon(moon, center: centers[0], size: 57, scale: 1 + pulse * 0.025, alpha: alpha)
    drawIcon(star, center: centers[1], size: 57, scale: 1 + pulse * 0.035, alpha: alpha)
    drawIcon(sun, center: centers[2], size: 57, scale: 1 + pulse * 0.025, alpha: alpha)
    circle(NSPoint(x: right.origin.x + 18, y: right.origin.y + 18), radius: 4, color: Ink.white, alpha: 0.26 * alpha, stroke: true, width: 1)
}

func drawIntro(_ time: Double) {
    let alpha = fade(time, 0, 3.05, edge: 0.52)
    guard alpha > 0 else { return }
    let local = CGFloat(time)
    let progress = smooth(local / 1.72)
    let iconScale = 0.54 + 0.46 * spring(progress)
    let ghostAlpha = alpha * clamp(1 - progress * 1.2)
    drawTimecode("SAVE  AS", origin: NSPoint(x: 154, y: 696), size: 196, color: Ink.white, alpha: ghostAlpha * 0.075, tracking: 18)
    drawTimecode("SAVE  AS", origin: NSPoint(x: 166, y: 426), size: 196, color: Ink.cyan, alpha: ghostAlpha * 0.045, tracking: 18)
    for index in 0..<10 {
        let amount = CGFloat(index) / 9
        let x = 340 + amount * 1240
        let y = 746 + sin(amount * .pi * 2 + local * 4) * 18
        line(NSPoint(x: x, y: y), NSPoint(x: x + 58, y: y), color: index % 2 == 0 ? Ink.cyan : Ink.yellow, width: 1.5, alpha: alpha * (0.16 + amount * 0.08))
    }
    let center = NSPoint(x: 960, y: 610)
    for ring in stride(from: 4, through: 1, by: -1) {
        let radius = 84 + CGFloat(ring) * 36 + (1 - progress) * 86
        circle(center, radius: radius, color: Ink.cyan, alpha: alpha * 0.045 * CGFloat(ring), stroke: true, width: 1)
    }
    drawIcon(star, center: center, size: 276, scale: iconScale, rotation: 9 * (1 - progress), alpha: alpha, glow: Ink.cyan)
    drawGlitchText("别把时间，浪费在重来。", rect: NSRect(x: 160, y: 316, width: 1600, height: 98), size: 72, cjk: true, alpha: alpha, phase: local)
    text("CYAN COPY / 01", rect: NSRect(x: 166, y: 232, width: 480, height: 28), size: 16, color: Ink.cyan, weight: .medium, tracking: 4, alpha: alpha * 0.88)
    line(NSPoint(x: 166, y: 218), NSPoint(x: 1754, y: 218), color: Ink.white, width: 1, alpha: alpha * 0.14)
}

func drawProductReveal(_ time: Double) {
    let alpha = fade(time, 3.18, 6.38, edge: 0.48)
    guard alpha > 0 else { return }
    let local = CGFloat(time - 3.18)
    let drift = smooth(local / 1.4)
    text("DATE / VERSION", rect: NSRect(x: 142, y: 874, width: 420, height: 28), size: 16, color: Ink.cyan, weight: .medium, tracking: 4, alpha: alpha)
    text("日期往前。版本归位。", rect: NSRect(x: 140, y: 798, width: 780, height: 76), size: 58, color: Ink.white, weight: .medium, cjk: true, alpha: alpha)
    let oldX = 170 - 330 * smooth((local - 0.50) / 0.72)
    let newX = 910 + 760 * (1 - smooth((local - 0.66) / 0.80))
    drawTimecode("0908", origin: NSPoint(x: oldX, y: 426), size: 286, color: Ink.mist, alpha: alpha * 0.72, tracking: 9)
    drawTimecode("0909", origin: NSPoint(x: newX, y: 426), size: 286, color: Ink.white, alpha: alpha * clamp((local - 0.54) / 0.38), tracking: 9)
    for index in 0..<8 {
        let y = 300 + CGFloat(index) * 39
        let width = 310 + CGFloat((index * 77) % 260)
        let startX = 188 + CGFloat(index % 2) * 65
        line(NSPoint(x: startX, y: y), NSPoint(x: startX + width, y: y), color: Ink.white, width: 1, alpha: alpha * 0.095)
        line(NSPoint(x: 1402 - width, y: y), NSPoint(x: 1402, y: y), color: Ink.cyan, width: 1, alpha: alpha * 0.12)
    }
    let cutX = 908 + 190 * drift
    line(NSPoint(x: cutX, y: 210), NSPoint(x: cutX, y: 806), color: Ink.cyan, width: 2.5, alpha: alpha * 0.9)
    for offset in [-32, 30] {
        line(NSPoint(x: cutX + CGFloat(offset), y: 210), NSPoint(x: cutX + CGFloat(offset), y: 806), color: Ink.cyan, width: 1, alpha: alpha * 0.18)
    }
    let starCenter = NSPoint(x: 970, y: 685)
    for ring in stride(from: 3, through: 1, by: -1) {
        circle(starCenter, radius: 54 + CGFloat(ring) * 22 + 16 * sin(local * 4), color: Ink.cyan, alpha: alpha * 0.07 * CGFloat(ring), stroke: true, width: 1)
    }
    drawIcon(star, center: starCenter, size: 176, scale: 1, rotation: 0, alpha: alpha, glow: Ink.cyan)
    text("0908  →  0909", rect: NSRect(x: 1410, y: 178, width: 350, height: 26), size: 18, color: Ink.mist, weight: .medium, tracking: 2, alignment: .right, alpha: alpha * 0.7)
}

func drawBin(_ rect: NSRect, name: String, version: String, alpha: CGFloat, accent: NSColor, ghost: Bool = false) {
    rounded(rect, radius: 18, fill: NSColor(white: ghost ? 0.11 : 0.15, alpha: alpha), stroke: accent.withAlphaComponent(0.55 * alpha), width: 1.5)
    rounded(NSRect(x: rect.origin.x + 24, y: rect.maxY - 58, width: 38, height: 27), radius: 5, fill: accent.withAlphaComponent(0.82 * alpha))
    text(name, rect: NSRect(x: rect.origin.x + 80, y: rect.maxY - 58, width: rect.width - 104, height: 30), size: 23, color: Ink.white, weight: .medium, alpha: alpha)
    text(version, rect: NSRect(x: rect.origin.x + 24, y: rect.origin.y + 25, width: rect.width - 48, height: 28), size: 19, color: Ink.mist, alpha: alpha)
}

func drawCloneScene(_ time: Double) {
    let alpha = fade(time, 6.55, 10.28, edge: 0.46)
    guard alpha > 0 else { return }
    let local = CGFloat(time - 6.55)
    text("COPY / DIRECT SEQUENCES", rect: NSRect(x: 144, y: 874, width: 490, height: 27), size: 16, color: Ink.cyan, weight: .medium, tracking: 3.8, alpha: alpha)
    drawGlitchText("日期向前。版本归位。", rect: NSRect(x: 140, y: 792, width: 1080, height: 74), size: 60, cjk: true, alpha: alpha, phase: local, alignment: .left)
    let pathY: CGFloat = 512
    line(NSPoint(x: 142, y: pathY), NSPoint(x: 1778, y: pathY), color: Ink.white, width: 1, alpha: alpha * 0.18)
    let travel = smooth((local - 0.34) / 1.38)
    let headX = 262 + travel * 1280
    for index in 0..<8 {
        let trail = max(0, headX - CGFloat(index) * 88)
        let length = 56 + CGFloat(index % 3) * 25
        rounded(NSRect(x: trail - length, y: pathY - 15 - CGFloat(index % 2) * 30, width: length, height: 10), radius: 5, fill: Ink.cyan.withAlphaComponent(alpha * (0.40 - CGFloat(index) * 0.038)))
    }
    line(NSPoint(x: headX, y: 300), NSPoint(x: headX, y: 718), color: Ink.cyan, width: 2, alpha: alpha * 0.9)
    drawMarker(NSPoint(x: headX, y: pathY), color: Ink.cyan, alpha: alpha, radius: 6)
    let targetAlpha = alpha * clamp((local - 1.02) / 0.46)
    drawTimecode("0908", origin: NSPoint(x: 188, y: 390), size: 116, color: Ink.mist, alpha: alpha * 0.34, tracking: 4)
    drawTimecode("0909", origin: NSPoint(x: 1210, y: 390), size: 116, color: Ink.cyan, alpha: targetAlpha, tracking: 4)
    for index in 0..<6 {
        let d = CGFloat(index)
        let x = 1470 + sin(local * 3 + d) * 65
        let y = 720 - d * 58
        line(NSPoint(x: x, y: y), NSPoint(x: x + 120 - d * 12, y: y), color: Ink.white, width: 1, alpha: alpha * (0.20 - d * 0.02))
    }
    let c = NSPoint(x: 1500, y: 690)
    for ring in stride(from: 3, through: 1, by: -1) {
        circle(c, radius: 44 + CGFloat(ring) * 25 + sin(local * 7) * 5, color: Ink.cyan, alpha: alpha * 0.05 * CGFloat(ring), stroke: true, width: 1)
    }
    drawIcon(star, center: c, size: 154, alpha: alpha, glow: Ink.cyan)
    text("复制直属序列 / 原始内容不动", rect: NSRect(x: 142, y: 192, width: 930, height: 32), size: 21, color: Ink.mist, weight: .medium, cjk: true, alpha: alpha)
}

func drawWaveform(_ rect: NSRect, phase: CGFloat, alpha: CGFloat) {
    let path = NSBezierPath()
    for x in stride(from: rect.minX, through: rect.maxX, by: 4) {
        let normalized = (x - rect.minX) / rect.width
        let amplitude = 0.30 + 0.65 * abs(sin(normalized * 17 + phase))
        let y = rect.midY + sin(normalized * 79 + phase * 2.7) * amplitude * rect.height * 0.36
        if x == rect.minX { path.move(to: NSPoint(x: x, y: y)) } else { path.line(to: NSPoint(x: x, y: y)) }
    }
    Ink.cyan.withAlphaComponent(0.78 * alpha).setStroke()
    path.lineWidth = 1.5
    path.stroke()
}

func drawDurationScene(_ time: Double) {
    let alpha = fade(time, 10.50, 14.48, edge: 0.48)
    guard alpha > 0 else { return }
    let local = CGFloat(time - 10.50)
    text("IN / OUT", rect: NSRect(x: 142, y: 874, width: 330, height: 27), size: 16, color: Ink.yellow, weight: .medium, tracking: 4, alpha: alpha)
    drawGlitchText("让时长，回到它该有的位置。", rect: NSRect(x: 140, y: 790, width: 1320, height: 76), size: 58, cjk: true, alpha: alpha, phase: local, alignment: .left)
    let leftBound = 164 + smooth((local - 0.2) / 1.1) * 206
    let rightBound = 1756 - smooth((local - 0.2) / 1.1) * 206
    line(NSPoint(x: leftBound, y: 254), NSPoint(x: leftBound, y: 705), color: Ink.yellow, width: 2.5, alpha: alpha)
    line(NSPoint(x: rightBound, y: 254), NSPoint(x: rightBound, y: 705), color: Ink.yellow, width: 2.5, alpha: alpha)
    line(NSPoint(x: leftBound, y: 705), NSPoint(x: leftBound + 24, y: 705), color: Ink.yellow, width: 2.5, alpha: alpha)
    line(NSPoint(x: rightBound - 24, y: 705), NSPoint(x: rightBound, y: 705), color: Ink.yellow, width: 2.5, alpha: alpha)
    let waveform = NSRect(x: leftBound + 42, y: 328, width: rightBound - leftBound - 84, height: 116)
    for offset in [-1, 1] {
        drawWaveform(waveform.offsetBy(dx: 0, dy: CGFloat(offset) * 16), phase: local * 3.4 + CGFloat(offset), alpha: alpha * 0.35)
    }
    drawWaveform(waveform, phase: local * 4.2, alpha: alpha)
    let morph = smooth((local - 1.05) / 0.70)
    let oldY = 488 - morph * 168
    let newY = 488 + (1 - morph) * 168
    drawTimecode("1m38s", origin: NSPoint(x: 384, y: oldY), size: 222, color: Ink.mist, alpha: alpha * (1 - morph), tracking: 7)
    drawTimecode("1m52s", origin: NSPoint(x: 384, y: newY), size: 222, color: Ink.white, alpha: alpha * morph, tracking: 7)
    line(NSPoint(x: 370, y: 470), NSPoint(x: 1538, y: 470), color: Ink.white, width: 1, alpha: alpha * 0.13)
    let c = NSPoint(x: 1582, y: 692)
    for ring in stride(from: 3, through: 1, by: -1) {
        circle(c, radius: 46 + CGFloat(ring) * 24 + sin(local * 7) * 4, color: Ink.yellow, alpha: alpha * 0.06 * CGFloat(ring), stroke: true, width: 1)
    }
    drawIcon(moon, center: c, size: 158, alpha: alpha, glow: Ink.yellow)
    text("IN / OUT → NAME", rect: NSRect(x: 142, y: 184, width: 410, height: 28), size: 17, color: Ink.mist, weight: .medium, tracking: 3, alpha: alpha)
}

func lock(_ center: NSPoint, alpha: CGFloat) {
    let body = NSRect(x: center.x - 17, y: center.y - 15, width: 34, height: 28)
    rounded(body, radius: 5, fill: Ink.cyan.withAlphaComponent(0.20 * alpha), stroke: Ink.cyan.withAlphaComponent(0.72 * alpha), width: 1.5)
    let shackle = NSBezierPath()
    shackle.appendArc(withCenter: NSPoint(x: center.x, y: center.y + 12), radius: 11, startAngle: 0, endAngle: 180, clockwise: false)
    Ink.cyan.withAlphaComponent(0.72 * alpha).setStroke(); shackle.lineWidth = 2; shackle.stroke()
}

func drawProtectionScene(_ time: Double) {
    let alpha = fade(time, 14.72, 18.48, edge: 0.46)
    guard alpha > 0 else { return }
    let local = CGFloat(time - 14.72)
    drawGlitchText("只改名称。其余，原封不动。", rect: NSRect(x: 174, y: 782, width: 1570, height: 80), size: 62, cjk: true, alpha: alpha, phase: local)
    let timelineY: CGFloat = 510
    for row in 0..<3 {
        let y = timelineY - CGFloat(row) * 74
        line(NSPoint(x: 140, y: y), NSPoint(x: 1780, y: y), color: Ink.white, width: 1, alpha: alpha * (0.15 - CGFloat(row) * 0.025))
        for piece in 0..<7 {
            let x = 164 + CGFloat(piece) * 222 + CGFloat(row) * 44
            let width = 102 + CGFloat((piece * 19 + row * 17) % 80)
            rounded(NSRect(x: x, y: y - 16, width: width, height: 31), radius: 4, fill: (row == 1 ? Ink.blue : Ink.bluePanel).withAlphaComponent(alpha * 0.7))
        }
    }
    let passing = 120 + smooth((local - 0.54) / 1.5) * 1490
    rounded(NSRect(x: passing - 146, y: timelineY + 50, width: 292, height: 48), radius: 24, fill: Ink.cyan.withAlphaComponent(alpha * 0.22), stroke: Ink.cyan.withAlphaComponent(alpha * 0.72), width: 1)
    text("CUT  1m52s_0909", rect: NSRect(x: passing - 126, y: timelineY + 63, width: 252, height: 23), size: 16, color: Ink.white, weight: .medium, tracking: 1.2, alignment: .center, alpha: alpha)
    line(NSPoint(x: passing, y: timelineY - 192), NSPoint(x: passing, y: timelineY + 130), color: Ink.cyan, width: 2, alpha: alpha * 0.78)
    for (index, label) in ["素材", "剪辑", "效果"].enumerated() {
        let x = 252 + CGFloat(index) * 470
        text(label, rect: NSRect(x: x, y: 252, width: 340, height: 38), size: 29, color: Ink.mist, cjk: true, alignment: .center, alpha: alpha * 0.72)
        text(index == 0 ? "MEDIA" : index == 1 ? "EDITS" : "EFFECTS", rect: NSRect(x: x, y: 222, width: 340, height: 22), size: 14, color: Ink.cyan, weight: .medium, tracking: 2.6, alignment: .center, alpha: alpha * 0.64)
    }
    text("它们在原处。", rect: NSRect(x: 140, y: 166, width: 520, height: 34), size: 23, color: Ink.white, weight: .medium, cjk: true, alpha: alpha)
}

func drawOutro(_ time: Double) {
    let alpha = fade(time, 18.72, 24.05, edge: 0.56)
    guard alpha > 0 else { return }
    let local = CGFloat(time - 18.72)
    let locations = [NSPoint(x: 734, y: 662), NSPoint(x: 960, y: 662), NSPoint(x: 1186, y: 662)]
    let icons = [(moon, Ink.yellow), (star, Ink.cyan), (sun, Ink.yellow)]
    for (index, entry) in icons.enumerated() {
        let center = locations[index]
        let delay = CGFloat(index) * 0.16
        let entryAmount = smooth((local - delay) / 0.56)
        let trailX = center.x - (1 - entryAmount) * 160
        for ghost in 0..<3 {
            let shift = CGFloat(ghost + 1) * 22
            drawIcon(entry.0, center: NSPoint(x: trailX - shift, y: center.y), size: 166, scale: 1, alpha: alpha * entryAmount * (0.065 - CGFloat(ghost) * 0.016), glow: entry.1)
        }
        for ring in stride(from: 3, through: 1, by: -1) {
            circle(center, radius: 70 + CGFloat(ring) * 31 + (1 - entryAmount) * 80, color: entry.1, alpha: alpha * entryAmount * 0.038 * CGFloat(ring), stroke: true, width: 1)
        }
        drawIcon(entry.0, center: NSPoint(x: trailX, y: center.y), size: 166, scale: 1, alpha: alpha * entryAmount, glow: entry.1)
    }
    let copyAlpha = alpha * smooth((local - 0.72) / 0.55)
    glowingText("Cyan Copy", rect: NSRect(x: 300, y: 448, width: 1320, height: 84), size: 72, color: Ink.white, alpha: copyAlpha)
    text("下一版，仍是你的剪辑。", rect: NSRect(x: 300, y: 389, width: 1320, height: 42), size: 31, color: Ink.mist, cjk: true, alignment: .center, alpha: copyAlpha)
    line(NSPoint(x: 748, y: 342), NSPoint(x: 1172, y: 342), color: Ink.white, width: 1, alpha: copyAlpha * 0.18)
    text("PREMIERE PRO 2025+", rect: NSRect(x: 300, y: 284, width: 1320, height: 24), size: 16, color: Ink.cyan, weight: .medium, tracking: 4, alignment: .center, alpha: copyAlpha)
}

func renderFrame(_ time: Double) -> Data? {
    autoreleasepool {
        let image = NSImage(size: canvas)
        image.lockFocus()
        drawBackground(time)
        drawScanlines(time, alpha: 0.72)
        drawIntro(time)
        drawProductReveal(time)
        drawCloneScene(time)
        drawDurationScene(time)
        drawProtectionScene(time)
        drawOutro(time)
        drawCinematicBars()
        image.unlockFocus()
        guard let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff) else { return nil }
        return bitmap.representation(using: .png, properties: [:])
    }
}

let encoder = Process()
encoder.executableURL = URL(fileURLWithPath: ffmpegPath)
encoder.arguments = [
    "-hide_banner", "-loglevel", "error", "-y",
    "-f", "image2pipe", "-vcodec", "png", "-framerate", "\(fps)", "-i", "-",
    "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p",
    "-movflags", "+faststart", output.path
]
let input = Pipe()
encoder.standardInput = input
encoder.standardError = FileHandle.standardError

do {
    try encoder.run()
    for frame in 0..<frameCount {
        guard let png = renderFrame(Double(frame) / Double(fps)) else {
            fputs("Unable to encode film frame \(frame).\n", stderr)
            input.fileHandleForWriting.closeFile()
            encoder.terminate()
            exit(1)
        }
        input.fileHandleForWriting.write(png)
    }
    input.fileHandleForWriting.closeFile()
    encoder.waitUntilExit()
    guard encoder.terminationStatus == 0 else {
        fputs("ffmpeg failed while encoding product film.\n", stderr)
        exit(1)
    }
    print("Created commercial product-film picture: \(output.path)")
} catch {
    fputs("Unable to start ffmpeg: \(error.localizedDescription)\n", stderr)
    exit(1)
}
