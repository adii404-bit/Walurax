import AppKit
import Darwin
import Foundation
import IOKit.ps

struct LiveSystemMetrics {
    let cpuPercent: Int
    let batteryPercent: Int
    let isCharging: Bool
    let hasBattery: Bool
    let usedMemoryGB: Double
    let totalMemoryGB: Double
    let memoryRatio: Double
}

struct LiveNetworkSpeed {
    let downBytesPerSec: Double
    let upBytesPerSec: Double

    var formattedDown: String { Self.formatRate(downBytesPerSec) }
    var formattedUp: String { Self.formatRate(upBytesPerSec) }

    static func formatRate(_ bps: Double) -> String {
        if bps >= 1_048_576 {
            return String(format: "%.1f MB/s", bps / 1_048_576.0)
        } else if bps >= 1024 {
            return String(format: "%.0f KB/s", bps / 1024.0)
        } else {
            return String(format: "%.0f B/s", max(0, bps))
        }
    }
}

@MainActor
final class SystemTelemetrySampler {
    static let shared = SystemTelemetrySampler()

    private var prevUser: UInt64 = 0
    private var prevSystem: UInt64 = 0
    private var prevIdle: UInt64 = 0
    private var prevNice: UInt64 = 0
    private var hasCPU = false

    private var prevInBytes: UInt64 = 0
    private var prevOutBytes: UInt64 = 0
    private var prevNetTime: Date?

    func sampleSystem() -> LiveSystemMetrics {
        var cpuPct = 0
        var cpuInfo = host_cpu_load_info()
        var cpuCount = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride)
        let cpuRes = withUnsafeMutablePointer(to: &cpuInfo) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(cpuCount)) { intPtr in
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, intPtr, &cpuCount)
            }
        }
        if cpuRes == KERN_SUCCESS {
            let user = UInt64(cpuInfo.cpu_ticks.0)
            let system = UInt64(cpuInfo.cpu_ticks.1)
            let idle = UInt64(cpuInfo.cpu_ticks.2)
            let nice = UInt64(cpuInfo.cpu_ticks.3)
            if hasCPU {
                let dUser = user >= prevUser ? user - prevUser : 0
                let dSys = system >= prevSystem ? system - prevSystem : 0
                let dIdle = idle >= prevIdle ? idle - prevIdle : 0
                let dNice = nice >= prevNice ? nice - prevNice : 0
                let total = dUser + dSys + dIdle + dNice
                if total > 0 { cpuPct = Int((Double(dUser + dSys + dNice) / Double(total)) * 100.0) }
            }
            prevUser = user; prevSystem = system; prevIdle = idle; prevNice = nice; hasCPU = true
        }

        var percent = 100, charging = false, hasBattery = false
        if let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
           let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef] {
            for source in sources {
                if let info = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any],
                   let cur = info[kIOPSCurrentCapacityKey as String] as? Int,
                   let maxCap = info[kIOPSMaxCapacityKey as String] as? Int, maxCap > 0 {
                    hasBattery = true
                    percent = Int((Double(cur) / Double(maxCap)) * 100.0)
                    charging = (info[kIOPSIsChargingKey as String] as? Bool) ?? false
                    break
                }
            }
        }

        let totalBytes = Double(ProcessInfo.processInfo.physicalMemory)
        let totalGB = totalBytes / 1_073_741_824.0
        var usedGB = totalGB * 0.45

        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &stats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPtr, &count)
            }
        }
        if result == KERN_SUCCESS {
            let pageSize = Double(sysconf(_SC_PAGESIZE))
            let active = Double(stats.active_count) * pageSize
            let wired = Double(stats.wire_count) * pageSize
            let compressed = Double(stats.compressor_page_count) * pageSize
            usedGB = (active + wired + compressed) / 1_073_741_824.0
        }

        return LiveSystemMetrics(
            cpuPercent: min(100, max(0, cpuPct)),
            batteryPercent: percent,
            isCharging: charging,
            hasBattery: hasBattery,
            usedMemoryGB: usedGB,
            totalMemoryGB: totalGB,
            memoryRatio: min(1.0, max(0.05, usedGB / max(1.0, totalGB)))
        )
    }

    func sampleNetwork() -> LiveNetworkSpeed {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else {
            return LiveNetworkSpeed(downBytesPerSec: 0, upBytesPerSec: 0)
        }
        defer { freeifaddrs(ifaddr) }

        var totalIn: UInt64 = 0, totalOut: UInt64 = 0
        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr {
            let flags = Int32(current.pointee.ifa_flags)
            if (flags & IFF_UP) != 0 && (flags & IFF_LOOPBACK) == 0,
               let addr = current.pointee.ifa_addr,
               addr.pointee.sa_family == UInt8(AF_LINK),
               let dataPtr = current.pointee.ifa_data {
                let net = dataPtr.assumingMemoryBound(to: if_data.self).pointee
                totalIn += UInt64(net.ifi_ibytes)
                totalOut += UInt64(net.ifi_obytes)
            }
            ptr = current.pointee.ifa_next
        }

        let now = Date()
        var down: Double = 0, up: Double = 0
        if let lastTime = prevNetTime {
            let dt = max(0.25, now.timeIntervalSince(lastTime))
            if totalIn >= prevInBytes { down = Double(totalIn - prevInBytes) / dt }
            if totalOut >= prevOutBytes { up = Double(totalOut - prevOutBytes) / dt }
        }
        prevInBytes = totalIn; prevOutBytes = totalOut; prevNetTime = now
        return LiveNetworkSpeed(downBytesPerSec: down, upBytesPerSec: up)
    }

    func sampleStorageAndUptime() -> StorageUptimeInfo {
        let homeURL = URL(fileURLWithPath: "/")
        var totalGB: Double = 256
        var freeGB: Double = 128
        if let values = try? homeURL.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]),
           let total = values.volumeTotalCapacity {
            totalGB = Double(total) / 1_000_000_000.0
            if let avail = values.volumeAvailableCapacityForImportantUsage {
                freeGB = Double(avail) / 1_000_000_000.0
            }
        }
        let usedGB = max(0, totalGB - freeGB)

        let upSec = Int(ProcessInfo.processInfo.systemUptime)
        let days = upSec / 86400
        let hours = (upSec % 86400) / 3600
        let mins = (upSec % 3600) / 60
        let upStr = days > 0 ? "\(days)d \(hours)h" : "\(hours)h \(mins)m"

        return StorageUptimeInfo(usedGB: usedGB, totalGB: totalGB, freeGB: freeGB, uptimeText: upStr)
    }
}

enum LiveDataProviders {
    // MARK: - Universal Media Player (Spotify, Apple Music, Chrome/YouTube Music, Brave, Arc, Safari)
    static func parseNotification(_ notification: Notification) -> NowPlayingInfo? {
        guard let info = notification.userInfo else { return nil }
        let name = info["Name"] as? String ?? ""
        let artist = info["Artist"] as? String ?? ""
        let state = (info["Player State"] as? String ?? "").lowercased()
        let isSpotify = notification.name.rawValue.lowercased().contains("spotify")
        let source = isSpotify ? "Spotify" : "Apple Music"
        let totalTimeMs = (info["Total Time"] as? Double) ?? 0
        let durationSec = totalTimeMs > 1000 ? totalTimeMs / 1000.0 : totalTimeMs

        if state == "stopped" || name.isEmpty {
            return NowPlayingInfo(title: "", artist: "", sourceApp: source, isPlaying: false)
        }
        return NowPlayingInfo(
            title: name,
            artist: artist,
            sourceApp: source,
            isPlaying: state == "playing",
            positionSeconds: 0,
            durationSeconds: durationSec
        )
    }

    private static let browserBundleIDs: [String: String] = [
        "Google Chrome": "com.google.Chrome",
        "Brave Browser": "com.brave.Browser",
        "Arc": "company.thebrowser.Browser",
        "Safari": "com.apple.Safari",
        "Spotify": "com.spotify.client",
        "Apple Music": "com.apple.Music",
        "Music": "com.apple.Music"
    ]

    private static func isAppRunning(_ appName: String) -> Bool {
        guard let bid = browserBundleIDs[appName] else { return false }
        return NSWorkspace.shared.runningApplications.contains { $0.bundleIdentifier == bid }
    }

    /// Queries Spotify, Apple Music, Google Chrome, Brave, Arc, and Safari (including YouTube & YouTube Music).
    /// Checks NSWorkspace.runningApplications first so macOS NEVER prompts "Where is <App>?" for uninstalled apps.
    static func fetchUniversalNowPlaying() -> NowPlayingInfo? {
        if isAppRunning("Spotify"), let sp = querySpotify() { return sp }
        if isAppRunning("Music"), let am = queryAppleMusic() { return am }
        for browser in ["Google Chrome", "Brave Browser", "Arc"] where isAppRunning(browser) {
            if let br = queryChromiumBrowser(browser) { return br }
        }
        if isAppRunning("Safari"), let sf = querySafari() { return sf }
        return nil
    }

    private static func querySpotify() -> NowPlayingInfo? {
        let script = """
        if application "Spotify" is running then
            tell application "Spotify"
                set pState to player state as string
                if pState is "playing" or pState is "paused" then
                    set tName to name of current track
                    set tArtist to artist of current track
                    set pPos to player position
                    set tDur to (duration of current track) / 1000
                    set tArt to ""
                    try
                        set tArt to artwork url of current track
                    end try
                    return pState & "|||" & tName & "|||" & tArtist & "|||" & (pPos as string) & "|||" & (tDur as string) & "|||" & tArt
                end if
            end tell
        end if
        return ""
        """
        return parseSixPart(runAppleScript(script), source: "Spotify")
    }

    private static func queryAppleMusic() -> NowPlayingInfo? {
        let script = """
        if application "Music" is running then
            tell application "Music"
                set pState to player state as string
                if pState is "playing" or pState is "paused" then
                    set tName to name of current track
                    set tArtist to artist of current track
                    set pPos to player position
                    set tDur to duration of current track
                    return pState & "|||" & tName & "|||" & tArtist & "|||" & (pPos as string) & "|||" & (tDur as string) & "|||"
                end if
            end tell
        end if
        return ""
        """
        return parseSixPart(runAppleScript(script), source: "Apple Music")
    }

    private static func queryChromiumBrowser(_ appName: String) -> NowPlayingInfo? {
        let script = """
        if application "\(appName)" is running then
            tell application "\(appName)"
                repeat with w in windows
                    repeat with t in tabs of w
                        set u to URL of t
                        if u contains "youtube.com" or u contains "music.youtube.com" or u contains "open.spotify.com" or u contains "soundcloud.com" then
                            set tabTitle to title of t
                            set jsRes to ""
                            try
                                set jsRes to execute t javascript "(function(){var m=document.querySelector('video,audio'); var art=''; try{ var ms=navigator.mediaSession&&navigator.mediaSession.metadata; if(ms&&ms.artwork&&ms.artwork.length){ art=ms.artwork[ms.artwork.length-1].src||''; } }catch(e){} if(!art){ var img=document.querySelector('ytmusic-player-bar img.image, img.ytmusic-player-bar'); if(img&&img.src) art=img.src; } var st=m?(m.paused?'paused':'playing'):'playing'; var ct=m?(m.currentTime||0):0; var dur=m?(m.duration||0):0; return st+'|||'+ct+'|||'+dur+'|||'+art;})()"
                            end try
                            return tabTitle & "###" & u & "###" & jsRes
                        end if
                    end repeat
                end repeat
            end tell
        end if
        return ""
        """
        guard let raw = runAppleScript(script), !raw.isEmpty else { return nil }
        let parts = raw.components(separatedBy: "###")
        let cleanTitle = parts[0]
            .replacingOccurrences(of: " - YouTube Music", with: "")
            .replacingOccurrences(of: " - YouTube", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let urlStr = parts.count > 1 ? parts[1] : ""
        let sourceLabel = urlStr.contains("music.youtube") ? "YouTube Music" : (urlStr.contains("youtube.com") ? "YouTube (\(appName))" : appName)

        var playing = true
        var pos: Double = 0
        var dur: Double = 0
        var artURL = ""
        if parts.count > 2 && !parts[2].isEmpty {
            let m = parts[2].components(separatedBy: "|||")
            if m.count >= 3 {
                playing = m[0] == "playing"
                pos = Double(m[1]) ?? 0
                dur = Double(m[2]) ?? 0
            }
            if m.count >= 4 {
                artURL = m[3].trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        // Fallback: extract YouTube video ID thumbnail directly from URL
        if artURL.isEmpty, let ytID = extractYouTubeID(from: urlStr) {
            artURL = "https://i.ytimg.com/vi/\(ytID)/hqdefault.jpg"
        }

        return NowPlayingInfo(
            title: cleanTitle.isEmpty ? sourceLabel : cleanTitle,
            artist: sourceLabel,
            sourceApp: appName,
            isPlaying: playing,
            positionSeconds: pos.isFinite ? pos : 0,
            durationSeconds: dur.isFinite ? dur : 0,
            artworkURL: artURL
        )
    }

    private static func extractYouTubeID(from urlString: String) -> String? {
        guard let comps = URLComponents(string: urlString),
              let v = comps.queryItems?.first(where: { $0.name == "v" })?.value,
              !v.isEmpty else { return nil }
        return v
    }

    private static func querySafari() -> NowPlayingInfo? {
        let script = """
        if application "Safari" is running then
            tell application "Safari"
                repeat with w in windows
                    repeat with t in tabs of w
                        set u to URL of t
                        if u contains "youtube.com" or u contains "music.youtube.com" or u contains "soundcloud.com" then
                            return (name of t) & "###" & u
                        end if
                    end repeat
                end repeat
            end tell
        end if
        return ""
        """
        guard let raw = runAppleScript(script), !raw.isEmpty else { return nil }
        let parts = raw.components(separatedBy: "###")
        let cleanTitle = parts[0]
            .replacingOccurrences(of: " - YouTube Music", with: "")
            .replacingOccurrences(of: " - YouTube", with: "")
        let urlStr = parts.count > 1 ? parts[1] : ""
        let art = extractYouTubeID(from: urlStr).map { "https://i.ytimg.com/vi/\($0)/hqdefault.jpg" } ?? ""
        return NowPlayingInfo(title: cleanTitle, artist: "Safari Media", sourceApp: "Safari", isPlaying: true, positionSeconds: 0, durationSeconds: 0, artworkURL: art)
    }

    private static func parseSixPart(_ output: String?, source: String) -> NowPlayingInfo? {
        guard let output, !output.isEmpty else { return nil }
        let parts = output.components(separatedBy: "|||")
        guard parts.count >= 5 else { return nil }
        let art = parts.count >= 6 ? parts[5].trimmingCharacters(in: .whitespacesAndNewlines) : ""
        return NowPlayingInfo(
            title: parts[1],
            artist: parts[2],
            sourceApp: source,
            isPlaying: parts[0].lowercased() == "playing",
            positionSeconds: Double(parts[3]) ?? 0,
            durationSeconds: Double(parts[4]) ?? 0,
            artworkURL: art
        )
    }

    /// Resolves high-res album artwork via iTunes Search API when a player doesn't expose an artwork URL directly.
    static func fetchFallbackArtworkURL(title: String, artist: String) async -> String? {
        let query = "\(title) \(artist)".trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty,
              let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://itunes.apple.com/search?term=\(encoded)&entity=song&limit=1") else { return nil }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let results = json["results"] as? [[String: Any]],
               let first = results.first,
               let art100 = first["artworkUrl100"] as? String {
                return art100.replacingOccurrences(of: "100x100bb", with: "300x300bb")
            }
        } catch {}
        return nil
    }

    static func sendMediaCommand(_ command: String, preferredApp: String) {
        if preferredApp == "Google Chrome" || preferredApp == "Brave Browser" || preferredApp == "Arc" {
            guard isAppRunning(preferredApp) else { return }
            let js: String
            switch command {
            case "playpause":
                js = "var m=document.querySelector('video,audio'); if(m){ m.paused ? m.play() : m.pause(); }"
            case "next track":
                js = "var b=document.querySelector('.ytp-next-button, .next-button'); if(b){ b.click(); } else { var m=document.querySelector('video,audio'); if(m) m.currentTime += 15; }"
            default:
                js = "var b=document.querySelector('.ytp-prev-button, .previous-button'); if(b){ b.click(); } else { var m=document.querySelector('video,audio'); if(m) m.currentTime = Math.max(0, m.currentTime - 15); }"
            }
            let script = """
            tell application "\(preferredApp)"
                repeat with w in windows
                    repeat with t in tabs of w
                        set u to URL of t
                        if u contains "youtube.com" or u contains "music.youtube.com" or u contains "soundcloud.com" then
                            try
                                execute t javascript "\(js)"
                            end try
                            return
                        end if
                    end repeat
                end repeat
            end tell
            """
            _ = runAppleScript(script)
            return
        }

        let target = preferredApp == "Apple Music" ? "Music" : "Spotify"
        if isAppRunning(target) {
            _ = runAppleScript("tell application \"\(target)\" to \(command)")
        } else if isAppRunning("Music") {
            _ = runAppleScript("tell application \"Music\" to \(command)")
        } else if isAppRunning("Spotify") {
            _ = runAppleScript("tell application \"Spotify\" to \(command)")
        }
    }

    static func seekMedia(to seconds: Double, preferredApp: String) {
        let clamped = max(0, seconds)
        if preferredApp == "Google Chrome" || preferredApp == "Brave Browser" || preferredApp == "Arc" {
            guard isAppRunning(preferredApp) else { return }
            let script = """
            tell application "\(preferredApp)"
                repeat with w in windows
                    repeat with t in tabs of w
                        set u to URL of t
                        if u contains "youtube.com" or u contains "music.youtube.com" or u contains "soundcloud.com" then
                            try
                                execute t javascript "var m=document.querySelector('video,audio'); if(m){ m.currentTime = \(clamped); }"
                            end try
                            return
                        end if
                    end repeat
                end repeat
            end tell
            """
            _ = runAppleScript(script)
            return
        }

        let target = preferredApp == "Apple Music" ? "Music" : "Spotify"
        guard isAppRunning(target) else { return }
        _ = runAppleScript("tell application \"\(target)\" to set player position to \(clamped)")
    }

    private static func runAppleScript(_ source: String) -> String? {
        guard let script = NSAppleScript(source: source) else { return nil }
        var error: NSDictionary?
        let descriptor = script.executeAndReturnError(&error)
        guard error == nil else { return nil }
        return descriptor.stringValue
    }

    // MARK: - Accurate Regional Weather (User Location via IP Geolocation or Manual City -> Open-Meteo)
    static func fetchRegionalWeather(customCity: String) async -> WeatherInfo {
        let trimmedCity = customCity.trimmingCharacters(in: .whitespacesAndNewlines)
        var lat: Double?
        var lon: Double?
        var resolvedCity = trimmedCity

        if !trimmedCity.isEmpty {
            // Geocode user's manual city via Open-Meteo Geocoding API
            if let encoded = trimmedCity.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
               let geoURL = URL(string: "https://geocoding-api.open-meteo.com/v1/search?name=\(encoded)&count=1&language=en&format=json") {
                if let (data, _) = try? await URLSession.shared.data(from: geoURL),
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let results = json["results"] as? [[String: Any]],
                   let first = results.first {
                    lat = first["latitude"] as? Double
                    lon = first["longitude"] as? Double
                    resolvedCity = first["name"] as? String ?? trimmedCity
                }
            }
        } else {
            // Auto-detect user's real city & coordinates via ipwho.is (fast, accurate, no key)
            if let ipURL = URL(string: "https://ipwho.is/") {
                if let (data, _) = try? await URLSession.shared.data(from: ipURL),
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   (json["success"] as? Bool) == true {
                    lat = json["latitude"] as? Double
                    lon = json["longitude"] as? Double
                    resolvedCity = json["city"] as? String ?? (json["region"] as? String ?? "Local")
                }
            }
        }

        guard let lat, let lon,
              let meteoURL = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,is_day&timezone=auto") else {
            return WeatherInfo(temperatureC: 24, feelsLikeC: 24, humidity: 55, condition: "Clear", symbolName: "sun.max.fill", city: resolvedCity.isEmpty ? "Local" : resolvedCity, isLoaded: true)
        }

        do {
            let (data, _) = try await URLSession.shared.data(from: meteoURL)
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let cur = json["current"] as? [String: Any] {
                let temp = cur["temperature_2m"] as? Double ?? 24.0
                let feels = cur["apparent_temperature"] as? Double ?? temp
                let hum = cur["relative_humidity_2m"] as? Int ?? 55
                let code = cur["weather_code"] as? Int ?? 0
                let isDay = (cur["is_day"] as? Int ?? 1) == 1
                let (cond, sym) = describeWMO(code: code, isDay: isDay)
                return WeatherInfo(
                    temperatureC: temp,
                    feelsLikeC: feels,
                    humidity: hum,
                    condition: cond,
                    symbolName: sym,
                    city: resolvedCity.isEmpty ? "Local" : resolvedCity,
                    isLoaded: true
                )
            }
        } catch {}

        return WeatherInfo(temperatureC: 24, feelsLikeC: 24, humidity: 55, condition: "Clear", symbolName: "sun.max.fill", city: resolvedCity.isEmpty ? "Local" : resolvedCity, isLoaded: true)
    }

    private static func describeWMO(code: Int, isDay: Bool) -> (String, String) {
        switch code {
        case 0: return (isDay ? "Clear Sky" : "Clear Night", isDay ? "sun.max.fill" : "moon.stars.fill")
        case 1, 2: return ("Partly Cloudy", isDay ? "cloud.sun.fill" : "cloud.moon.fill")
        case 3: return ("Overcast", "cloud.fill")
        case 45, 48: return ("Foggy", "cloud.fog.fill")
        case 51, 53, 55, 61, 63, 65, 80, 81, 82: return ("Rain", "cloud.rain.fill")
        case 71, 73, 75, 77, 85, 86: return ("Snow", "snowflake")
        case 95, 96, 99: return ("Thunderstorm", "cloud.bolt.rain.fill")
        default: return ("Clear", isDay ? "sun.max.fill" : "moon.stars.fill")
        }
    }
}
