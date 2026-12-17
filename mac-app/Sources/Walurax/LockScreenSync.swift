import AppKit
import AVFoundation
import Foundation
import WebKit

/// Captures a crisp high-res snapshot of the active live wallpaper and syncs it to macOS's
/// system desktop wallpaper so the real macOS Lock Screen matches seamlessly.
@MainActor
enum LockScreenSync {
    static func syncWallpaper(item: WallpaperItem, webView: WKWebView?) async -> String {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("Walurax", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        // Clean older snapshots so disk usage stays tiny
        if let existing = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
            for file in existing where file.lastPathComponent.hasPrefix("locksync-") {
                try? FileManager.default.removeItem(at: file)
            }
        }

        let targetURL = dir.appendingPathComponent("locksync-\(Int(Date().timeIntervalSince1970)).png")

        var capturedImage: NSImage?
        if let videoURL = item.resolvedVideoURL {
            capturedImage = await extractHighResVideoFrame(path: videoURL.path)
        } else if let webView {
            capturedImage = await snapshotWebView(webView)
        }

        guard let image = capturedImage,
              let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let pngData = rep.representation(using: .png, properties: [:]) else {
            return "Could not capture wallpaper frame yet."
        }

        do {
            try pngData.write(to: targetURL)
            for screen in NSScreen.screens {
                try NSWorkspace.shared.setDesktopImageURL(targetURL, for: screen, options: [:])
            }
            return "Synced to macOS Lock Screen!"
        } catch {
            return "Sync failed: \(error.localizedDescription)"
        }
    }

    static func lockMacScreen() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        task.arguments = ["displaysleepnow"]
        try? task.run()
    }

    private static func snapshotWebView(_ webView: WKWebView) async -> NSImage? {
        let config = WKSnapshotConfiguration()
        config.rect = webView.bounds
        return await withCheckedContinuation { cont in
            webView.takeSnapshot(with: config) { image, _ in
                cont.resume(returning: image)
            }
        }
    }

    private static func extractHighResVideoFrame(path: String) async -> NSImage? {
        let asset = AVURLAsset(url: URL(fileURLWithPath: path))
        let gen = AVAssetImageGenerator(asset: asset)
        gen.appliesPreferredTrackTransform = true
        gen.maximumSize = CGSize(width: 2560, height: 1600)
        return await withCheckedContinuation { cont in
            gen.generateCGImageAsynchronously(for: CMTime(seconds: 1.5, preferredTimescale: 600)) { cgImage, _, _ in
                if let cgImage {
                    cont.resume(returning: NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height)))
                } else {
                    cont.resume(returning: nil)
                }
            }
        }
    }
}
