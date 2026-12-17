import Foundation
import SwiftUI

struct DesktopOverlayContainerView: View {
    let config: DesktopOverlayConfig

    private var clockFrameAlignment: Alignment {
        switch config.clockPosition {
        case .top: return .top
        case .center: return .center
        case .bottomLeft: return .bottomLeading
        }
    }

    var body: some View {
        ZStack {
            // Pro Wallpaper Dimming & Color Tint Layer
            if config.dimAmount > 0.005 {
                Color.black.opacity(min(0.78, config.dimAmount))
                    .ignoresSafeArea()
            }
            if let tintColor = colorForTint(config.tint) {
                tintColor.opacity(0.22)
                    .blendMode(.color)
                    .ignoresSafeArea()
            }

            // Pro Clock Layer (with S / M / L size scaling)
            if config.showClock {
                clockLayer
                    .scaleEffect(config.clockSize.scale)
                    .padding(.top, config.clockPosition == .top ? 82 : 0)
                    .padding(.leading, config.clockPosition == .bottomLeft ? 60 : 0)
                    .padding(.bottom, config.clockPosition == .bottomLeft ? 100 : 0)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: clockFrameAlignment)
            }

            // Pro Real-FFT Audio-Reactive Visualizer
            if config.showVisualizer {
                AudioVisualizerContainerView(
                    style: config.visualizerStyle,
                    size: config.visualizerSize
                )
            }
        }
        .allowsHitTesting(false)
    }

    private func colorForTint(_ tint: WallpaperTint) -> Color? {
        switch tint {
        case .none: return nil
        case .cyan: return .cyan
        case .purple: return .purple
        case .rose: return .pink
        case .amber: return .orange
        case .emerald: return .green
        }
    }

    @ViewBuilder
    private var clockLayer: some View {
        switch config.clockStyle {
        case .minimal:
            MinimalClockView(use24Hour: config.use24HourClock, alignLeading: config.clockPosition == .bottomLeft)
        case .neonPulse:
            NeonPulseClockView(use24Hour: config.use24HourClock, alignLeading: config.clockPosition == .bottomLeft)
        case .flipCard:
            FlipCardClockView(use24Hour: config.use24HourClock)
        case .analogOrbit:
            AnalogOrbitClockView()
        }
    }
}

// MARK: - 5 Real-FFT Song-Reactive Pro Visualizers
private struct AudioVisualizerContainerView: View {
    let style: VisualizerStyle
    let size: WidgetSize
    private var engine: AudioSpectrumEngine { AudioSpectrumEngine.shared }

    var body: some View {
        let bands = engine.bands
        let peaks = engine.peakCaps
        let bass = engine.bassEnergy

        Group {
            switch style {
            case .neonBars:
                NeonBarsVisualizer(bands: bands, peaks: peaks)
                    .scaleEffect(size.scale)
                    .padding(.bottom, 74)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)

            case .radialHalo:
                RadialHaloVisualizer(bands: bands, bass: bass)
                    .scaleEffect(size.scale)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)

            case .liquidWave:
                LiquidWaveVisualizer(bands: bands, bass: bass)
                    .scaleEffect(x: 1.0, y: size.scale, anchor: .bottom)
                    .padding(.bottom, 58)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)

            case .cyberMirror:
                CyberMirrorVisualizer(bands: bands, bass: bass)
                    .scaleEffect(size.scale)
                    .padding(.bottom, 74)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)

            case .bassOrb:
                BassPulseOrbVisualizer(bands: bands, bass: bass)
                    .scaleEffect(size.scale)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            }
        }
        .allowsHitTesting(false)
    }
}

// Visualizer 1: Neon Bars with floating peak caps
private struct NeonBarsVisualizer: View {
    let bands: [Double]
    let peaks: [Double]

    var body: some View {
        HStack(alignment: .bottom, spacing: 5) {
            ForEach(0..<bands.count, id: \.self) { i in
                let val = bands[i]
                let pk = peaks[i]
                let barH = max(5, val * 118)
                let capOffset = max(barH + 4, pk * 118 + 4)

                ZStack(alignment: .bottom) {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.cyan, .indigo, .pink],
                                startPoint: .bottom,
                                endPoint: .top
                            )
                        )
                        .frame(width: 6, height: barH)
                        .shadow(color: .cyan.opacity(0.45 + val * 0.4), radius: 6)

                    Capsule()
                        .fill(.white.opacity(0.92))
                        .frame(width: 6, height: 2.5)
                        .offset(y: -capOffset)
                }
                .frame(height: 128, alignment: .bottom)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }
}

// Visualizer 2: Radial Halo (Futuristic 48-ray circular beat ring)
private struct RadialHaloVisualizer: View {
    let bands: [Double]
    let bass: Double

    var body: some View {
        Canvas { ctx, size in
            let cx = size.width * 0.5
            let cy = size.height * 0.5
            let baseR = 96.0 + bass * 22.0
            let rayCount = 48

            // Bass aura glow
            let auraR = baseR + 55 + bass * 38
            ctx.fill(
                Path(ellipseIn: CGRect(x: cx - auraR, y: cy - auraR, width: auraR * 2, height: auraR * 2)),
                with: .radialGradient(
                    Gradient(colors: [.cyan.opacity(0.22 + bass * 0.25), .purple.opacity(0.10), .clear]),
                    center: CGPoint(x: cx, y: cy),
                    startRadius: baseR * 0.6,
                    endRadius: auraR
                )
            )

            // Inner glowing ring
            let ringRect = CGRect(x: cx - baseR, y: cy - baseR, width: baseR * 2, height: baseR * 2)
            ctx.stroke(Path(ellipseIn: ringRect), with: .color(.cyan.opacity(0.55 + bass * 0.4)), lineWidth: 2.2)

            // 48 mirrored radial spectrum rays
            for i in 0..<rayCount {
                let halfIdx = i < rayCount / 2 ? i : (rayCount - 1 - i)
                let bandIdx = min(bands.count - 1, Int(Double(halfIdx) / Double(rayCount / 2) * Double(bands.count - 1)))
                let amp = bands[bandIdx]
                let rayLen = 8.0 + amp * 88.0
                let angle = (Double(i) / Double(rayCount)) * Double.pi * 2 - Double.pi / 2

                let p1 = CGPoint(x: cx + cos(angle) * (baseR + 4), y: cy + sin(angle) * (baseR + 4))
                let p2 = CGPoint(x: cx + cos(angle) * (baseR + 4 + rayLen), y: cy + sin(angle) * (baseR + 4 + rayLen))
                var p = Path()
                p.move(to: p1)
                p.addLine(to: p2)

                let color: Color = i % 2 == 0 ? .cyan : .pink
                ctx.stroke(p, with: .color(color.opacity(0.45 + amp * 0.55)), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
            }
        }
        .frame(width: 420, height: 420)
    }
}

// Visualizer 3: Liquid Wave (Layered silk frequency ribbons)
private struct LiquidWaveVisualizer: View {
    let bands: [Double]
    let bass: Double

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            let layers: [(Color, Double, Double)] = [
                (.cyan.opacity(0.50), 1.0, 0.0),
                (.indigo.opacity(0.45), 0.78, 3.0),
                (.pink.opacity(0.42), 0.58, 6.0)
            ]

            for (color, scale, shift) in layers {
                var path = Path()
                path.move(to: CGPoint(x: 0, y: h))
                let count = bands.count
                for i in 0..<count {
                    let x = (Double(i) / Double(max(1, count - 1))) * w
                    let idx = (i + Int(shift)) % count
                    let y = h - 10 - bands[idx] * (h - 24) * scale
                    if i == 0 {
                        path.addLine(to: CGPoint(x: x, y: y))
                    } else {
                        let prevX = (Double(i - 1) / Double(max(1, count - 1))) * w
                        let prevIdx = (i - 1 + Int(shift)) % count
                        let prevY = h - 10 - bands[prevIdx] * (h - 24) * scale
                        let midX = (prevX + x) * 0.5
                        path.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: midX, y: prevY), control2: CGPoint(x: midX, y: y))
                    }
                }
                path.addLine(to: CGPoint(x: w, y: h))
                path.closeSubpath()
                ctx.fill(path, with: .linearGradient(Gradient(colors: [color, color.opacity(0.03)]), startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: h)))
                ctx.stroke(path, with: .color(color.opacity(0.9)), lineWidth: 2.0)
            }
        }
        .frame(width: 720, height: 150)
    }
}

// Visualizer 4: Cyber Mirror (Symmetrical dual-reflection equalizer)
private struct CyberMirrorVisualizer: View {
    let bands: [Double]
    let bass: Double

    var body: some View {
        HStack(spacing: 4.5) {
            ForEach(0..<bands.count, id: \.self) { i in
                let val = bands[i]
                let halfH = max(4, val * 62)

                VStack(spacing: 2) {
                    Capsule()
                        .fill(LinearGradient(colors: [.pink, .cyan], startPoint: .top, endPoint: .bottom))
                        .frame(width: 5.5, height: halfH)
                    Capsule()
                        .fill(LinearGradient(colors: [.cyan.opacity(0.75), .purple.opacity(0.25)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 5.5, height: halfH * 0.65)
                }
            }
        }
        .frame(height: 140)
        .padding(.horizontal, 12)
    }
}

// Visualizer 5: Bass Pulse Orb (Breathing holographic core + frequency arcs)
private struct BassPulseOrbVisualizer: View {
    let bands: [Double]
    let bass: Double

    var body: some View {
        let mid = bands.count > 16 ? (bands[8] + bands[12] + bands[16]) / 3.0 : bass
        let high = bands.count > 28 ? (bands[22] + bands[26] + bands[30]) / 3.0 : bass

        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.cyan.opacity(0.45 + bass * 0.45), .purple.opacity(0.25 + mid * 0.3), .clear],
                        center: .center,
                        startRadius: 10,
                        endRadius: 120 + bass * 55
                    )
                )
                .frame(width: 280 + bass * 80, height: 280 + bass * 80)

            Circle()
                .stroke(
                    AngularGradient(colors: [.cyan, .purple, .pink, .cyan], center: .center),
                    lineWidth: 3 + bass * 4
                )
                .frame(width: 110 + bass * 42, height: 110 + bass * 42)
                .shadow(color: .cyan.opacity(0.7), radius: 14)

            Circle()
                .stroke(.pink.opacity(0.65), style: StrokeStyle(lineWidth: 2.2, dash: [18, 12]))
                .frame(width: 156 + mid * 48, height: 156 + mid * 48)

            Circle()
                .stroke(.cyan.opacity(0.5), style: StrokeStyle(lineWidth: 1.6, dash: [8, 16]))
                .frame(width: 196 + high * 54, height: 196 + high * 54)
        }
    }
}

private struct MinimalClockView: View {
    let use24Hour: Bool
    let alignLeading: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            VStack(alignment: alignLeading ? .leading : .center, spacing: 6) {
                Text(formatClockTime(context.date, use24Hour: use24Hour))
                    .font(.system(size: alignLeading ? 74 : 90, weight: .thin, design: .rounded))
                    .foregroundStyle(.white.opacity(0.92))
                    .shadow(color: .black.opacity(0.45), radius: 18, y: 6)

                Text(context.date, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.system(size: 19, weight: .medium, design: .rounded))
                    .tracking(1.1)
                    .foregroundStyle(.white.opacity(0.76))
                    .shadow(color: .black.opacity(0.4), radius: 10, y: 3)
            }
        }
    }
}

private struct NeonPulseClockView: View {
    let use24Hour: Bool
    let alignLeading: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.1)) { context in
            let sec = Calendar.current.component(.second, from: context.date)
            let nano = Calendar.current.component(.nanosecond, from: context.date)
            let smoothSec = Double(sec) + Double(nano) / 1_000_000_000.0
            let pulse = 0.65 + 0.35 * sin(smoothSec * .pi)

            VStack(alignment: alignLeading ? .leading : .center, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(formatClockTime(context.date, use24Hour: use24Hour))
                        .font(.system(size: 84, weight: .bold, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.cyan, Color(red: 0.62, green: 0.56, blue: 1.0), .pink],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .shadow(color: .cyan.opacity(0.55 * pulse), radius: 22)
                        .shadow(color: .pink.opacity(0.35 * pulse), radius: 34)

                    Text(String(format: "%02d", sec))
                        .font(.system(size: 28, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.8))
                }

                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.14)).frame(width: 220, height: 4)
                    Capsule()
                        .fill(LinearGradient(colors: [.cyan, .purple, .pink], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(8, 220 * (smoothSec / 60.0)), height: 4)
                        .shadow(color: .cyan.opacity(0.8), radius: 8)
                }

                Text(context.date, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                    .tracking(2.0)
                    .foregroundStyle(.white.opacity(0.75))
            }
        }
    }
}

private struct FlipCardClockView: View {
    let use24Hour: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let cal = Calendar.current
            let rawHour = cal.component(.hour, from: context.date)
            let hour = use24Hour ? rawHour : ((rawHour % 12) == 0 ? 12 : rawHour % 12)
            let minute = cal.component(.minute, from: context.date)
            let second = cal.component(.second, from: context.date)
            let colonVisible = second % 2 == 0

            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    flipTile(String(format: "%02d", hour))
                    Text(":")
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(colonVisible ? 0.9 : 0.25))
                    flipTile(String(format: "%02d", minute))
                    flipTile(String(format: "%02d", second), small: true)
                }

                Text(context.date, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(.white.opacity(0.78))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 5)
                    .background(.black.opacity(0.45), in: Capsule())
            }
        }
    }

    private func flipTile(_ text: String, small: Bool = false) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(LinearGradient(colors: [Color.black.opacity(0.78), Color(white: 0.12).opacity(0.84)], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.18), lineWidth: 1))
                .shadow(color: .black.opacity(0.5), radius: 14, y: 8)
            Text(text)
                .font(.system(size: small ? 36 : 64, weight: .bold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.95))
            Rectangle().fill(.black.opacity(0.55)).frame(height: 2)
        }
        .frame(width: small ? 68 : 112, height: small ? 72 : 116)
    }
}

private struct AnalogOrbitClockView: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 0.1)) { context in
            let cal = Calendar.current
            let hour = Double(cal.component(.hour, from: context.date) % 12)
            let minute = Double(cal.component(.minute, from: context.date))
            let sec = Double(cal.component(.second, from: context.date))
            let nano = Double(cal.component(.nanosecond, from: context.date)) / 1_000_000_000.0
            let smoothSec = sec + nano

            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .overlay(Circle().fill(.black.opacity(0.32)))
                        .overlay(Circle().stroke(.white.opacity(0.28), lineWidth: 1.5))
                        .shadow(color: .black.opacity(0.45), radius: 22, y: 8)

                    ForEach(0..<12, id: \.self) { tick in
                        Capsule()
                            .fill(.white.opacity(tick % 3 == 0 ? 0.9 : 0.35))
                            .frame(width: tick % 3 == 0 ? 3 : 1.5, height: tick % 3 == 0 ? 12 : 7)
                            .offset(y: -76)
                            .rotationEffect(.degrees(Double(tick) * 30))
                    }

                    Capsule().fill(.white.opacity(0.95)).frame(width: 4.5, height: 46).offset(y: -23)
                        .rotationEffect(.degrees((hour + minute / 60.0) * 30.0))
                    Capsule().fill(.white.opacity(0.88)).frame(width: 3, height: 64).offset(y: -32)
                        .rotationEffect(.degrees((minute + smoothSec / 60.0) * 6.0))
                    Capsule().fill(.cyan).frame(width: 1.8, height: 74).offset(y: -32)
                        .rotationEffect(.degrees(smoothSec * 6.0))
                        .shadow(color: .cyan.opacity(0.8), radius: 6)
                    Circle().fill(.white).frame(width: 8, height: 8)
                }
                .frame(width: 184, height: 184)

                Text(context.date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .tracking(1.6)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
    }
}

private func formatClockTime(_ date: Date, use24Hour: Bool) -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = use24Hour ? "HH:mm" : "h:mm a"
    return formatter.string(from: date)
}
