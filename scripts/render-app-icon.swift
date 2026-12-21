#!/usr/bin/env swift
// Run scripts/render-app-icon.swift after editing docs/design/AppIcon.svg.
import AppKit

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let catalog = root.appendingPathComponent("App/HarnessButler/Resources/Assets.xcassets/AppIcon.appiconset")
guard let svg = NSImage(contentsOf: root.appendingPathComponent("docs/design/AppIcon.svg")) else {
    fatalError("Cannot load docs/design/AppIcon.svg")
}

func canvas(_ pixels: Int) -> CGContext {
    CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
              space: CGColorSpace(name: CGColorSpace.sRGB)!,
              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}

// Composite once at full resolution so the shadow follows the tile, not the individual paths.
let master = canvas(1024)
NSGraphicsContext.current = NSGraphicsContext(cgContext: master, flipped: false)
master.setShadow(offset: CGSize(width: 0, height: -12), blur: 24,
                 color: CGColor(gray: 0, alpha: 0.30))
master.beginTransparencyLayer(auxiliaryInfo: nil)
svg.draw(in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
master.endTransparencyLayer()
let image = master.makeImage()!

// At 16 px a bilinear pass from 64 px keeps the one-pixel prompt and meter crisp.
let small = canvas(64)
small.interpolationQuality = .high
small.draw(image, in: CGRect(x: 0, y: 0, width: 64, height: 64))

for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let context = canvas(pixels)
        context.interpolationQuality = pixels == 16 ? .low : .high
        context.draw(pixels == 16 ? small.makeImage()! : image, in: CGRect(x: 0, y: 0, width: pixels, height: pixels))
        let bitmap = NSBitmapImageRep(cgImage: context.makeImage()!)
        let suffix = scale == 2 ? "@2x" : ""
        let file = catalog.appendingPathComponent("icon_\(size)x\(size)\(suffix).png")
        try bitmap.representation(using: .png, properties: [:])!.write(to: file)
    }
}
