// Draws the app icon. Run it after a change: swift macos/bundle/draw_icon.swift
// The colours are those of core/theme.blood.
import AppKit

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> CGColor { CGColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: 1) }

/// Drawn on a grid of 1024 by 1024, from the bottom left.
func draw(_ c: CGContext) {
    // macOS icons leave a margin of 100 around a rounded square.
    let tile = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 186, cornerHeight: 186, transform: nil)
    c.addPath(tile)
    c.clip()
    let sky = CGGradient(colorsSpace: nil, colors: [color(52, 58, 88), color(21, 23, 33)] as CFArray, locations: [0, 1])!
    c.drawLinearGradient(sky, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])

    // Three stars, where the telescope points.
    c.setFillColor(color(236, 237, 243))
    for (x, y, r) in [(300, 740, 17), (420, 820, 11), (236, 610, 10)] as [(CGFloat, CGFloat, CGFloat)] {
        c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }

    // The tripod.
    c.setStrokeColor(color(141, 146, 168))
    c.setLineWidth(34)
    c.setLineCap(.round)
    for x in [400, 640] as [CGFloat] {
        c.move(to: CGPoint(x: 520, y: 480))
        c.addLine(to: CGPoint(x: x, y: 230))
    }
    c.strokePath()

    // Three tubes that slide into each other, pointing up and to the left.
    c.translateBy(x: 520, y: 500)
    c.rotate(by: -.pi / 6)
    for (x, width, height, fill) in [
        (150, 150, 104, color(196, 140, 52)), (-30, 200, 150, color(222, 164, 70)), (-270, 260, 200, color(245, 189, 92)),
    ] as [(CGFloat, CGFloat, CGFloat, CGColor)] {
        c.setFillColor(fill)
        c.addPath(CGPath(roundedRect: CGRect(x: x, y: -height / 2, width: width, height: height), cornerWidth: 26, cornerHeight: 26, transform: nil))
        c.fillPath()
    }
}

let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let set = FileManager.default.temporaryDirectory.appendingPathComponent("Teleskop.iconset")
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let c = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
        draw(c)
        let png = NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
        try png.write(to: set.appendingPathComponent("icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"))
    }
}
let tool = try Process.run(URL(fileURLWithPath: "/usr/bin/iconutil"),
                           arguments: ["-c", "icns", set.path, "-o", here.appendingPathComponent("Teleskop.icns").path])
tool.waitUntilExit()
print("Wrote Teleskop.icns; pictures are in \(set.path)")
