import AppKit
import AVFoundation
import SwiftUI

/// Renders faithful, accurate previews matching the real wallpaper scenes (plus real video frame thumbnails).
struct WallpaperPreviewThumbnail: View {
    let item: WallpaperItem
    @State private var videoThumb: NSImage?

    var body: some View {
        ZStack {
            if item.kind == .localVideo || item.kind == .bundledVideo {
                if let videoThumb {
                    Image(nsImage: videoThumb)
                        .resizable()
                        .scaledToFill()
                } else {
                    LinearGradient(colors: [.black, .indigo.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: "film.fill").foregroundStyle(.white.opacity(0.8))
                }
            } else if item.kind == .webURL {
                LinearGradient(colors: [Color(red: 0.08, green: 0.06, blue: 0.22), Color(red: 0.26, green: 0.08, blue: 0.30)], startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: "globe").font(.title3).foregroundStyle(.cyan)
            } else {
                SceneCanvasThumbnail(sceneKey: item.source)
            }
        }
        .clipped()
        .task(id: item.source) {
            guard let url = item.resolvedVideoURL else { return }
            videoThumb = await Self.extractVideoFrame(url: url)
        }
    }

    private static func extractVideoFrame(url: URL) async -> NSImage? {
        let asset = AVURLAsset(url: url)
        let gen = AVAssetImageGenerator(asset: asset)
        gen.appliesPreferredTrackTransform = true
        gen.maximumSize = CGSize(width: 320, height: 180)
        return await withCheckedContinuation { cont in
            let time = CMTime(seconds: 1.0, preferredTimescale: 600)
            gen.generateCGImageAsynchronously(for: time) { cgImage, _, _ in
                if let cgImage {
                    cont.resume(returning: NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height)))
                } else {
                    cont.resume(returning: nil)
                }
            }
        }
    }
}

private struct SceneCanvasThumbnail: View {
    let sceneKey: String

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            let rect = CGRect(origin: .zero, size: size)

            switch sceneKey {
            case "aurora":
                ctx.fill(Path(rect), with: .linearGradient(Gradient(colors: [Color(red: 0.01, green: 0.03, blue: 0.08), Color(red: 0.03, green: 0.08, blue: 0.16)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                drawStars(ctx, w: w, h: h * 0.65, count: 24)
                drawWaveBand(ctx, w: w, h: h, yBase: 0.42, amp: 0.14, freq: 1.8, color: Color(red: 0.06, green: 0.72, blue: 0.50).opacity(0.45))
                drawWaveBand(ctx, w: w, h: h, yBase: 0.52, amp: 0.12, freq: 1.4, color: Color(red: 0.22, green: 0.74, blue: 0.97).opacity(0.40))
                drawWaveBand(ctx, w: w, h: h, yBase: 0.62, amp: 0.10, freq: 2.2, color: Color(red: 0.65, green: 0.54, blue: 0.98).opacity(0.32))

            case "bokeh":
                ctx.fill(Path(rect), with: .radialGradient(Gradient(colors: [Color(red: 0.08, green: 0.06, blue: 0.18), Color(red: 0.02, green: 0.01, blue: 0.06)]), center: CGPoint(x: w * 0.5, y: h * 0.45), startRadius: 0, endRadius: w * 0.7))
                let orbs: [(CGFloat, CGFloat, CGFloat, Color)] = [
                    (0.22, 0.35, 22, .purple), (0.72, 0.28, 18, .cyan), (0.52, 0.65, 26, .pink),
                    (0.82, 0.70, 16, .indigo), (0.35, 0.72, 14, .mint)
                ]
                for (ox, oy, r, col) in orbs {
                    let c = CGPoint(x: ox * w, y: oy * h)
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                             with: .radialGradient(Gradient(colors: [col.opacity(0.55), .clear]), center: c, startRadius: 0, endRadius: r))
                }

            case "nebula":
                ctx.fill(Path(rect), with: .color(Color(red: 0.02, green: 0.01, blue: 0.06)))
                let c1 = CGPoint(x: w * 0.32, y: h * 0.42)
                let c2 = CGPoint(x: w * 0.70, y: h * 0.56)
                ctx.fill(Path(rect), with: .radialGradient(Gradient(colors: [Color.indigo.opacity(0.45), .clear]), center: c1, startRadius: 0, endRadius: w * 0.5))
                ctx.fill(Path(rect), with: .radialGradient(Gradient(colors: [Color.pink.opacity(0.38), .clear]), center: c2, startRadius: 0, endRadius: w * 0.48))
                // Warp streaks radiating from center
                let cx = w * 0.5, cy = h * 0.5
                for i in 0..<28 {
                    let ang = Double(i) * (Double.pi * 2 / 28.0) + 0.15
                    let r1 = CGFloat(10 + (i % 4) * 7)
                    let r2 = r1 + CGFloat(10 + (i % 3) * 8)
                    var p = Path()
                    p.move(to: CGPoint(x: cx + cos(ang) * r1, y: cy + sin(ang) * r1))
                    p.addLine(to: CGPoint(x: cx + cos(ang) * r2, y: cy + sin(ang) * r2))
                    ctx.stroke(p, with: .color(.white.opacity(0.75)), lineWidth: 1.1)
                }

            case "lofi_rain":
                ctx.fill(Path(rect), with: .linearGradient(Gradient(colors: [Color(red: 0.03, green: 0.04, blue: 0.10), Color(red: 0.10, green: 0.06, blue: 0.15)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                let cityLights: [(CGFloat, CGFloat, CGFloat, Color)] = [
                    (0.2, 0.7, 16, .orange), (0.45, 0.62, 18, .pink), (0.72, 0.74, 15, .cyan), (0.85, 0.58, 14, .yellow)
                ]
                for (lx, ly, r, col) in cityLights {
                    let c = CGPoint(x: lx * w, y: ly * h)
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                             with: .radialGradient(Gradient(colors: [col.opacity(0.55), .clear]), center: c, startRadius: 0, endRadius: r))
                }
                for i in 0..<26 {
                    let rx = CGFloat((i * 37) % 100) / 100.0 * w
                    let ry = CGFloat((i * 53) % 100) / 100.0 * h
                    var p = Path()
                    p.move(to: CGPoint(x: rx, y: ry))
                    p.addLine(to: CGPoint(x: rx - 2.5, y: ry + 11))
                    ctx.stroke(p, with: .color(Color.cyan.opacity(0.42)), lineWidth: 0.9)
                }

            case "sakura":
                ctx.fill(Path(rect), with: .linearGradient(Gradient(colors: [Color(red: 0.05, green: 0.02, blue: 0.10), Color(red: 0.15, green: 0.06, blue: 0.21), Color(red: 0.24, green: 0.08, blue: 0.22)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                let moon = CGPoint(x: w * 0.74, y: h * 0.28)
                ctx.fill(Path(rect), with: .radialGradient(Gradient(colors: [Color.pink.opacity(0.45), .clear]), center: moon, startRadius: 0, endRadius: 34))
                for i in 0..<18 {
                    let px = CGFloat((i * 29 + 11) % 95) / 100.0 * w
                    let py = CGFloat((i * 41 + 7) % 92) / 100.0 * h
                    ctx.fill(Path(ellipseIn: CGRect(x: px, y: py, width: 6.5, height: 3.5)), with: .color(Color(red: 0.99, green: 0.81, blue: 0.91).opacity(0.85)))
                }

            case "quantum":
                ctx.fill(Path(rect), with: .color(Color(red: 0.01, green: 0.02, blue: 0.07)))
                let c = CGPoint(x: w * 0.5, y: h * 0.5)
                ctx.fill(Path(rect), with: .radialGradient(Gradient(colors: [Color.cyan.opacity(0.6), Color.indigo.opacity(0.25), .clear]), center: c, startRadius: 0, endRadius: 42))
                for i in 0..<4 {
                    let rx = CGFloat(14 + i * 11)
                    let ry = rx * 0.42
                    var p = Path(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2))
                    let transform = CGAffineTransform(translationX: c.x, y: c.y).rotated(by: CGFloat(i) * 0.65)
                    p = p.applying(transform)
                    ctx.stroke(p, with: .color(i % 2 == 0 ? .cyan.opacity(0.8) : .purple.opacity(0.75)), style: StrokeStyle(lineWidth: 1.4, dash: [8, 4]))
                }

            case "neural":
                ctx.fill(Path(rect), with: .linearGradient(Gradient(colors: [Color(red: 0.01, green: 0.02, blue: 0.07), Color(red: 0.04, green: 0.05, blue: 0.15)]), startPoint: .zero, endPoint: CGPoint(x: w, y: h)))
                let pts: [CGPoint] = [
                    CGPoint(x: w * 0.15, y: h * 0.25), CGPoint(x: w * 0.38, y: h * 0.18), CGPoint(x: w * 0.65, y: h * 0.28),
                    CGPoint(x: w * 0.86, y: h * 0.22), CGPoint(x: w * 0.24, y: h * 0.68), CGPoint(x: w * 0.50, y: h * 0.56),
                    CGPoint(x: w * 0.78, y: h * 0.72), CGPoint(x: w * 0.52, y: h * 0.84)
                ]
                for i in 0..<pts.count {
                    for j in (i + 1)..<pts.count {
                        let d = hypot(pts[i].x - pts[j].x, pts[i].y - pts[j].y)
                        if d < w * 0.42 {
                            var p = Path()
                            p.move(to: pts[i]); p.addLine(to: pts[j])
                            ctx.stroke(p, with: .color(.indigo.opacity(0.65)), lineWidth: 1.0)
                        }
                    }
                    ctx.fill(Path(ellipseIn: CGRect(x: pts[i].x - 2.5, y: pts[i].y - 2.5, width: 5, height: 5)), with: .color(.cyan))
                }

            case "hyperdrive":
                ctx.fill(Path(rect), with: .color(Color(red: 0.01, green: 0.01, blue: 0.05)))
                let c = CGPoint(x: w * 0.5, y: h * 0.5)
                ctx.fill(Path(rect), with: .radialGradient(Gradient(colors: [.cyan.opacity(0.45), .purple.opacity(0.22), .clear]), center: c, startRadius: 0, endRadius: w * 0.5))
                let cols: [Color] = [.cyan, .indigo, .pink, .yellow]
                for i in 0..<32 {
                    let ang = Double(i) * (Double.pi * 2 / 32.0)
                    let r1: CGFloat = 8 + CGFloat(i % 3) * 6
                    let r2: CGFloat = w * 0.55
                    var p = Path()
                    p.move(to: CGPoint(x: c.x + cos(ang) * r1, y: c.y + sin(ang) * r1))
                    p.addLine(to: CGPoint(x: c.x + cos(ang) * r2, y: c.y + sin(ang) * r2))
                    ctx.stroke(p, with: .color(cols[i % cols.count].opacity(0.8)), lineWidth: 1.4)
                }

            case "plasma":
                ctx.fill(Path(rect), with: .color(Color(red: 0.03, green: 0.01, blue: 0.08)))
                let c = CGPoint(x: w * 0.5, y: h * 0.5)
                ctx.fill(Path(rect), with: .radialGradient(Gradient(colors: [.purple.opacity(0.55), .cyan.opacity(0.25), .clear]), center: c, startRadius: 0, endRadius: 44))
                let angles: [Double] = [0.4, 2.0, 3.6, 5.1]
                for (idx, a) in angles.enumerated() {
                    var p = Path()
                    p.move(to: c)
                    let m1 = CGPoint(x: c.x + cos(a) * 18 + 4, y: c.y + sin(a) * 18 - 4)
                    let m2 = CGPoint(x: c.x + cos(a) * 34 - 5, y: c.y + sin(a) * 34 + 3)
                    let end = CGPoint(x: c.x + cos(a) * 52, y: c.y + sin(a) * 52)
                    p.addLine(to: m1); p.addLine(to: m2); p.addLine(to: end)
                    ctx.stroke(p, with: .color(idx % 2 == 0 ? .cyan : .pink), lineWidth: 1.5)
                }

            case "magma":
                ctx.fill(Path(rect), with: .linearGradient(Gradient(colors: [Color(red: 0.05, green: 0.01, blue: 0.01), Color(red: 0.22, green: 0.04, blue: 0.02), Color(red: 0.48, green: 0.10, blue: 0.02)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                drawWaveBand(ctx, w: w, h: h, yBase: 0.62, amp: 0.12, freq: 2.2, color: .orange.opacity(0.55))
                drawWaveBand(ctx, w: w, h: h, yBase: 0.76, amp: 0.10, freq: 1.7, color: .red.opacity(0.5))
                for i in 0..<14 {
                    let ex = CGFloat((i * 31 + 9) % 94) / 100.0 * w
                    let ey = CGFloat((i * 23 + 12) % 72) / 100.0 * h
                    ctx.fill(Path(ellipseIn: CGRect(x: ex, y: ey, width: 2.5, height: 2.5)), with: .color(.yellow.opacity(0.85)))
                }

            case "metropolis":
                ctx.fill(Path(rect), with: .linearGradient(Gradient(colors: [Color(red: 0.03, green: 0.01, blue: 0.08), Color(red: 0.18, green: 0.05, blue: 0.24)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                for i in 0..<11 {
                    let bw = w / 11.0
                    let bh = CGFloat(16 + ((i * 19) % 34))
                    let x = CGFloat(i) * bw
                    ctx.fill(Path(CGRect(x: x + 1, y: h - bh, width: bw - 2, height: bh)), with: .color(Color(red: 0.04, green: 0.02, blue: 0.09)))
                    ctx.fill(Path(CGRect(x: x + 2, y: h - bh + 2, width: bw - 4, height: 1.8)), with: .color(i % 2 == 0 ? .cyan : .pink))
                }
                var beam = Path(); beam.move(to: CGPoint(x: w * 0.3, y: h)); beam.addLine(to: CGPoint(x: w * 0.52, y: 0))
                ctx.stroke(beam, with: .color(.cyan.opacity(0.35)), lineWidth: 6)

            case "eclipse":
                ctx.fill(Path(rect), with: .color(Color(red: 0.02, green: 0.01, blue: 0.04)))
                let c = CGPoint(x: w * 0.5, y: h * 0.52)
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - 36, y: c.y - 36, width: 72, height: 72)),
                         with: .radialGradient(Gradient(colors: [.yellow.opacity(0.9), .orange.opacity(0.55), .purple.opacity(0.16), .clear]), center: c, startRadius: 12, endRadius: 36))
                let moonRect = CGRect(x: c.x - 14, y: c.y - 14, width: 28, height: 28)
                ctx.fill(Path(ellipseIn: moonRect), with: .color(.black))
                ctx.stroke(Path(ellipseIn: moonRect), with: .color(.orange.opacity(0.85)), lineWidth: 1.2)

            case "blackhole":
                ctx.fill(Path(rect), with: .color(Color(red: 0.01, green: 0.01, blue: 0.03)))
                let c = CGPoint(x: w * 0.5, y: h * 0.52)
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - 42, y: c.y - 30, width: 84, height: 60)),
                         with: .radialGradient(Gradient(colors: [.orange.opacity(0.55), .clear]), center: c, startRadius: 10, endRadius: 42))
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - 48, y: c.y - 10, width: 96, height: 20)),
                           with: .linearGradient(Gradient(colors: [.orange, .yellow, .orange]), startPoint: CGPoint(x: c.x - 48, y: c.y), endPoint: CGPoint(x: c.x + 48, y: c.y)), lineWidth: 3.5)
                let hole = CGRect(x: c.x - 12, y: c.y - 12, width: 24, height: 24)
                ctx.fill(Path(ellipseIn: hole), with: .color(.black))
                ctx.stroke(Path(ellipseIn: hole), with: .color(.yellow.opacity(0.8)), lineWidth: 1.2)

            case "synthwave":
                let hor = h * 0.56
                ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: hor)), with: .linearGradient(Gradient(colors: [Color(red: 0.04, green: 0.01, blue: 0.09), Color(red: 0.36, green: 0.08, blue: 0.36)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: hor)))
                let sun = CGRect(x: w * 0.5 - 15, y: hor - 24, width: 30, height: 30)
                ctx.fill(Path(ellipseIn: sun), with: .linearGradient(Gradient(colors: [.yellow, .pink, .purple]), startPoint: CGPoint(x: 0, y: sun.minY), endPoint: CGPoint(x: 0, y: sun.maxY)))
                ctx.fill(Path(CGRect(x: 0, y: hor, width: w, height: h - hor)), with: .color(Color(red: 0.06, green: 0.01, blue: 0.12)))
                for i in -5...5 {
                    var p = Path()
                    p.move(to: CGPoint(x: w * 0.5 + CGFloat(i) * 7, y: hor))
                    p.addLine(to: CGPoint(x: w * 0.5 + CGFloat(i) * 28, y: h))
                    ctx.stroke(p, with: .color(.pink.opacity(0.55)), lineWidth: 0.9)
                }
                for row in 1...4 {
                    let y = hor + pow(CGFloat(row) / 4.0, 1.8) * (h - hor)
                    var p = Path(); p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: w, y: y))
                    ctx.stroke(p, with: .color(.cyan.opacity(0.55)), lineWidth: 0.9)
                }

            case "ocean":
                ctx.fill(Path(rect), with: .linearGradient(Gradient(colors: [Color(red: 0.01, green: 0.03, blue: 0.10), Color(red: 0.03, green: 0.12, blue: 0.24)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                drawWaveBand(ctx, w: w, h: h, yBase: 0.44, amp: 0.08, freq: 1.8, color: Color.cyan.opacity(0.28))
                drawWaveBand(ctx, w: w, h: h, yBase: 0.58, amp: 0.09, freq: 2.2, color: Color.blue.opacity(0.35))
                drawWaveBand(ctx, w: w, h: h, yBase: 0.74, amp: 0.07, freq: 1.5, color: Color.indigo.opacity(0.45))

            case "jelly":
                ctx.fill(Path(rect), with: .color(Color(red: 0.01, green: 0.04, blue: 0.07)))
                for r in 0..<5 {
                    var p = Path()
                    let yOff = h * (0.28 + CGFloat(r) * 0.11)
                    for step in 0...24 {
                        let nx = CGFloat(step) / 24.0
                        let y = yOff + sin(nx * 6 + CGFloat(r)) * 7
                        if step == 0 { p.move(to: CGPoint(x: 0, y: y)) }
                        else { p.addLine(to: CGPoint(x: nx * w, y: y)) }
                    }
                    ctx.stroke(p, with: .color(r % 2 == 0 ? .mint.opacity(0.75) : .cyan.opacity(0.7)), lineWidth: 1.6)
                }

            case "chrome":
                ctx.fill(Path(rect), with: .linearGradient(Gradient(colors: [Color(red: 0.06, green: 0.05, blue: 0.12), Color(red: 0.10, green: 0.08, blue: 0.18)]), startPoint: .zero, endPoint: CGPoint(x: w, y: h)))
                let c1 = CGPoint(x: w * 0.3, y: h * 0.38), c2 = CGPoint(x: w * 0.72, y: h * 0.58)
                ctx.fill(Path(rect), with: .radialGradient(Gradient(colors: [.white.opacity(0.38), .purple.opacity(0.18), .clear]), center: c1, startRadius: 0, endRadius: 42))
                ctx.fill(Path(rect), with: .radialGradient(Gradient(colors: [.cyan.opacity(0.42), .indigo.opacity(0.16), .clear]), center: c2, startRadius: 0, endRadius: 46))

            case "matrix":
                ctx.fill(Path(rect), with: .color(Color(red: 0.01, green: 0.04, blue: 0.02)))
                for col in 0..<14 {
                    let x = CGFloat(col) * (w / 14.0) + 4
                    let dropH = CGFloat(18 + (col * 17) % 42)
                    var p = Path(); p.move(to: CGPoint(x: x, y: 4)); p.addLine(to: CGPoint(x: x, y: dropH))
                    ctx.stroke(p, with: .linearGradient(Gradient(colors: [.green.opacity(0.1), .green.opacity(0.85), .mint]), startPoint: CGPoint(x: x, y: 4), endPoint: CGPoint(x: x, y: dropH)), style: StrokeStyle(lineWidth: 2, dash: [3, 2]))
                }

            default:
                ctx.fill(Path(rect), with: .linearGradient(Gradient(colors: [.indigo, .purple]), startPoint: .zero, endPoint: CGPoint(x: w, y: h)))
            }
        }
    }

    private func drawStars(_ ctx: GraphicsContext, w: CGFloat, h: CGFloat, count: Int) {
        for i in 0..<count {
            let x = CGFloat((i * 37 + 13) % 97) / 100.0 * w
            let y = CGFloat((i * 53 + 7) % 95) / 100.0 * h
            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 1.5, height: 1.5)), with: .color(.white.opacity(0.75)))
        }
    }

    private func drawWaveBand(_ ctx: GraphicsContext, w: CGFloat, h: CGFloat, yBase: CGFloat, amp: CGFloat, freq: CGFloat, color: Color) {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: h))
        for step in 0...28 {
            let nx = CGFloat(step) / 28.0
            let y = h * yBase + sin(nx * .pi * freq) * h * amp
            p.addLine(to: CGPoint(x: nx * w, y: y))
        }
        p.addLine(to: CGPoint(x: w, y: h))
        p.closeSubpath()
        ctx.fill(p, with: .color(color))
    }
}
