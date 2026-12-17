import Foundation

enum WallpaperKind: String, Codable, Equatable {
    case builtInScene
    case bundledVideo
    case localVideo
    case webURL
}

enum WidgetSize: String, Codable, CaseIterable, Identifiable {
    case small = "S"
    case medium = "M"
    case large = "L"
    case xl = "XL"
    case xxl = "2XL"

    var id: String { rawValue }

    var scale: CGFloat {
        switch self {
        case .small: return 0.86
        case .medium: return 1.05
        case .large: return 1.30
        case .xl: return 1.58
        case .xxl: return 1.88
        }
    }

    var cardWidth: CGFloat {
        switch self {
        case .small: return 225
        case .medium: return 270
        case .large: return 325
        case .xl: return 385
        case .xxl: return 445
        }
    }
}

enum WidgetTheme: String, Codable, CaseIterable, Identifiable {
    case obsidian = "Obsidian"
    case neonCyber = "Neon"
    case crystal = "Crystal"
    case sunset = "Sunset"
    case matrix = "Matrix"
    case snow = "Snow"
    case gold = "Gold"

    var id: String { rawValue }
}

enum WidgetKind: String, Codable, CaseIterable, Identifiable {
    case nowPlaying = "Music & Browser Player"
    case weather = "Live Regional Weather"
    case focus = "Pomodoro Focus"
    case todo = "Quick To-Do"
    case schedule = "Daily Schedule"
    case habits = "Habit Streak Tracker"
    case countdown = "Event Countdown"
    case launcher = "Quick App Launcher"
    case system = "Mac Vitals (CPU/RAM/Bat)"
    case storage = "Disk & Uptime Monitor"
    case network = "Live Network Speed"
    case notes = "Sticky Note"
    case calendar = "Mini Calendar"
    case progress = "Day & Year Progress"
    case worldClock = "World Clock"
    case mantra = "Mantra Pill"

    var id: String { rawValue }

    var sfSymbol: String {
        switch self {
        case .nowPlaying: return "music.note"
        case .weather: return "cloud.sun.fill"
        case .focus: return "timer"
        case .todo: return "checklist"
        case .schedule: return "calendar.badge.clock"
        case .habits: return "flame.fill"
        case .countdown: return "hourglass"
        case .launcher: return "square.grid.2x2.fill"
        case .system: return "cpu"
        case .storage: return "internaldrive.fill"
        case .network: return "arrow.up.arrow.down.circle.fill"
        case .notes: return "note.text"
        case .calendar: return "calendar"
        case .progress: return "chart.bar.fill"
        case .worldClock: return "globe"
        case .mantra: return "quote.bubble.fill"
        }
    }
}

struct WidgetSetting: Codable, Equatable {
    var enabled: Bool = false
    var size: WidgetSize = .medium
    var theme: WidgetTheme = .obsidian
    var opacity: Double = 1.0
    var posX: Double? = nil
    var posY: Double? = nil
}

struct WorldCity: Identifiable, Codable, Equatable {
    let id: String
    let code: String
    let name: String
    let timeZoneID: String

    static let catalog: [WorldCity] = [
        WorldCity(id: "ist", code: "IND", name: "India (IST)", timeZoneID: "Asia/Kolkata"),
        WorldCity(id: "nyc", code: "NYC", name: "New York (USA)", timeZoneID: "America/New_York"),
        WorldCity(id: "lax", code: "LAX", name: "Los Angeles (USA)", timeZoneID: "America/Los_Angeles"),
        WorldCity(id: "ldn", code: "LDN", name: "London (UK)", timeZoneID: "Europe/London"),
        WorldCity(id: "par", code: "PAR", name: "Paris (France)", timeZoneID: "Europe/Paris"),
        WorldCity(id: "ber", code: "BER", name: "Berlin (Germany)", timeZoneID: "Europe/Berlin"),
        WorldCity(id: "dxb", code: "DXB", name: "Dubai (UAE)", timeZoneID: "Asia/Dubai"),
        WorldCity(id: "sgp", code: "SGP", name: "Singapore", timeZoneID: "Asia/Singapore"),
        WorldCity(id: "tyo", code: "TYO", name: "Tokyo (Japan)", timeZoneID: "Asia/Tokyo"),
        WorldCity(id: "sel", code: "SEL", name: "Seoul (Korea)", timeZoneID: "Asia/Seoul"),
        WorldCity(id: "syd", code: "SYD", name: "Sydney (Australia)", timeZoneID: "Australia/Sydney"),
        WorldCity(id: "tor", code: "TOR", name: "Toronto (Canada)", timeZoneID: "America/Toronto"),
        WorldCity(id: "sao", code: "SAO", name: "São Paulo (Brazil)", timeZoneID: "America/Sao_Paulo")
    ]
}

struct LauncherAppItem: Identifiable, Codable, Equatable {
    let id: String
    var name: String
    var appPath: String
    var sfSymbol: String

    static let defaults: [LauncherAppItem] = [
        LauncherAppItem(id: "finder", name: "Finder", appPath: "/System/Library/CoreServices/Finder.app", sfSymbol: "folder.fill"),
        LauncherAppItem(id: "safari", name: "Safari", appPath: "/Applications/Safari.app", sfSymbol: "safari.fill"),
        LauncherAppItem(id: "terminal", name: "Terminal", appPath: "/System/Applications/Utilities/Terminal.app", sfSymbol: "terminal.fill"),
        LauncherAppItem(id: "notes", name: "Notes", appPath: "/System/Applications/Notes.app", sfSymbol: "note.text"),
        LauncherAppItem(id: "music", name: "Music", appPath: "/System/Applications/Music.app", sfSymbol: "music.note"),
        LauncherAppItem(id: "settings", name: "Settings", appPath: "/System/Applications/System Settings.app", sfSymbol: "gearshape.fill")
    ]
}

struct HabitItem: Identifiable, Codable, Equatable {
    let id: String
    var title: String
    var streak: Int
    var completedToday: Bool
}

enum ClockPosition: String, Codable, CaseIterable, Identifiable {
    case top = "Top"
    case center = "Center"
    case bottomLeft = "Bottom Left"
    var id: String { rawValue }
}

enum ClockStyle: String, Codable, CaseIterable, Identifiable {
    case minimal = "Minimal"
    case neonPulse = "Neon"
    case flipCard = "Flip"
    case analogOrbit = "Analog"
    var id: String { rawValue }
}

enum VisualizerStyle: String, Codable, CaseIterable, Identifiable {
    case neonBars = "Bars"
    case radialHalo = "Halo"
    case liquidWave = "Wave"
    case cyberMirror = "Mirror"
    case bassOrb = "Orb"
    var id: String { rawValue }
}

enum AudioSourceMode: String, Codable, CaseIterable, Identifiable {
    case systemAudio = "System Audio"
    case microphone = "Microphone"
    var id: String { rawValue }
}

enum WallpaperTint: String, Codable, CaseIterable, Identifiable {
    case none = "None"
    case cyan = "Cyan"
    case purple = "Purple"
    case rose = "Rose"
    case amber = "Amber"
    case emerald = "Emerald"
    var id: String { rawValue }
}

enum ScheduleMode: String, Codable, CaseIterable, Identifiable {
    case off = "Off"
    case dayNight = "Day/Night"
    case shuffle = "Shuffle"
    var id: String { rawValue }
}

struct DesktopTodoItem: Identifiable, Codable, Equatable {
    let id: String
    var title: String
    var isDone: Bool
}

struct ScheduleEventItem: Identifiable, Codable, Equatable {
    let id: String
    var timeLabel: String
    var title: String
    var isDone: Bool
}

struct NowPlayingInfo: Equatable {
    var title: String = ""
    var artist: String = ""
    var sourceApp: String = ""
    var isPlaying: Bool = false
    var positionSeconds: Double = 0
    var durationSeconds: Double = 0
    var artworkURL: String = ""

    var isActive: Bool { !title.isEmpty }
}

struct WeatherInfo: Equatable {
    var temperatureC: Double = 24
    var feelsLikeC: Double = 24
    var humidity: Int = 55
    var condition: String = "Clear"
    var symbolName: String = "sun.max.fill"
    var city: String = "Detecting..."
    var isLoaded: Bool = false
}

struct StorageUptimeInfo: Equatable {
    var usedGB: Double = 0
    var totalGB: Double = 256
    var freeGB: Double = 128
    var uptimeText: String = "0h 0m"

    var usedRatio: Double {
        guard totalGB > 0 else { return 0.2 }
        return min(1.0, max(0.05, usedGB / totalGB))
    }
}

struct CuratedPack: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let badge: String
    let accentHex: String
    let sceneKey: String
    let isPro: Bool
}

struct DesktopOverlayConfig: Equatable {
    var showClock: Bool
    var clockStyle: ClockStyle
    var clockPosition: ClockPosition
    var clockSize: WidgetSize
    var use24HourClock: Bool

    var showVisualizer: Bool
    var visualizerStyle: VisualizerStyle
    var visualizerSize: WidgetSize
    var visualizerActive: Bool

    var dimAmount: Double
    var blurAmount: Double
    var tint: WallpaperTint
}

struct WallpaperItem: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let subtitle: String
    let kind: WallpaperKind
    let source: String
    let isPro: Bool
    let accentHex: String

    var resolvedVideoURL: URL? {
        switch kind {
        case .localVideo:
            return URL(fileURLWithPath: source)
        case .bundledVideo:
            if let res = Bundle.main.resourceURL?.appendingPathComponent("Wallpapers/\(source)"),
               FileManager.default.fileExists(atPath: res.path) {
                return res
            }
            return nil
        default:
            return nil
        }
    }
}

struct BuiltInWallpapers {
    static let all: [WallpaperItem] = [
        WallpaperItem(id: "scene-aurora", name: "Aurora Borealis", subtitle: "Northern lights ribbons", kind: .builtInScene, source: "aurora", isPro: false, accentHex: "#38BDF8"),
        WallpaperItem(id: "scene-matrix", name: "Digital Rain", subtitle: "Emerald code streams", kind: .builtInScene, source: "matrix", isPro: false, accentHex: "#34D399"),
        WallpaperItem(id: "scene-synthwave", name: "Cyber Horizon", subtitle: "Retro glowing 3D grid", kind: .builtInScene, source: "synthwave", isPro: false, accentHex: "#EC4899"),
        WallpaperItem(id: "scene-quantum", name: "Quantum Core", subtitle: "Holographic energy rings", kind: .builtInScene, source: "quantum", isPro: false, accentHex: "#22D3EE"),
        WallpaperItem(id: "scene-jelly", name: "Bioluminescent", subtitle: "Deep-sea neon ribbons", kind: .builtInScene, source: "jelly", isPro: false, accentHex: "#2DD4BF"),
        WallpaperItem(id: "scene-blackhole", name: "Gargantua", subtitle: "Accretion disk vortex", kind: .builtInScene, source: "blackhole", isPro: false, accentHex: "#F97316")
    ]

    static let curatedPacks: [CuratedPack] = [
        CuratedPack(id: "pack-cyber", title: "Cyberpunk 2099", subtitle: "Cyber Horizon + Digital Rain", badge: "Futuristic", accentHex: "#EC4899", sceneKey: "synthwave", isPro: false),
        CuratedPack(id: "pack-quantum", title: "Quantum Pulse", subtitle: "Quantum Core + Aurora Borealis", badge: "60 FPS", accentHex: "#22D3EE", sceneKey: "quantum", isPro: false),
        CuratedPack(id: "pack-oceanic", title: "Deep Abyssal", subtitle: "Bioluminescent Neon Ribbons", badge: "Calm", accentHex: "#06B6D4", sceneKey: "jelly", isPro: false)
    ]
}
