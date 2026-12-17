import AppKit
import CoreGraphics
import Foundation

guard CommandLine.arguments.count > 1 else {
    fputs("Usage: generate-icon.swift <output-icns-path>\n", stderr)
    exit(1)
}

let outputPath = CommandLine.arguments[1]
let size: CGFloat = 1024
let colorSpace = CGColorSpaceCreateDeviceRGB()

guard let ctx = CGContext(
    data: nil,
    width: Int(size),
    height: Int(size),
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    exit(1)
}

let inset: CGFloat = 92
let rect = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let cornerRadius: CGFloat = 192
let squircle = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

ctx.saveGState()
ctx.addPath(squircle)
ctx.clip()

// Deep velvet obsidian base with subtle midnight-indigo depth
let bgColors = [
    CGColor(red: 0.055, green: 0.075, blue: 0.12, alpha: 1.0),
    CGColor(red: 0.022, green: 0.032, blue: 0.058, alpha: 1.0),
    CGColor(red: 0.010, green: 0.015, blue: 0.028, alpha: 1.0)
] as CFArray
let bgGrad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 0.58, 1.0])!
ctx.drawLinearGradient(
    bgGrad,
    start: CGPoint(x: rect.minX, y: rect.maxY),
    end: CGPoint(x: rect.maxX, y: rect.minY),
    options: []
)

// Soft aurora cyan glow centered behind the eclipse orb (startRadius = 0 for smooth blend)
let cyanGlowColors = [
    CGColor(red: 0.13, green: 0.86, blue: 0.96, alpha: 0.42),
    CGColor(red: 0.06, green: 0.56, blue: 0.88, alpha: 0.14),
    CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.0)
] as CFArray
let cyanGlow = CGGradient(colorsSpace: colorSpace, colors: cyanGlowColors, locations: [0.0, 0.46, 1.0])!
ctx.drawRadialGradient(
    cyanGlow,
    startCenter: CGPoint(x: size * 0.50, y: size * 0.52),
    startRadius: 0,
    endCenter: CGPoint(x: size * 0.50, y: size * 0.52),
    endRadius: 390,
    options: []
)

// Unique Iconic Symbol: Luminous Eclipse Orb + Sculpted Tilted Orbital Ribbon
let cx: CGFloat = size * 0.50
let cy: CGFloat = size * 0.50
let orbR: CGFloat = 178

// 1. Back half of tilted cyan orbital ring (behind orb)
ctx.saveGState()
ctx.translateBy(x: cx, y: cy)
ctx.rotate(by: -0.42)
ctx.setShadow(offset: .zero, blur: 34, color: CGColor(red: 0.13, green: 0.86, blue: 0.96, alpha: 0.72))
ctx.setStrokeColor(CGColor(red: 0.14, green: 0.85, blue: 0.96, alpha: 0.55))
ctx.setLineWidth(38)
ctx.setLineCap(.round)
let backRing = CGMutablePath()
backRing.addArc(center: .zero, radius: 1, startAngle: 0, endAngle: .pi, clockwise: false, transform: CGAffineTransform(scaleX: 330, y: 112))
ctx.addPath(backRing)
ctx.strokePath()
ctx.restoreGState()

// 2. Sculpted matte-obsidian central orb with subtle top-left crescent sheen
let orbRect = CGRect(x: cx - orbR, y: cy - orbR, width: orbR * 2, height: orbR * 2)
ctx.saveGState()
ctx.addEllipse(in: orbRect)
ctx.clip()
let orbColors = [
    CGColor(red: 0.16, green: 0.22, blue: 0.30, alpha: 1.0),
    CGColor(red: 0.035, green: 0.048, blue: 0.075, alpha: 1.0),
    CGColor(red: 0.012, green: 0.016, blue: 0.026, alpha: 1.0)
] as CFArray
let orbGrad = CGGradient(colorsSpace: colorSpace, colors: orbColors, locations: [0.0, 0.52, 1.0])!
ctx.drawRadialGradient(
    orbGrad,
    startCenter: CGPoint(x: cx - 64, y: cy + 72),
    startRadius: 0,
    endCenter: CGPoint(x: cx, y: cy),
    endRadius: orbR * 1.15,
    options: []
)
ctx.restoreGState()

// Crisp luminous white-cyan crescent edge on the orb
ctx.saveGState()
ctx.setShadow(offset: .zero, blur: 20, color: CGColor(red: 0.45, green: 0.95, blue: 1.0, alpha: 0.7))
ctx.setStrokeColor(CGColor(red: 0.88, green: 0.98, blue: 1.0, alpha: 0.92))
ctx.setLineWidth(10)
ctx.setLineCap(.round)
ctx.addArc(center: CGPoint(x: cx, y: cy), radius: orbR - 3, startAngle: 0.55, endAngle: 2.65, clockwise: false)
ctx.strokePath()
ctx.restoreGState()

// 3. Front half of tilted orbital ribbon (sweeping cleanly across the front of the orb in crisp White -> Cyan)
ctx.saveGState()
ctx.translateBy(x: cx, y: cy)
ctx.rotate(by: -0.42)
ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 28, color: CGColor(red: 0.13, green: 0.86, blue: 0.96, alpha: 0.85))
ctx.setStrokeColor(CGColor(red: 0.98, green: 0.99, blue: 1.0, alpha: 1.0))
ctx.setLineWidth(44)
ctx.setLineCap(.round)
let frontRing = CGMutablePath()
frontRing.addArc(center: .zero, radius: 1, startAngle: .pi * 1.04, endAngle: .pi * 1.96, clockwise: false, transform: CGAffineTransform(scaleX: 330, y: 112))
ctx.addPath(frontRing)
ctx.strokePath()

// Inner electric-cyan core trace inside the front ribbon
ctx.setShadow(offset: .zero, blur: 18, color: CGColor(red: 0.13, green: 0.86, blue: 0.96, alpha: 0.95))
ctx.setStrokeColor(CGColor(red: 0.14, green: 0.88, blue: 0.98, alpha: 1.0))
ctx.setLineWidth(18)
let innerRing = CGMutablePath()
innerRing.addArc(center: .zero, radius: 1, startAngle: .pi * 1.12, endAngle: .pi * 1.88, clockwise: false, transform: CGAffineTransform(scaleX: 330, y: 112))
ctx.addPath(innerRing)
ctx.strokePath()
ctx.restoreGState()

// Single minimalist orbiting star dot (top-right balance)
ctx.saveGState()
ctx.setShadow(offset: .zero, blur: 20, color: CGColor(red: 0.18, green: 0.90, blue: 1.0, alpha: 0.95))
ctx.setFillColor(CGColor(red: 0.96, green: 0.99, blue: 1.0, alpha: 1.0))
ctx.fillEllipse(in: CGRect(x: cx + 218, y: cy + 168, width: 34, height: 34))
ctx.restoreGState()

// Subtle glass rim border
ctx.restoreGState()
ctx.setStrokeColor(CGColor(red: 0.72, green: 0.94, blue: 1.0, alpha: 0.24))
ctx.setLineWidth(6)
ctx.addPath(squircle)
ctx.strokePath()

guard let cgImage = ctx.makeImage() else { exit(1) }

func resizedPNG(_ image: CGImage, pixelSize: Int) -> Data {
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let c = CGContext(
        data: nil,
        width: pixelSize,
        height: pixelSize,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { exit(1) }
    c.interpolationQuality = .high
    c.draw(image, in: CGRect(x: 0, y: 0, width: pixelSize, height: pixelSize))
    guard let scaled = c.makeImage() else { exit(1) }
    let rep = NSBitmapImageRep(cgImage: scaled)
    guard let data = rep.representation(using: .png, properties: [:]) else { exit(1) }
    return data
}

func appendUInt32BE(_ value: UInt32, to data: inout Data) {
    var be = value.bigEndian
    withUnsafeBytes(of: &be) { data.append(contentsOf: $0) }
}

let entries: [(String, Int)] = [
    ("icp4", 16), ("icp5", 32), ("ic11", 32), ("icp6", 64), ("ic12", 64),
    ("ic07", 128), ("ic13", 256), ("ic08", 256), ("ic14", 512), ("ic09", 512), ("ic10", 1024)
]

var body = Data()
for (fourCC, px) in entries {
    let png = resizedPNG(cgImage, pixelSize: px)
    body.append(fourCC.data(using: .ascii)!)
    appendUInt32BE(UInt32(8 + png.count), to: &body)
    body.append(png)
}

var icns = Data()
icns.append("icns".data(using: .ascii)!)
appendUInt32BE(UInt32(8 + body.count), to: &icns)
icns.append(body)

try icns.write(to: URL(fileURLWithPath: outputPath))
