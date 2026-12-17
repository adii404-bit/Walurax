import AppKit
import AVFoundation
import SwiftUI
import WebKit

/// Fullscreen Ambient / Standby Mode window (Pro).
/// Shows the user's active live wallpaper + giant animated Pro clock + live Weather & Now Playing HUD.
@MainActor
final class StandbyModeWindow: NSWindow {
    private var player: AVQueuePlayer?
    private var playerLooper: AVPlayerLooper?
    private var playerLayer: AVPlayerLayer?
    private var webView: WKWebView?
    private var hudHost: NSHostingView<StandbyHUDView>?

    private let onDismiss: () -> Void
    private var launchedAt: Date = Date()
    private var initialMouse: NSPoint = NSEvent.mouseLocation
    private var globalMouseMonitor: Any?
    private var localKeyMonitor: Any?

    init(screen: NSScreen, item: WallpaperItem, manager: WallpaperManager, isPrimary: Bool, onDismiss: @escaping () -> Void) {
        self.onDismiss = onDismiss

        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        self.setFrame(screen.frame, display: true)
        self.level = .screenSaver
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        self.isOpaque = true
        self.backgroundColor = .black
        self.hasShadow = false
        self.isReleasedWhenClosed = false
        self.acceptsMouseMovedEvents = true

        let root = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
        root.wantsLayer = true
        root.layer?.backgroundColor = NSColor.black.cgColor
        root.autoresizingMask = [.width, .height]
        self.contentView = root

        // Mount active wallpaper media
        switch item.kind {
        case .localVideo, .bundledVideo:
            if let url = item.resolvedVideoURL {
                setupVideo(url: url, root: root, speed: Float(manager.playbackSpeed))
            }
        case .builtInScene:
            setupWebScene(sceneKey: item.source, root: root)
        case .webURL:
            setupWebURL(urlString: item.source, root: root)
        }

        // Mount Standby HUD on primary screen
        if isPrimary {
            let hud = NSHostingView(rootView: StandbyHUDView(manager: manager, onWake: onDismiss))
            hud.frame = root.bounds
            hud.autoresizingMask = [.width, .height]
            hud.wantsLayer = true
            hud.layer?.backgroundColor = NSColor.clear.cgColor
            root.addSubview(hud, positioned: .above, relativeTo: nil)
            self.hudHost = hud
        }

        self.launchedAt = Date()
        self.initialMouse = NSEvent.mouseLocation
        installWakeMonitors()
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    func cleanup() {
        if let m = globalMouseMonitor { NSEvent.removeMonitor(m); globalMouseMonitor = nil }
        if let k = localKeyMonitor { NSEvent.removeMonitor(k); localKeyMonitor = nil }
        player?.pause()
        playerLooper?.disableLooping()
        playerLooper = nil
        player = nil
        playerLayer?.removeFromSuperlayer()
        playerLayer = nil
        webView?.stopLoading()
        webView?.removeFromSuperview()
        webView = nil
    }

    private func installWakeMonitors() {
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] _ in
            self?.onDismiss()
            return nil
        }

        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDown, .keyDown]) { [weak self] event in
            Task { @MainActor in
                guard let self else { return }
                // Brief 0.9s grace period after launch so clicking the launch button doesn't instantly close Standby
                guard Date().timeIntervalSince(self.launchedAt) > 0.9 else { return }
                if event.type == .keyDown {
                    self.onDismiss()
                } else if event.type == .mouseMoved {
                    let cur = NSEvent.mouseLocation
                    if hypot(cur.x - self.initialMouse.x, cur.y - self.initialMouse.y) > 36 {
                        self.onDismiss()
                    }
                }
            }
        }
    }

    private func setupVideo(url: URL, root: NSView, speed: Float) {
        guard let rootLayer = root.layer else { return }
        let template = AVPlayerItem(url: url)
        let q = AVQueuePlayer()
        q.actionAtItemEnd = .none
        q.isMuted = true
        let looper = AVPlayerLooper(player: q, templateItem: template)
        let layer = AVPlayerLayer(player: q)
        layer.frame = root.bounds
        layer.videoGravity = .resizeAspectFill
        layer.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
        rootLayer.insertSublayer(layer, at: 0)
        self.player = q
        self.playerLooper = looper
        self.playerLayer = layer
        q.play()
        q.rate = speed
    }

    private func setupWebScene(sceneKey: String, root: NSView) {
        let wv = WKWebView(frame: root.bounds, configuration: WKWebViewConfiguration())
        wv.autoresizingMask = [.width, .height]
        wv.setValue(false, forKey: "drawsBackground")
        root.addSubview(wv, positioned: .below, relativeTo: nil)
        wv.loadHTMLString(SceneTemplates.html(for: sceneKey), baseURL: nil)
        self.webView = wv
    }

    private func setupWebURL(urlString: String, root: NSView) {
        guard let url = URL(string: urlString) else { return }
        let wv = WKWebView(frame: root.bounds, configuration: WKWebViewConfiguration())
        wv.autoresizingMask = [.width, .height]
        root.addSubview(wv, positioned: .below, relativeTo: nil)
        wv.load(URLRequest(url: url))
        self.webView = wv
    }
}

struct StandbyHUDView: View {
    @Bindable var manager: WallpaperManager
    let onWake: () -> Void

    var body: some View {
        ZStack {
            // Subtle vignette for crisp Standby readability
            LinearGradient(
                colors: [.black.opacity(0.35), .clear, .black.opacity(0.50)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                Spacer()

                // Giant Crisp Standby Clock (uses user's local timezone & 12h/24h preference)
                TimelineView(.periodic(from: .now, by: 1.0)) { context in
                    VStack(spacing: 10) {
                        Text(formatStandbyTime(context.date, use24Hour: manager.use24HourClock))
                            .font(.system(size: 138, weight: .ultraLight, design: .rounded))
                            .foregroundStyle(.white.opacity(0.95))
                            .shadow(color: .black.opacity(0.55), radius: 28, y: 8)
                            .monospacedDigit()

                        Text(context.date, format: .dateTime.weekday(.wide).month(.wide).day())
                            .font(.system(size: 24, weight: .medium, design: .rounded))
                            .tracking(1.6)
                            .foregroundStyle(.white.opacity(0.78))
                            .shadow(color: .black.opacity(0.45), radius: 12, y: 4)
                    }
                }

                Spacer()

                // Bottom Standby Info Pill (Weather + Now Playing + Controls)
                HStack(spacing: 20) {
                    if manager.weather.isLoaded {
                        let temp = manager.useFahrenheit
                            ? Int(round(manager.weather.temperatureC * 9.0 / 5.0 + 32.0))
                            : Int(round(manager.weather.temperatureC))
                        HStack(spacing: 8) {
                            Image(systemName: manager.weather.symbolName)
                                .symbolRenderingMode(.multicolor)
                                .font(.title3)
                            Text("\(manager.weather.city) • \(temp)\(manager.useFahrenheit ? "°F" : "°C")")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.white.opacity(0.9))
                        }
                    }

                    if manager.nowPlaying.isActive {
                        Divider().frame(height: 18).overlay(.white.opacity(0.25))
                        HStack(spacing: 8) {
                            if !manager.nowPlaying.artworkURL.isEmpty, let artURL = URL(string: manager.nowPlaying.artworkURL) {
                                AsyncImage(url: artURL) { phase in
                                    if case .success(let img) = phase {
                                        img.resizable().scaledToFill()
                                    } else {
                                        Image(systemName: "music.note").foregroundStyle(.pink)
                                    }
                                }
                                .frame(width: 24, height: 24)
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                            } else {
                                Image(systemName: manager.nowPlaying.isPlaying ? "waveform" : "music.note")
                                    .foregroundStyle(.pink)
                            }
                            Text("\(manager.nowPlaying.title) — \(manager.nowPlaying.artist)")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.white.opacity(0.9))
                                .lineLimit(1)
                                .frame(maxWidth: 280)
                        }
                    }

                    Divider().frame(height: 18).overlay(.white.opacity(0.25))

                    Button("Wake") { onWake() }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.white.opacity(0.16), in: Capsule())
                        .buttonStyle(.plain)

                    Button {
                        onWake()
                        LockScreenSync.lockMacScreen()
                    } label: {
                        Label("Lock Mac", systemImage: "lock.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.indigo.opacity(0.75), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(.white.opacity(0.2), lineWidth: 1))
                .padding(.bottom, 42)
            }
        }
    }

    private func formatStandbyTime(_ date: Date, use24Hour: Bool) -> String {
        let f = DateFormatter()
        f.timeZone = TimeZone.autoupdatingCurrent
        f.dateFormat = use24Hour ? "HH:mm" : "h:mm"
        return f.string(from: date)
    }
}
