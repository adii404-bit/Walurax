import AppKit
import AVFoundation
import CoreImage
import SwiftUI
import WebKit

@MainActor
final class DesktopWallpaperWindow: NSWindow {
    private var player: AVQueuePlayer?
    private var playerLooper: AVPlayerLooper?
    private var playerLayer: AVPlayerLayer?
    private var webView: WKWebView?
    private var overlayHost: NSHostingView<DesktopOverlayContainerView>?

    var activeWebView: WKWebView? { webView }

    private var currentItem: WallpaperItem?
    private var isPaused: Bool = false
    private var playbackSpeed: Float = 1.0
    private var volume: Float = 0.0

    init(screen: NSScreen) {
        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        self.setFrame(screen.frame, display: true)
        self.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
        self.collectionBehavior = [
            .canJoinAllSpaces,
            .stationary,
            .ignoresCycle,
            .fullScreenNone
        ]
        self.isOpaque = true
        self.backgroundColor = .black
        self.ignoresMouseEvents = true
        self.hasShadow = false
        self.canHide = false
        self.isReleasedWhenClosed = false

        let rootView = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
        rootView.wantsLayer = true
        rootView.layer?.backgroundColor = NSColor.black.cgColor
        rootView.autoresizingMask = [.width, .height]
        self.contentView = rootView
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func updateFrame(for screen: NSScreen) {
        setFrame(screen.frame, display: true)
        let bounds = NSRect(origin: .zero, size: screen.frame.size)
        contentView?.frame = bounds
        playerLayer?.frame = bounds
        webView?.frame = bounds
        overlayHost?.frame = bounds
    }

    func apply(
        item: WallpaperItem,
        overlay: DesktopOverlayConfig,
        paused: Bool,
        speed: Float,
        volume: Float
    ) {
        self.isPaused = paused
        self.playbackSpeed = speed
        self.volume = volume

        if currentItem != item {
            teardownMedia()
            currentItem = item
            switch item.kind {
            case .localVideo, .bundledVideo:
                if let url = item.resolvedVideoURL {
                    setupVideo(url: url)
                }
            case .builtInScene:
                setupWebScene(sceneKey: item.source)
            case .webURL:
                setupWebURL(urlString: item.source)
            }
        }

        updateOverlay(overlay)
        setPlaybackSpeed(speed)
        setVolume(volume)
        setPaused(paused)
    }

    func setPaused(_ paused: Bool) {
        self.isPaused = paused
        if let player {
            if paused {
                player.pause()
            } else {
                player.play()
                player.rate = playbackSpeed
            }
        }
        if let webView {
            webView.evaluateJavaScript("window.setAuraPaused && window.setAuraPaused(\(paused ? "true" : "false"));", completionHandler: nil)
        }
    }

    func setPlaybackSpeed(_ speed: Float) {
        self.playbackSpeed = speed
        if let player, !isPaused {
            player.rate = speed
        }
        if let webView {
            webView.evaluateJavaScript("window.setAuraSpeed && window.setAuraSpeed(\(speed));", completionHandler: nil)
        }
    }

    func setVolume(_ volume: Float) {
        self.volume = volume
        player?.volume = volume
        player?.isMuted = volume <= 0.001
    }

    func updateOverlay(_ config: DesktopOverlayConfig) {
        guard let rootView = contentView else { return }

        // Apply optional Pro Gaussian blur, plus crisp real-time Retina sharpen for videos
        var videoFilters: [CIFilter] = []
        if currentItem?.kind == .localVideo || currentItem?.kind == .bundledVideo {
            if let sharpen = CIFilter(name: "CISharpenLuminance") {
                sharpen.setDefaults()
                sharpen.setValue(0.45, forKey: kCIInputSharpnessKey)
                videoFilters.append(sharpen)
            }
            if let color = CIFilter(name: "CIColorControls") {
                color.setDefaults()
                color.setValue(1.05, forKey: kCIInputContrastKey)
                color.setValue(1.08, forKey: kCIInputSaturationKey)
                videoFilters.append(color)
            }
        }
        if config.blurAmount > 0.2, let blurFilter = CIFilter(name: "CIGaussianBlur") {
            blurFilter.setDefaults()
            blurFilter.setValue(config.blurAmount, forKey: kCIInputRadiusKey)
            videoFilters.append(blurFilter)
            webView?.wantsLayer = true
            webView?.layer?.filters = [blurFilter]
        } else {
            webView?.layer?.filters = nil
        }
        playerLayer?.filters = videoFilters.isEmpty ? nil : videoFilters

        let hasAnyOverlay = config.showClock
            || config.showVisualizer
            || config.dimAmount > 0.005
            || config.tint != .none

        if hasAnyOverlay {
            let view = DesktopOverlayContainerView(config: config)
            if let overlayHost {
                overlayHost.rootView = view
            } else {
                let host = NSHostingView(rootView: view)
                host.frame = rootView.bounds
                host.autoresizingMask = [.width, .height]
                host.wantsLayer = true
                host.layer?.backgroundColor = NSColor.clear.cgColor
                rootView.addSubview(host, positioned: .above, relativeTo: nil)
                overlayHost = host
            }
            overlayHost?.isHidden = false
        } else {
            overlayHost?.isHidden = true
        }
    }

    private func teardownMedia() {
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

    private func setupVideo(url: URL) {
        guard let rootView = contentView, let rootLayer = rootView.layer else { return }
        let templateItem = AVPlayerItem(url: url)
        let queuePlayer = AVQueuePlayer()
        queuePlayer.actionAtItemEnd = .none
        queuePlayer.volume = volume
        queuePlayer.isMuted = volume <= 0.001

        let looper = AVPlayerLooper(player: queuePlayer, templateItem: templateItem)

        let layer = AVPlayerLayer(player: queuePlayer)
        layer.frame = rootView.bounds
        layer.videoGravity = .resizeAspectFill
        layer.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]

        rootLayer.insertSublayer(layer, at: 0)

        self.player = queuePlayer
        self.playerLooper = looper
        self.playerLayer = layer

        if !isPaused {
            queuePlayer.play()
            queuePlayer.rate = playbackSpeed
        }
    }

    private func setupWebScene(sceneKey: String) {
        guard let rootView = contentView else { return }
        let config = WKWebViewConfiguration()
        config.suppressesIncrementalRendering = false

        let wv = WKWebView(frame: rootView.bounds, configuration: config)
        wv.autoresizingMask = [.width, .height]
        wv.setValue(false, forKey: "drawsBackground")
        rootView.addSubview(wv, positioned: .below, relativeTo: overlayHost)

        let html = SceneTemplates.html(for: sceneKey)
        wv.loadHTMLString(html, baseURL: nil)
        self.webView = wv
    }

    private func setupWebURL(urlString: String) {
        guard let rootView = contentView, let url = URL(string: urlString) else { return }
        let config = WKWebViewConfiguration()
        let wv = WKWebView(frame: rootView.bounds, configuration: config)
        wv.autoresizingMask = [.width, .height]
        rootView.addSubview(wv, positioned: .below, relativeTo: overlayHost)
        wv.load(URLRequest(url: url))
        self.webView = wv
    }
}
