// Draws the app icon: a clean disk with a sparkle, ringed like the popover's disk gauge.
// Usage: swift scripts/make-icon.swift [preview.png]   (run again only when the drawing changes)
import AppKit

func color(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255, alpha: alpha
    )
}

func draw(size: Int) -> Data {
    let side = CGFloat(size)
    let context = CGContext(
        data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!

    // macOS icon grid: 824/1024 body with a continuous-corner radius.
    let body = CGRect(x: 0, y: 0, width: side, height: side).insetBy(dx: side * 0.0977, dy: side * 0.0977)
    let corner = body.width * 0.225
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -side * 0.01), blur: side * 0.03, color: color(0x000000, 0.35))
    context.addPath(CGPath(roundedRect: body, cornerWidth: corner, cornerHeight: corner, transform: nil))
    context.setFillColor(color(0x2B3A8C))
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(CGPath(roundedRect: body, cornerWidth: corner, cornerHeight: corner, transform: nil))
    context.clip()
    let background = CGGradient(colorsSpace: nil, colors: [color(0x4C7DFF), color(0x3A3FC4), color(0x23206E)] as CFArray, locations: [0, 0.55, 1])!
    context.drawLinearGradient(background, start: CGPoint(x: body.minX, y: body.maxY), end: CGPoint(x: body.maxX, y: body.minY), options: [])

    let center = CGPoint(x: body.midX, y: body.midY - body.height * 0.02)
    let ring = body.width * 0.335
    let ringWidth = body.width * 0.07

    // Track and the mint "free space" arc, like the popover's disk ring.
    context.setLineCap(.round)
    context.setLineWidth(ringWidth)
    context.setStrokeColor(color(0xFFFFFF, 0.16))
    context.addArc(center: center, radius: ring, startAngle: 0, endAngle: 2 * .pi, clockwise: false)
    context.strokePath()
    context.setStrokeColor(color(0x6FF2C8))
    context.addArc(center: center, radius: ring, startAngle: .pi / 2, endAngle: .pi / 2 - 0.7 * 2 * .pi, clockwise: true)
    context.strokePath()

    // The disk platter.
    let platter = ring - ringWidth * 1.05
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -side * 0.008), blur: side * 0.02, color: color(0x0B0F3A, 0.45))
    context.addEllipse(in: CGRect(x: center.x - platter, y: center.y - platter, width: platter * 2, height: platter * 2))
    context.setFillColor(color(0xF4F7FF))
    context.fillPath()
    context.restoreGState()
    context.saveGState()
    context.addEllipse(in: CGRect(x: center.x - platter, y: center.y - platter, width: platter * 2, height: platter * 2))
    context.clip()
    let shine = CGGradient(colorsSpace: nil, colors: [color(0xFFFFFF), color(0xD5DEF7)] as CFArray, locations: [0, 1])!
    context.drawLinearGradient(shine, start: CGPoint(x: center.x - platter, y: center.y + platter), end: CGPoint(x: center.x + platter, y: center.y - platter), options: [])
    context.restoreGState()

    // Grooves and hub.
    context.setLineWidth(max(1, side * 0.004))
    context.setStrokeColor(color(0x3A3FC4, 0.16))
    for factor in [0.78, 0.56] {
        let r = platter * factor
        context.addEllipse(in: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
        context.strokePath()
    }
    let hub = platter * 0.2
    context.addEllipse(in: CGRect(x: center.x - hub, y: center.y - hub, width: hub * 2, height: hub * 2))
    context.setFillColor(color(0x3A3FC4))
    context.fillPath()
    let pin = hub * 0.38
    context.addEllipse(in: CGRect(x: center.x - pin, y: center.y - pin, width: pin * 2, height: pin * 2))
    context.setFillColor(color(0xF4F7FF))
    context.fillPath()

    // Sparkles: the disk is clean.
    func sparkle(at point: CGPoint, radius: CGFloat) {
        let path = CGMutablePath()
        let waist = radius * 0.22
        path.move(to: CGPoint(x: point.x, y: point.y + radius))
        path.addQuadCurve(to: CGPoint(x: point.x + radius, y: point.y), control: CGPoint(x: point.x + waist, y: point.y + waist))
        path.addQuadCurve(to: CGPoint(x: point.x, y: point.y - radius), control: CGPoint(x: point.x + waist, y: point.y - waist))
        path.addQuadCurve(to: CGPoint(x: point.x - radius, y: point.y), control: CGPoint(x: point.x - waist, y: point.y - waist))
        path.addQuadCurve(to: CGPoint(x: point.x, y: point.y + radius), control: CGPoint(x: point.x - waist, y: point.y + waist))
        context.saveGState()
        context.setShadow(offset: .zero, blur: radius * 0.5, color: color(0xFFFFFF, 0.6))
        context.addPath(path)
        context.setFillColor(color(0xFFFFFF))
        context.fillPath()
        context.restoreGState()
    }
    sparkle(at: CGPoint(x: body.maxX - body.width * 0.15, y: body.maxY - body.height * 0.15), radius: body.width * 0.09)
    sparkle(at: CGPoint(x: body.maxX - body.width * 0.3, y: body.maxY - body.height * 0.08), radius: body.width * 0.04)
    context.restoreGState()

    return NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let files = FileManager.default

if CommandLine.arguments.count > 1 {
    try draw(size: 1024).write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
    exit(0)
}

let iconset = files.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).iconset")
try files.createDirectory(at: iconset, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    try draw(size: points).write(to: iconset.appendingPathComponent("icon_\(points)x\(points).png"))
    try draw(size: points * 2).write(to: iconset.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", root.appendingPathComponent("Resources/AppIcon.icns").path]
try iconutil.run()
iconutil.waitUntilExit()
try files.removeItem(at: iconset)
exit(iconutil.terminationStatus)
