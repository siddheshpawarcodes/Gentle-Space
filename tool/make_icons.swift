// Draws every app icon from one design. Run from the project folder: swift tool/make_icons.swift
import AppKit
import UniformTypeIdentifiers

let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
func c(_ hex: Int, _ a: CGFloat = 1) -> CGColor {
  CGColor(srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a)
}
func fade(_ g: CGContext, _ from: Int, _ to: Int, _ a: CGPoint, _ b: CGPoint) {
  g.drawLinearGradient(CGGradient(colorsSpace: srgb, colors: [c(from), c(to)] as CFArray, locations: nil)!,
    start: a, end: b, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

// All shapes live on a 1024 board with the origin at the top left.
let left = CGRect(x: 116, y: 244, width: 536, height: 536)
let right = CGRect(x: 372, y: 244, width: 536, height: 536)

func background(_ g: CGContext) { fade(g, 0x19C7B5, 0x08606E, .zero, CGPoint(x: 1024, y: 1024)) }

/// Two voices, and the warm calm where they meet.
func circles(_ g: CGContext) {
  for (rect, from, to) in [(left, 0xFFFFFF, 0xFFF0D8), (right, 0x1D4956, 0x0C2832)] {
    g.saveGState()
    g.setShadow(offset: CGSize(width: 0, height: -g.ctm.a * 18), blur: abs(g.ctm.a) * 56, color: c(0x032A33, 0.45))
    g.beginTransparencyLayer(auxiliaryInfo: nil)
    g.addEllipse(in: rect); g.clip()
    fade(g, from, to, CGPoint(x: rect.midX, y: rect.minY), CGPoint(x: rect.midX, y: rect.maxY))
    g.endTransparencyLayer()
    g.restoreGState()
  }
  g.saveGState()
  g.addEllipse(in: left); g.clip(); g.addEllipse(in: right); g.clip()
  fade(g, 0xFFD166, 0xFF6F61, CGPoint(x: 512, y: 290), CGPoint(x: 512, y: 735))
  g.restoreGState()
}

/// Android's themed icons use only the shape, so the overlap is left open.
func silhouette(_ g: CGContext) {
  g.addEllipse(in: left); g.addEllipse(in: right)
  g.setFillColor(c(0xFFFFFF)); g.fillPath(using: .evenOdd)
}

func png(_ file: String, _ size: Int, opaque: Bool = false, _ draw: (CGContext) -> Void) {
  let info = opaque ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast
  let g = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: srgb, bitmapInfo: info.rawValue)!
  g.translateBy(x: 0, y: CGFloat(size)); g.scaleBy(x: CGFloat(size) / 1024, y: -CGFloat(size) / 1024)
  draw(g)
  let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: file) as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(out, g.makeImage()!, nil)
  precondition(CGImageDestinationFinalize(out), "could not write \(file)")
}

func shrink(_ g: CGContext, _ scale: CGFloat) {
  g.translateBy(x: 512, y: 512); g.scaleBy(x: scale, y: scale); g.translateBy(x: -512, y: -512)
}

// iPhone: square and opaque, iOS rounds the corners itself.
let ios = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
for file in try FileManager.default.contentsOfDirectory(atPath: ios) where file.hasSuffix(".png") {
  let name = file.dropFirst("Icon-App-".count).dropLast(".png".count)  // e.g. 83.5x83.5@2x
  let points = Double(name.split(separator: "x")[0])!
  let scale = Double(name.split(separator: "@")[1].dropLast())!
  png("\(ios)/\(file)", Int(points * scale), opaque: true) { g in background(g); circles(g) }
}

let res = "android/app/src/main/res"
for (density, size) in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)] {
  png("\(res)/mipmap-\(density)/ic_launcher.png", size) { g in
    g.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: 1024, height: 1024), cornerWidth: 230, cornerHeight: 230, transform: nil))
    g.clip(); background(g); circles(g)
  }
}
// Adaptive icon layers, 108 dp at 4x. Launchers crop the outer third, so the shapes are drawn smaller.
png("\(res)/drawable-xxxhdpi/ic_launcher_foreground.png", 432) { g in shrink(g, 0.7); circles(g) }
png("\(res)/drawable-xxxhdpi/ic_launcher_monochrome.png", 432) { g in shrink(g, 0.7); silhouette(g) }
// A large copy for store listings.
png("build/app_icon_1024.png", 1024, opaque: true) { g in background(g); circles(g) }
