import AppKit

let directory = CommandLine.arguments[1]
try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
let image = NSImage(size: NSSize(width: 1024, height: 1024), flipped: false) { rect in
    let base = NSBezierPath(roundedRect: rect.insetBy(dx: 64, dy: 64), xRadius: 194, yRadius: 194)
    NSColor(srgbRed: 0.09, green: 0.12, blue: 0.19, alpha: 1).setFill()
    base.fill()
    let back = NSBezierPath(roundedRect: NSRect(x: 242, y: 398, width: 548, height: 356), xRadius: 35, yRadius: 35)
    NSColor(srgbRed: 0.27, green: 0.45, blue: 0.66, alpha: 1).setFill()
    back.fill()
    let front = NSBezierPath(roundedRect: NSRect(x: 178, y: 272, width: 548, height: 356), xRadius: 35, yRadius: 35)
    NSColor(srgbRed: 0.10, green: 0.25, blue: 0.40, alpha: 1).setFill()
    front.fill()
    NSColor(srgbRed: 0.38, green: 0.72, blue: 1, alpha: 1).setStroke()
    front.lineWidth = 18
    front.stroke()
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 310, y: 447)); arrow.line(to: NSPoint(x: 582, y: 447))
    arrow.move(to: NSPoint(x: 512, y: 517)); arrow.line(to: NSPoint(x: 582, y: 447)); arrow.line(to: NSPoint(x: 512, y: 377))
    arrow.lineWidth = 27
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    NSColor.white.setStroke(); arrow.stroke()
    return true
}
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: directory).appendingPathComponent(name))
    }
}
