import AppKit
import CoreGraphics
import Foundation
import IOKit.ps
import Observation
import ServiceManagement

@MainActor
@Observable
final class WallpaperManager {
    static let shared = WallpaperManager()

    var library: [WallpaperItem] = BuiltInWallpapers.all
    var selectedWallpaperID: String = BuiltInWallpapers.all[0].id
    var perDisplayWallpapers: [Int: String] = [:]
    var editingDisplayIndex: Int = -1

    var isUserPaused: Bool = false
    var autoPausedReason: String? = nil

    // Unchecked by default
    var pauseOnBattery: Bool = false {
        didSet { UserDefaults.standard.set(pauseOnBattery, forKey: "walurax_pause_battery"); evaluateAutoPause() }
    }
    var pauseOnFullscreenApp: Bool = true {
        didSet { UserDefaults.standard.set(pauseOnFullscreenApp, forKey: "walurax_pause_fullscreen"); evaluateAutoPause() }
    }
    var launchAtLogin: Bool = false {
        didSet { setLaunchAtLogin(launchAtLogin) }
    }

    // Pro Clocks + 5 Sizes (S..2XL)
    var showClockOverlay: Bool = false {
        didSet { UserDefaults.standard.set(showClockOverlay, forKey: "walurax_show_clock"); syncOverlaysOnly() }
    }
    var clockStyle: ClockStyle = .neonPulse {
        didSet { UserDefaults.standard.set(clockStyle.rawValue, forKey: "walurax_clock_style"); syncOverlaysOnly() }
    }
    var clockPosition: ClockPosition = .top {
        didSet { UserDefaults.standard.set(clockPosition.rawValue, forKey: "walurax_clock_pos"); syncOverlaysOnly() }
    }
    var clockSize: WidgetSize = .medium {
        didSet { UserDefaults.standard.set(clockSize.rawValue, forKey: "walurax_clock_size"); syncOverlaysOnly() }
    }
    var use24HourClock: Bool = true {
        didSet { UserDefaults.standard.set(use24HourClock, forKey: "walurax_clock_24h"); syncOverlaysOnly() }
    }

    // Pro Real-FFT Audio Visualizer
    var showVisualizer: Bool = false {
        didSet { UserDefaults.standard.set(showVisualizer, forKey: "walurax_visualizer"); syncAudioCaptureState(); syncOverlaysOnly() }
    }
    var visualizerStyle: VisualizerStyle = .neonBars {
        didSet { UserDefaults.standard.set(visualizerStyle.rawValue, forKey: "walurax_visualizer_style"); syncOverlaysOnly() }
    }
    var visualizerSize: WidgetSize = .medium {
        didSet { UserDefaults.standard.set(visualizerSize.rawValue, forKey: "walurax_visualizer_size"); syncOverlaysOnly() }
    }
    var audioSourceMode: AudioSourceMode = .systemAudio {
        didSet { UserDefaults.standard.set(audioSourceMode.rawValue, forKey: "walurax_audio_source"); syncAudioCaptureState() }
    }

    // Free-Drag Lock/Unlock + Unified Per-Widget Settings
    var widgetsLocked: Bool = false {
        didSet {
            UserDefaults.standard.set(widgetsLocked, forKey: "walurax_widgets_locked")
            for win in widgetWindows.values { win.refreshBehaviorAndSize() }
        }
    }
    var widgetSettings: [WidgetKind: WidgetSetting] = [:]

    // Live Widget Data & Per-Widget Customizations
    var nowPlaying: NowPlayingInfo = NowPlayingInfo()

    var weather: WeatherInfo = WeatherInfo()
    var useFahrenheit: Bool = false {
        didSet { UserDefaults.standard.set(useFahrenheit, forKey: "walurax_weather_f") }
    }
    var customWeatherCity: String = "" {
        didSet { UserDefaults.standard.set(customWeatherCity, forKey: "walurax_weather_city") }
    }

    var focusDurationMinutes: Int = 25 {
        didSet {
            UserDefaults.standard.set(focusDurationMinutes, forKey: "walurax_focus_mins")
            if !focusIsRunning { focusRemainingSeconds = focusDurationMinutes * 60 }
        }
    }
    var focusLabel: String = "Deep Focus" {
        didSet { UserDefaults.standard.set(focusLabel, forKey: "walurax_focus_label") }
    }
    var focusRemainingSeconds: Int = 1500
    var focusIsRunning: Bool = false

    var todos: [DesktopTodoItem] = [
        DesktopTodoItem(id: "t1", title: "Ship Walurax v1.0", isDone: false),
        DesktopTodoItem(id: "t2", title: "Record launch demo", isDone: false)
    ]

    var scheduleEvents: [ScheduleEventItem] = [
        ScheduleEventItem(id: "e1", timeLabel: "10:00 AM", title: "Deep Work Block", isDone: false),
        ScheduleEventItem(id: "e2", timeLabel: "02:30 PM", title: "Design Review", isDone: false)
    ]

    var habits: [HabitItem] = [
        HabitItem(id: "h1", title: "Code 2 Hours", streak: 5, completedToday: false),
        HabitItem(id: "h2", title: "Workout", streak: 3, completedToday: false),
        HabitItem(id: "h3", title: "Read 20 Pages", streak: 7, completedToday: false)
    ]

    var countdownTitle: String = "Launch Day" {
        didSet { UserDefaults.standard.set(countdownTitle, forKey: "walurax_countdown_title") }
    }
    var countdownDate: Date = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date() {
        didSet { UserDefaults.standard.set(countdownDate.timeIntervalSince1970, forKey: "walurax_countdown_date") }
    }

    var worldCities: [WorldCity] = [
        WorldCity.catalog[0], // IND
        WorldCity.catalog[1], // NYC
        WorldCity.catalog[3]  // LDN
    ]

    var launcherApps: [LauncherAppItem] = LauncherAppItem.defaults

    var vitalsShowCPU: Bool = true { didSet { UserDefaults.standard.set(vitalsShowCPU, forKey: "walurax_v_cpu") } }
    var vitalsShowRAM: Bool = true { didSet { UserDefaults.standard.set(vitalsShowRAM, forKey: "walurax_v_ram") } }
    var vitalsShowBattery: Bool = true { didSet { UserDefaults.standard.set(vitalsShowBattery, forKey: "walurax_v_bat") } }

    var stickyNoteTitle: String = "Sticky Note" {
        didSet { UserDefaults.standard.set(stickyNoteTitle, forKey: "walurax_sticky_title") }
    }
    var stickyNoteText: String = "Ideas:\n• Record 15s desk setup reel\n• Launch on r/macapps" {
        didSet { UserDefaults.standard.set(stickyNoteText, forKey: "walurax_sticky_note"); widgetWindows[.notes]?.refreshSize() }
    }

    var mantraText: String = "Ship something great today." {
        didSet { UserDefaults.standard.set(mantraText, forKey: "walurax_widget_mantra_text"); widgetWindows[.mantra]?.refreshSize() }
    }

    var systemMetrics: LiveSystemMetrics = LiveSystemMetrics(cpuPercent: 4, batteryPercent: 100, isCharging: false, hasBattery: true, usedMemoryGB: 4.2, totalMemoryGB: 8, memoryRatio: 0.5)
    var storageInfo: StorageUptimeInfo = StorageUptimeInfo()
    var networkSpeed: LiveNetworkSpeed = LiveNetworkSpeed(downBytesPerSec: 0, upBytesPerSec: 0)

    // Pro Filters & Scheduler
    var dimAmount: Double = 0.0 { didSet { UserDefaults.standard.set(dimAmount, forKey: "walurax_dim"); syncOverlaysOnly() } }
    var blurAmount: Double = 0.0 { didSet { UserDefaults.standard.set(blurAmount, forKey: "walurax_blur"); syncOverlaysOnly() } }
    var wallpaperTint: WallpaperTint = .none { didSet { UserDefaults.standard.set(wallpaperTint.rawValue, forKey: "walurax_tint"); syncOverlaysOnly() } }

    var scheduleMode: ScheduleMode = .off { didSet { UserDefaults.standard.set(scheduleMode.rawValue, forKey: "walurax_schedule_mode"); evaluateSchedule(forceShuffle: false) } }
    var dayWallpaperID: String = "scene-aurora" { didSet { UserDefaults.standard.set(dayWallpaperID, forKey: "walurax_day_id"); if scheduleMode == .dayNight { evaluateSchedule(forceShuffle: false) } } }
    var nightWallpaperID: String = "scene-synthwave" { didSet { UserDefaults.standard.set(nightWallpaperID, forKey: "walurax_night_id"); if scheduleMode == .dayNight { evaluateSchedule(forceShuffle: false) } } }
    var shuffleMinutes: Int = 15 { didSet { UserDefaults.standard.set(shuffleMinutes, forKey: "walurax_shuffle_mins"); lastShuffleDate = Date() } }

    var spanAllDisplays: Bool = false { didSet { UserDefaults.standard.set(spanAllDisplays, forKey: "walurax_all_displays"); rebuildWindows() } }
    var installedPackIDs: Set<String> = []

    // Pro Standby Mode & Lock Screen Frame Sync
    var standbyIdleMinutes: Int = 0 {
        didSet { UserDefaults.standard.set(standbyIdleMinutes, forKey: "walurax_standby_idle") }
    }
    var isStandbyActive: Bool = false
    var autoSyncLockScreen: Bool = false {
        didSet {
            UserDefaults.standard.set(autoSyncLockScreen, forKey: "walurax_auto_locksync")
            if autoSyncLockScreen {
                syncCurrentWallpaperToLockScreen()
            }
        }
    }
    var lockSyncStatus: String = ""

    var playbackSpeed: Double = 1.0 {
        didSet { UserDefaults.standard.set(playbackSpeed, forKey: "walurax_speed"); for w in windows.values { w.setPlaybackSpeed(Float(playbackSpeed)) } }
    }
    var volume: Double = 0.0 {
        didSet { UserDefaults.standard.set(volume, forKey: "walurax_volume"); for w in windows.values { w.setVolume(Float(volume)) } }
    }

    var isEffectivelyPaused: Bool { isUserPaused || autoPausedReason != nil }
    var currentWallpaper: WallpaperItem { library.first(where: { $0.id == activeWallpaperIDForEditingDisplay }) ?? BuiltInWallpapers.all[0] }
    var activeWallpaperIDForEditingDisplay: String {
        if editingDisplayIndex >= 0, let custom = perDisplayWallpapers[editingDisplayIndex] { return custom }
        return selectedWallpaperID
    }
    var connectedDisplayCount: Int { NSScreen.screens.count }

    private var windows: [String: DesktopWallpaperWindow] = [:]
    private var widgetWindows: [WidgetKind: FloatingWidgetWindow] = [:]
    private var standbyWindows: [StandbyModeWindow] = []
    private var monitorTimer: Timer?
    private var telemetryTimer: Timer?
    private var focusTimer: Timer?
    private var weatherTimer: Timer?
    private var lastShuffleDate: Date = Date()
    private var lastArtworkLookupKey: String = ""
    private var cachedFallbackArtworkURL: String = ""

    private let customItemsKey = "walurax_custom_items_v1"
    private let todosKey = "walurax_todos_v1"
    private let scheduleEventsKey = "walurax_schedule_events_v1"
    private let habitsKey = "walurax_habits_v1"
    private let worldCitiesKey = "walurax_world_cities_v1"
    private let launcherAppsKey = "walurax_launcher_apps_v1"
    private let widgetSettingsKey = "walurax_widget_settings_v3"

    private init() {
        loadState()
        setupObservers()
    }

    func start() {
        rebuildWindows()
        evaluateAutoPause()
        evaluateSchedule(forceShuffle: false)
        syncAllWidgetWindows()

        monitorTimer?.invalidate()
        monitorTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.evaluateAutoPause()
                self?.evaluateSchedule(forceShuffle: false)
                self?.evaluateStandbyIdleTrigger()
                if let self, self.setting(for: .storage).enabled {
                    self.storageInfo = SystemTelemetrySampler.shared.sampleStorageAndUptime()
                }
            }
        }

        telemetryTimer?.invalidate()
        telemetryTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.setting(for: .system).enabled {
                    self.systemMetrics = SystemTelemetrySampler.shared.sampleSystem()
                }
                if self.setting(for: .network).enabled {
                    self.networkSpeed = SystemTelemetrySampler.shared.sampleNetwork()
                }
                if self.setting(for: .nowPlaying).enabled {
                    self.refreshNowPlayingUniversal()
                }
            }
        }

        weatherTimer?.invalidate()
        weatherTimer = Timer.scheduledTimer(withTimeInterval: 900.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.setting(for: .weather).enabled { self.refreshWeather() }
            }
        }

        if setting(for: .weather).enabled { refreshWeather() }
        if setting(for: .nowPlaying).enabled { refreshNowPlayingUniversal() }
        if setting(for: .storage).enabled { storageInfo = SystemTelemetrySampler.shared.sampleStorageAndUptime() }
        syncAudioCaptureState()
    }

    // MARK: - Unified Per-Widget Settings
    func setting(for kind: WidgetKind) -> WidgetSetting { widgetSettings[kind] ?? WidgetSetting() }

    func setWidgetEnabled(_ kind: WidgetKind, _ enabled: Bool) {
        var s = setting(for: kind)
        s.enabled = enabled
        widgetSettings[kind] = s
        saveWidgetSettings()
        if enabled {
            if kind == .weather { refreshWeather() }
            if kind == .nowPlaying { refreshNowPlayingUniversal() }
            if kind == .storage { storageInfo = SystemTelemetrySampler.shared.sampleStorageAndUptime() }
        }
        syncAllWidgetWindows()
    }

    func setWidgetSize(_ kind: WidgetKind, _ size: WidgetSize) {
        var s = setting(for: kind); s.size = size; widgetSettings[kind] = s; saveWidgetSettings()
        DispatchQueue.main.async { [weak self] in self?.widgetWindows[kind]?.refreshSize() }
    }

    func setWidgetTheme(_ kind: WidgetKind, _ theme: WidgetTheme) {
        var s = setting(for: kind); s.theme = theme; widgetSettings[kind] = s; saveWidgetSettings()
    }

    func setWidgetOpacity(_ kind: WidgetKind, _ opacity: Double) {
        var s = setting(for: kind); s.opacity = opacity; widgetSettings[kind] = s; saveWidgetSettings()
    }

    func saveWidgetPosition(kind: WidgetKind, origin: CGPoint) {
        var s = setting(for: kind); s.posX = Double(origin.x); s.posY = Double(origin.y); widgetSettings[kind] = s; saveWidgetSettings()
    }

    func resetWidgetPositions() {
        for kind in WidgetKind.allCases {
            var s = setting(for: kind); s.posX = nil; s.posY = nil; widgetSettings[kind] = s
        }
        saveWidgetSettings()
        for win in widgetWindows.values { win.orderOut(nil); win.close() }
        widgetWindows.removeAll()
        syncAllWidgetWindows()
    }

    func syncAllWidgetWindows() {
        guard let primary = NSScreen.screens.first else { return }
        let vis = primary.visibleFrame

        var autoSlot = 0
        for kind in WidgetKind.allCases {
            let s = setting(for: kind)
            if s.enabled {
                if let existing = widgetWindows[kind] {
                    existing.refreshBehaviorAndSize()
                    existing.orderFront(nil)
                } else {
                    let origin: CGPoint
                    if let px = s.posX, let py = s.posY {
                        origin = CGPoint(x: px, y: py)
                    } else {
                        let col = autoSlot / 4
                        let row = autoSlot % 4
                        let x = max(vis.minX + 24, vis.maxX - 320 - CGFloat(col) * 305)
                        let y = max(vis.minY + 40, vis.maxY - 190 - CGFloat(row) * 168)
                        origin = CGPoint(x: x, y: y)
                    }
                    let win = FloatingWidgetWindow(kind: kind, initialOrigin: origin, manager: self)
                    win.orderFront(nil)
                    widgetWindows[kind] = win
                }
                autoSlot += 1
            } else if let existing = widgetWindows[kind] {
                existing.orderOut(nil); existing.close(); widgetWindows.removeValue(forKey: kind)
            }
        }
    }

    private func saveWidgetSettings() {
        var rawDict: [String: WidgetSetting] = [:]
        for (k, v) in widgetSettings { rawDict[k.rawValue] = v }
        if let data = try? JSONEncoder().encode(rawDict) { UserDefaults.standard.set(data, forKey: widgetSettingsKey) }
    }

    // MARK: - Audio Capture & Universal Media
    func syncAudioCaptureState() {
        if showVisualizer { AudioSpectrumEngine.shared.start(mode: audioSourceMode) }
        else { AudioSpectrumEngine.shared.stop() }
    }

    func mediaPlayPause() {
        LiveDataProviders.sendMediaCommand("playpause", preferredApp: nowPlaying.sourceApp)
        nowPlaying.isPlaying.toggle()
    }
    func mediaNext() { LiveDataProviders.sendMediaCommand("next track", preferredApp: nowPlaying.sourceApp) }
    func mediaPrevious() { LiveDataProviders.sendMediaCommand("previous track", preferredApp: nowPlaying.sourceApp) }
    func seekMedia(to seconds: Double) {
        nowPlaying.positionSeconds = seconds
        LiveDataProviders.seekMedia(to: seconds, preferredApp: nowPlaying.sourceApp)
    }
    func refreshNowPlayingUniversal() {
        if var fetched = LiveDataProviders.fetchUniversalNowPlaying() {
            let lookupKey = "\(fetched.title)|\(fetched.artist)"
            if fetched.artworkURL.isEmpty {
                if lookupKey == lastArtworkLookupKey && !cachedFallbackArtworkURL.isEmpty {
                    fetched.artworkURL = cachedFallbackArtworkURL
                } else if lookupKey != lastArtworkLookupKey {
                    lastArtworkLookupKey = lookupKey
                    cachedFallbackArtworkURL = ""
                    let t = fetched.title, a = fetched.artist
                    Task {
                        if let resolved = await LiveDataProviders.fetchFallbackArtworkURL(title: t, artist: a) {
                            self.cachedFallbackArtworkURL = resolved
                            if self.nowPlaying.title == t && self.nowPlaying.artworkURL.isEmpty {
                                self.nowPlaying.artworkURL = resolved
                            }
                        }
                    }
                }
            }
            nowPlaying = fetched
            widgetWindows[.nowPlaying]?.refreshSize()
        }
    }

    // MARK: - World Clock Cities
    func addWorldCity(_ city: WorldCity) {
        guard !worldCities.contains(where: { $0.id == city.id }) else { return }
        worldCities.append(city)
        saveWorldCities()
        widgetWindows[.worldClock]?.refreshSize()
    }
    func removeWorldCity(id: String) {
        worldCities.removeAll { $0.id == id }
        saveWorldCities()
        widgetWindows[.worldClock]?.refreshSize()
    }
    private func saveWorldCities() {
        if let data = try? JSONEncoder().encode(worldCities) { UserDefaults.standard.set(data, forKey: worldCitiesKey) }
    }

    // MARK: - Custom Quick App Launcher
    func pickAndAddLauncherApp() {
        let panel = NSOpenPanel()
        panel.title = "Choose a Mac App to Pin"
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url {
            let name = url.deletingPathExtension().lastPathComponent
            let item = LauncherAppItem(id: UUID().uuidString, name: name, appPath: url.path, sfSymbol: "app.fill")
            launcherApps.append(item)
            saveLauncherApps()
            widgetWindows[.launcher]?.refreshSize()
        }
    }
    func removeLauncherApp(id: String) {
        launcherApps.removeAll { $0.id == id }
        saveLauncherApps()
        widgetWindows[.launcher]?.refreshSize()
    }
    private func saveLauncherApps() {
        if let data = try? JSONEncoder().encode(launcherApps) { UserDefaults.standard.set(data, forKey: launcherAppsKey) }
    }

    // MARK: - Habits
    func addHabit(title: String) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        habits.append(HabitItem(id: UUID().uuidString, title: clean, streak: 0, completedToday: false))
        saveHabits()
        widgetWindows[.habits]?.refreshSize()
    }
    func toggleHabit(id: String) {
        if let idx = habits.firstIndex(where: { $0.id == id }) {
            habits[idx].completedToday.toggle()
            habits[idx].streak += habits[idx].completedToday ? 1 : -1
            if habits[idx].streak < 0 { habits[idx].streak = 0 }
            saveHabits()
        }
    }
    func removeHabit(id: String) {
        habits.removeAll { $0.id == id }
        saveHabits()
        widgetWindows[.habits]?.refreshSize()
    }
    private func saveHabits() {
        if let data = try? JSONEncoder().encode(habits) { UserDefaults.standard.set(data, forKey: habitsKey) }
    }

    // MARK: - Todos & Schedule Events
    func addTodo(title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        todos.insert(DesktopTodoItem(id: UUID().uuidString, title: trimmed, isDone: false), at: 0)
        saveTodos()
        widgetWindows[.todo]?.refreshSize()
    }
    func toggleTodo(id: String) {
        if let idx = todos.firstIndex(where: { $0.id == id }) { todos[idx].isDone.toggle(); saveTodos() }
    }
    func removeTodo(id: String) {
        todos.removeAll { $0.id == id }; saveTodos(); widgetWindows[.todo]?.refreshSize()
    }
    private func saveTodos() {
        if let data = try? JSONEncoder().encode(todos) { UserDefaults.standard.set(data, forKey: todosKey) }
    }

    func addScheduleEvent(timeLabel: String, title: String) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTime = timeLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else { return }
        scheduleEvents.append(ScheduleEventItem(id: UUID().uuidString, timeLabel: cleanTime.isEmpty ? "Anytime" : cleanTime, title: cleanTitle, isDone: false))
        saveScheduleEvents()
        widgetWindows[.schedule]?.refreshSize()
    }
    func toggleScheduleEvent(id: String) {
        if let idx = scheduleEvents.firstIndex(where: { $0.id == id }) { scheduleEvents[idx].isDone.toggle(); saveScheduleEvents() }
    }
    func removeScheduleEvent(id: String) {
        scheduleEvents.removeAll { $0.id == id }; saveScheduleEvents(); widgetWindows[.schedule]?.refreshSize()
    }
    private func saveScheduleEvents() {
        if let data = try? JSONEncoder().encode(scheduleEvents) { UserDefaults.standard.set(data, forKey: scheduleEventsKey) }
    }

    // MARK: - Focus & Regional Weather
    func toggleFocusTimer() {
        focusIsRunning.toggle()
        if focusIsRunning {
            if focusRemainingSeconds <= 0 { focusRemainingSeconds = focusDurationMinutes * 60 }
            focusTimer?.invalidate()
            focusTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    guard let self, self.focusIsRunning else { return }
                    if self.focusRemainingSeconds > 0 { self.focusRemainingSeconds -= 1 }
                    else { self.focusIsRunning = false; self.focusTimer?.invalidate(); NSSound.beep() }
                }
            }
        } else {
            focusTimer?.invalidate()
        }
    }
    func resetFocusTimer() { focusIsRunning = false; focusTimer?.invalidate(); focusRemainingSeconds = focusDurationMinutes * 60 }
    func addFiveMinutesFocus() { focusRemainingSeconds = min(7200, focusRemainingSeconds + 300) }
    func refreshWeather() {
        let city = customWeatherCity
        Task { self.weather = await LiveDataProviders.fetchRegionalWeather(customCity: city) }
    }

    // MARK: - Wallpapers
    func select(_ item: WallpaperItem) {
        if editingDisplayIndex >= 0 {
            perDisplayWallpapers[editingDisplayIndex] = item.id; spanAllDisplays = true
        } else {
            selectedWallpaperID = item.id; perDisplayWallpapers.removeAll()
            UserDefaults.standard.set(item.id, forKey: "walurax_selected_id")
        }
        syncWindows()
        if autoSyncLockScreen {
            Task {
                try? await Task.sleep(for: .milliseconds(900))
                self.syncCurrentWallpaperToLockScreen()
            }
        }
    }

    // MARK: - Ambient Standby Mode & Lock Screen Frame Sync
    func launchStandbyMode() {
        guard !isStandbyActive else { return }
        dismissStandbyMode()
        isStandbyActive = true

        let item = currentWallpaper
        var created: [StandbyModeWindow] = []
        for (idx, screen) in NSScreen.screens.enumerated() {
            let win = StandbyModeWindow(
                screen: screen,
                item: item,
                manager: self,
                isPrimary: idx == 0,
                onDismiss: { [weak self] in
                    self?.dismissStandbyMode()
                }
            )
            win.makeKeyAndOrderFront(nil)
            created.append(win)
        }
        standbyWindows = created
        NSApp.activate(ignoringOtherApps: true)
    }

    func dismissStandbyMode() {
        for win in standbyWindows {
            win.cleanup()
            win.orderOut(nil)
            win.close()
        }
        standbyWindows.removeAll()
        isStandbyActive = false
    }

    func evaluateStandbyIdleTrigger() {
        guard standbyIdleMinutes > 0, !isStandbyActive else { return }
        // Don't interrupt fullscreen video/games
        if Self.isAnyAppCoveringPrimaryScreen() { return }
        let idleMouse = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .mouseMoved)
        let idleKey = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
        let idleClick = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .leftMouseDown)
        let idleSeconds = min(idleMouse, min(idleKey, idleClick))
        if idleSeconds >= Double(standbyIdleMinutes * 60) {
            launchStandbyMode()
        }
    }

    func syncCurrentWallpaperToLockScreen() {
        let item = currentWallpaper
        let primaryWebView = windows.values.first?.activeWebView
        lockSyncStatus = "Capturing frame..."
        Task {
            let msg = await LockScreenSync.syncWallpaper(item: item, webView: primaryWebView)
            self.lockSyncStatus = msg
        }
    }
    func applyCuratedPack(_ pack: CuratedPack) {
        installedPackIDs.insert(pack.id)
        if let match = library.first(where: { $0.source == pack.sceneKey }) { select(match) }
    }
    func togglePlayPause() { isUserPaused.toggle(); applyPauseState() }

    func importVideoFile() {
        let panel = NSOpenPanel()
        panel.title = "Choose a Live Wallpaper Video"
        panel.allowedContentTypes = [.mpeg4Movie, .quickTimeMovie, .movie]
        panel.allowsMultipleSelection = false; panel.canChooseDirectories = false
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url {
            let newItem = WallpaperItem(id: "video-\(UUID().uuidString)", name: url.deletingPathExtension().lastPathComponent, subtitle: "Local Video • \(url.pathExtension.uppercased())", kind: .localVideo, source: url.path, isPro: false, accentHex: "#F59E0B")
            library.insert(newItem, at: 0); saveCustomItems(); select(newItem)
        }
    }
    func addWebWallpaper(name: String, urlString: String) -> Bool {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), url.scheme == "https" || url.scheme == "http" else { return false }
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let item = WallpaperItem(id: "web-\(UUID().uuidString)", name: cleanName.isEmpty ? (url.host ?? "Web Wallpaper") : cleanName, subtitle: "Interactive Web Scene", kind: .webURL, source: trimmed, isPro: false, accentHex: "#EC4899")
        library.insert(item, at: 0); saveCustomItems(); select(item); return true
    }
    func removeCustomItem(_ item: WallpaperItem) {
        guard item.kind != .builtInScene else { return }
        library.removeAll { $0.id == item.id }; saveCustomItems()
        if selectedWallpaperID == item.id { selectedWallpaperID = BuiltInWallpapers.all[0].id; syncWindows() }
    }
    func evaluateSchedule(forceShuffle: Bool) {
        switch scheduleMode {
        case .off: return
        case .dayNight:
            let hour = Calendar.autoupdatingCurrent.component(.hour, from: Date())
            let targetID = (hour >= 6 && hour < 18) ? dayWallpaperID : nightWallpaperID
            if selectedWallpaperID != targetID, library.contains(where: { $0.id == targetID }) { selectedWallpaperID = targetID; syncWindows() }
        case .shuffle:
            let interval = TimeInterval(max(1, shuffleMinutes) * 60)
            if forceShuffle || Date().timeIntervalSince(lastShuffleDate) >= interval {
                lastShuffleDate = Date()
                if let pick = library.filter({ $0.id != selectedWallpaperID }).randomElement() { selectedWallpaperID = pick.id; syncWindows() }
            }
        }
    }

    // MARK: - Windows & System Observers
    private func screenKey(for screen: NSScreen) -> String {
        if let num = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber { return num.stringValue }
        return "\(screen.frame.origin.x)-\(screen.frame.origin.y)"
    }
    func rebuildWindows() {
        let screens = NSScreen.screens
        let targetScreens: [NSScreen] = spanAllDisplays ? screens : (screens.first.map { [$0] } ?? [])
        let targetKeys = Set(targetScreens.map { screenKey(for: $0) })
        for (key, window) in windows where !targetKeys.contains(key) { window.orderOut(nil); window.close(); windows.removeValue(forKey: key) }
        for screen in targetScreens {
            let key = screenKey(for: screen)
            if let existing = windows[key] { existing.updateFrame(for: screen) }
            else { let win = DesktopWallpaperWindow(screen: screen); win.orderBack(nil); windows[key] = win }
        }
        syncWindows(); syncAllWidgetWindows()
    }
    private func currentOverlayConfig() -> DesktopOverlayConfig {
        return DesktopOverlayConfig(
            showClock: showClockOverlay, clockStyle: clockStyle, clockPosition: clockPosition, clockSize: clockSize, use24HourClock: use24HourClock,
            showVisualizer: showVisualizer, visualizerStyle: visualizerStyle, visualizerSize: visualizerSize, visualizerActive: AudioSpectrumEngine.shared.isCapturing,
            dimAmount: dimAmount, blurAmount: blurAmount, tint: wallpaperTint
        )
    }
    private func syncOverlaysOnly() {
        let overlay = currentOverlayConfig()
        for window in windows.values { window.updateOverlay(overlay) }
    }
    private func syncWindows() {
        let overlay = currentOverlayConfig()
        for (idx, screen) in NSScreen.screens.enumerated() {
            let key = screenKey(for: screen)
            guard let window = windows[key] else { continue }
            let itemID = perDisplayWallpapers[idx] ?? selectedWallpaperID
            let item = library.first(where: { $0.id == itemID }) ?? BuiltInWallpapers.all[0]
            window.apply(item: item, overlay: overlay, paused: isEffectivelyPaused, speed: Float(playbackSpeed), volume: Float(volume))
            window.orderBack(nil)
        }
    }
    private func applyPauseState() { for window in windows.values { window.setPaused(isEffectivelyPaused) } }

    private func evaluateAutoPause() {
        if ProcessInfo.processInfo.isLowPowerModeEnabled { autoPausedReason = "Low Power Mode" }
        else if pauseOnBattery && Self.isRunningOnBattery() { autoPausedReason = "On Battery" }
        else if pauseOnFullscreenApp && Self.isAnyAppCoveringPrimaryScreen() { autoPausedReason = "Fullscreen App" }
        else { autoPausedReason = nil }
        applyPauseState()
    }
    private static func isRunningOnBattery() -> Bool {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef] else { return false }
        for source in sources {
            if let info = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any],
               let state = info[kIOPSPowerSourceStateKey as String] as? String,
               state == kIOPSBatteryPowerValue as String { return true }
        }
        return false
    }
    private static func isAnyAppCoveringPrimaryScreen() -> Bool {
        guard let mainScreen = NSScreen.main ?? NSScreen.screens.first else { return false }
        let screenArea = mainScreen.frame.width * mainScreen.frame.height
        guard screenArea > 0 else { return false }
        guard let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return false }
        let ownPID = ProcessInfo.processInfo.processIdentifier
        for info in windowList {
            guard let layer = info[kCGWindowLayer as String] as? Int, layer == 0,
                  let pid = info[kCGWindowOwnerPID as String] as? pid_t, pid != ownPID,
                  let owner = info[kCGWindowOwnerName as String] as? String,
                  owner != "Finder" && owner != "Window Server" && owner != "Dock",
                  let boundsDict = info[kCGWindowBounds as String] as? [String: Any],
                  let bounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else { continue }
            if (info[kCGWindowAlpha as String] as? Double ?? 1.0) < 0.5 { continue }
            if (bounds.width * bounds.height) / screenArea >= 0.90 { return true }
        }
        return false
    }
    private func setLaunchAtLogin(_ enabled: Bool) {
        if #available(macOS 13.0, *) {
            do { if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } } catch {}
        }
    }

    private func setupObservers() {
        let nc = NotificationCenter.default
        let ws = NSWorkspace.shared.notificationCenter
        let dnc = DistributedNotificationCenter.default()

        dnc.addObserver(forName: Notification.Name("com.spotify.client.PlaybackStateChanged"), object: nil, queue: .main) { [weak self] note in
            let parsed = LiveDataProviders.parseNotification(note)
            Task { @MainActor in if let parsed { self?.nowPlaying = parsed } }
        }
        dnc.addObserver(forName: Notification.Name("com.apple.Music.playerInfo"), object: nil, queue: .main) { [weak self] note in
            let parsed = LiveDataProviders.parseNotification(note)
            Task { @MainActor in if let parsed { self?.nowPlaying = parsed } }
        }
        nc.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.rebuildWindows() } }
        nc.addObserver(forName: Notification.Name.NSProcessInfoPowerStateDidChange, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.evaluateAutoPause() } }
        ws.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.evaluateAutoPause() } }
        ws.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.autoPausedReason = "Display Asleep"; self?.applyPauseState() } }
        ws.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.evaluateAutoPause() } }
    }

    private func loadSize(_ key: String) -> WidgetSize {
        if let raw = UserDefaults.standard.string(forKey: key), let sz = WidgetSize(rawValue: raw) { return sz }
        return .medium
    }

    private func loadState() {
        let d = UserDefaults.standard
        pauseOnBattery = d.object(forKey: "walurax_pause_battery") != nil ? d.bool(forKey: "walurax_pause_battery") : false
        if d.object(forKey: "walurax_pause_fullscreen") != nil { pauseOnFullscreenApp = d.bool(forKey: "walurax_pause_fullscreen") }
        if #available(macOS 13.0, *) { launchAtLogin = SMAppService.mainApp.status == .enabled }

        showClockOverlay = d.bool(forKey: "walurax_show_clock")
        if let raw = d.string(forKey: "walurax_clock_style"), let v = ClockStyle(rawValue: raw) { clockStyle = v }
        if let raw = d.string(forKey: "walurax_clock_pos"), let v = ClockPosition(rawValue: raw) { clockPosition = v }
        clockSize = loadSize("walurax_clock_size")
        if d.object(forKey: "walurax_clock_24h") != nil { use24HourClock = d.bool(forKey: "walurax_clock_24h") }

        showVisualizer = d.bool(forKey: "walurax_visualizer")
        if let raw = d.string(forKey: "walurax_visualizer_style"), let v = VisualizerStyle(rawValue: raw) { visualizerStyle = v }
        visualizerSize = loadSize("walurax_visualizer_size")
        if let raw = d.string(forKey: "walurax_audio_source"), let v = AudioSourceMode(rawValue: raw) { audioSourceMode = v }

        widgetsLocked = d.bool(forKey: "walurax_widgets_locked")
        useFahrenheit = d.bool(forKey: "walurax_weather_f")
        if let c = d.string(forKey: "walurax_weather_city") { customWeatherCity = c }
        if d.object(forKey: "walurax_focus_mins") != nil { focusDurationMinutes = max(1, d.integer(forKey: "walurax_focus_mins")); focusRemainingSeconds = focusDurationMinutes * 60 }
        if let fl = d.string(forKey: "walurax_focus_label") { focusLabel = fl }
        if let ct = d.string(forKey: "walurax_countdown_title") { countdownTitle = ct }
        if d.object(forKey: "walurax_countdown_date") != nil { countdownDate = Date(timeIntervalSince1970: d.double(forKey: "walurax_countdown_date")) }
        if d.object(forKey: "walurax_v_cpu") != nil { vitalsShowCPU = d.bool(forKey: "walurax_v_cpu") }
        if d.object(forKey: "walurax_v_ram") != nil { vitalsShowRAM = d.bool(forKey: "walurax_v_ram") }
        if d.object(forKey: "walurax_v_bat") != nil { vitalsShowBattery = d.bool(forKey: "walurax_v_bat") }
        if let st = d.string(forKey: "walurax_sticky_title") { stickyNoteTitle = st }
        if let sn = d.string(forKey: "walurax_sticky_note") { stickyNoteText = sn }
        if let m = d.string(forKey: "walurax_widget_mantra_text") { mantraText = m }

        if let sData = d.data(forKey: widgetSettingsKey), let decoded = try? JSONDecoder().decode([String: WidgetSetting].self, from: sData) {
            for (k, v) in decoded { if let kind = WidgetKind(rawValue: k) { widgetSettings[kind] = v } }
        }
        if let tData = d.data(forKey: todosKey), let saved = try? JSONDecoder().decode([DesktopTodoItem].self, from: tData) { todos = saved }
        if let eData = d.data(forKey: scheduleEventsKey), let saved = try? JSONDecoder().decode([ScheduleEventItem].self, from: eData) { scheduleEvents = saved }
        if let hData = d.data(forKey: habitsKey), let saved = try? JSONDecoder().decode([HabitItem].self, from: hData) { habits = saved }
        if let wData = d.data(forKey: worldCitiesKey), let saved = try? JSONDecoder().decode([WorldCity].self, from: wData) { worldCities = saved }
        if let aData = d.data(forKey: launcherAppsKey), let saved = try? JSONDecoder().decode([LauncherAppItem].self, from: aData) { launcherApps = saved }

        dimAmount = d.double(forKey: "walurax_dim")
        blurAmount = d.double(forKey: "walurax_blur")
        if let raw = d.string(forKey: "walurax_tint"), let v = WallpaperTint(rawValue: raw) { wallpaperTint = v }
        if let raw = d.string(forKey: "walurax_schedule_mode"), let v = ScheduleMode(rawValue: raw) { scheduleMode = v }
        if let v = d.string(forKey: "walurax_day_id") { dayWallpaperID = v }
        if let v = d.string(forKey: "walurax_night_id") { nightWallpaperID = v }
        if d.object(forKey: "walurax_shuffle_mins") != nil { shuffleMinutes = d.integer(forKey: "walurax_shuffle_mins") }
        spanAllDisplays = d.bool(forKey: "walurax_all_displays")
        standbyIdleMinutes = d.integer(forKey: "walurax_standby_idle")
        autoSyncLockScreen = d.bool(forKey: "walurax_auto_locksync")
        if d.object(forKey: "walurax_speed") != nil { playbackSpeed = d.double(forKey: "walurax_speed") }
        volume = d.double(forKey: "walurax_volume")

        if let data = d.data(forKey: customItemsKey), let custom = try? JSONDecoder().decode([WallpaperItem].self, from: data) { library = custom + BuiltInWallpapers.all }
        if let savedID = d.string(forKey: "walurax_selected_id"), library.contains(where: { $0.id == savedID }) { selectedWallpaperID = savedID }
    }

    private func saveCustomItems() {
        let custom = library.filter { $0.kind != .builtInScene && $0.kind != .bundledVideo }
        if let data = try? JSONEncoder().encode(custom) { UserDefaults.standard.set(data, forKey: customItemsKey) }
    }
}
