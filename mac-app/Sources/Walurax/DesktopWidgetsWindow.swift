import AppKit
import SwiftUI

/// Independent floating, freely draggable, lockable desktop window for a single Pro Widget.
/// Uses direct `sendEvent` mouse tracking so dragging works 100% smoothly even with `canBecomeKey == false`.
@MainActor
final class FloatingWidgetWindow: NSWindow {
    let kind: WidgetKind
    private weak var manager: WallpaperManager?
    private let hostingView: NSHostingView<SingleDesktopWidgetView>

    private var dragStartMouse: NSPoint?
    private var dragStartOrigin: NSPoint?
    private var isDraggingWindow = false

    init(kind: WidgetKind, initialOrigin: CGPoint, manager: WallpaperManager) {
        self.kind = kind
        self.manager = manager
        let view = SingleDesktopWidgetView(kind: kind, manager: manager)
        self.hostingView = NSHostingView(rootView: view)

        let fitting = hostingView.fittingSize
        let size = NSSize(width: max(220, fitting.width), height: max(80, fitting.height))
        let rect = NSRect(origin: initialOrigin, size: size)

        super.init(
            contentRect: rect,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        self.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        self.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = false
        self.ignoresMouseEvents = false
        self.isReleasedWhenClosed = false
        self.acceptsMouseMovedEvents = true

        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor
        self.contentView = hostingView
        refreshSize()
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func sendEvent(_ event: NSEvent) {
        let unlocked = !(manager?.widgetsLocked ?? true)

        if unlocked {
            switch event.type {
            case .leftMouseDown:
                dragStartMouse = NSEvent.mouseLocation
                dragStartOrigin = frame.origin
                isDraggingWindow = false
                super.sendEvent(event)
                return

            case .leftMouseDragged:
                if let startMouse = dragStartMouse, let startOrigin = dragStartOrigin {
                    let current = NSEvent.mouseLocation
                    let dx = current.x - startMouse.x
                    let dy = current.y - startMouse.y
                    if isDraggingWindow || hypot(dx, dy) > 4.0 {
                        isDraggingWindow = true
                        setFrameOrigin(NSPoint(x: startOrigin.x + dx, y: startOrigin.y + dy))
                        return
                    }
                }
                super.sendEvent(event)
                return

            case .leftMouseUp:
                if isDraggingWindow {
                    isDraggingWindow = false
                    dragStartMouse = nil
                    dragStartOrigin = nil
                    manager?.saveWidgetPosition(kind: kind, origin: frame.origin)
                    return
                }
                dragStartMouse = nil
                dragStartOrigin = nil
                super.sendEvent(event)
                return

            default:
                break
            }
        }

        super.sendEvent(event)
    }

    func refreshBehaviorAndSize() {
        refreshSize()
    }

    func refreshSize() {
        hostingView.layoutSubtreeIfNeeded()
        let fitting = hostingView.fittingSize
        let newSize = NSSize(width: max(200, ceil(fitting.width) + 4), height: max(64, ceil(fitting.height) + 4))
        if abs(frame.width - newSize.width) > 2 || abs(frame.height - newSize.height) > 2 {
            let topY = frame.maxY
            let newOrigin = NSPoint(x: frame.origin.x, y: topY - newSize.height)
            setFrame(NSRect(origin: newOrigin, size: newSize), display: true)
        }
    }
}

struct SingleDesktopWidgetView: View {
    let kind: WidgetKind
    @Bindable var manager: WallpaperManager

    var body: some View {
        let setting = manager.setting(for: kind)
        let unlocked = !manager.widgetsLocked

        ZStack(alignment: .topTrailing) {
            widgetBody(size: setting.size, theme: setting.theme)
                .opacity(setting.opacity)

            if unlocked {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                        .font(.system(size: 8.5, weight: .bold))
                    Text("DRAG")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                    Button {
                        manager.widgetsLocked = true
                    } label: {
                        Image(systemName: "lock.open.fill")
                            .font(.system(size: 9))
                            .padding(.leading, 3)
                    }
                    .buttonStyle(.plain)
                    .help("Lock widgets in place")
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.indigo.opacity(0.92), in: Capsule())
                .shadow(color: .black.opacity(0.4), radius: 6, y: 2)
                .offset(x: -8, y: -8)
            }
        }
        .padding(10)
    }

    @ViewBuilder
    private func widgetBody(size: WidgetSize, theme: WidgetTheme) -> some View {
        switch kind {
        case .nowPlaying:
            InteractiveNowPlayingWidget(
                info: manager.nowPlaying, size: size, theme: theme,
                onPrev: { manager.mediaPrevious() },
                onPlayPause: { manager.mediaPlayPause() },
                onNext: { manager.mediaNext() },
                onSeek: { manager.seekMedia(to: $0) }
            )
        case .weather:
            InteractiveWeatherWidget(
                weather: manager.weather, useFahrenheit: manager.useFahrenheit, size: size, theme: theme,
                onToggleUnit: { manager.useFahrenheit.toggle() },
                onRefresh: { manager.refreshWeather() }
            )
        case .focus:
            InteractiveFocusWidget(
                remainingSeconds: manager.focusRemainingSeconds,
                totalSeconds: manager.focusDurationMinutes * 60,
                isRunning: manager.focusIsRunning,
                label: manager.focusLabel,
                size: size, theme: theme,
                onToggle: { manager.toggleFocusTimer() },
                onReset: { manager.resetFocusTimer() },
                onAddFive: { manager.addFiveMinutesFocus() }
            )
        case .todo:
            InteractiveTodoWidget(
                todos: manager.todos, size: size, theme: theme,
                onToggle: { manager.toggleTodo(id: $0) }
            )
        case .schedule:
            InteractiveScheduleWidget(
                events: manager.scheduleEvents, size: size, theme: theme,
                onToggle: { manager.toggleScheduleEvent(id: $0) }
            )
        case .habits:
            InteractiveHabitsWidget(
                habits: manager.habits, size: size, theme: theme,
                onToggle: { manager.toggleHabit(id: $0) }
            )
        case .countdown:
            EventCountdownWidget(
                title: manager.countdownTitle,
                targetDate: manager.countdownDate,
                size: size, theme: theme
            )
        case .launcher:
            QuickLauncherWidget(apps: manager.launcherApps, size: size, theme: theme)
        case .system:
            CompactSystemVitalsWidget(
                metrics: manager.systemMetrics,
                showCPU: manager.vitalsShowCPU,
                showRAM: manager.vitalsShowRAM,
                showBat: manager.vitalsShowBattery,
                size: size, theme: theme
            )
        case .storage:
            StorageUptimeWidget(info: manager.storageInfo, size: size, theme: theme)
        case .network:
            LiveNetworkWidget(speed: manager.networkSpeed, size: size, theme: theme)
        case .notes:
            StickyNoteWidget(title: manager.stickyNoteTitle, text: manager.stickyNoteText, size: size, theme: theme)
        case .calendar:
            MiniCalendarWidget(size: size, theme: theme)
        case .progress:
            YearDayProgressWidget(size: size, theme: theme)
        case .worldClock:
            WorldClockWidget(cities: manager.worldCities, use24Hour: manager.use24HourClock, size: size, theme: theme)
        case .mantra:
            CompactMantraWidget(text: manager.mantraText, size: size, theme: theme)
        }
    }
}

// MARK: - 7 Distinct Aesthetic Widget Themes + 5 Generous Sizes (S..2XL)
private struct ThemedWidgetCard<Content: View>: View {
    let theme: WidgetTheme
    let size: WidgetSize
    let defaultAccent: Color
    @ViewBuilder let content: () -> Content

    private var pad: CGFloat {
        switch size {
        case .small: return 11
        case .medium: return 14
        case .large: return 17
        case .xl: return 20
        case .xxl: return 24
        }
    }

    private var radius: CGFloat {
        switch theme {
        case .neonCyber, .matrix: return 14
        case .crystal: return 24
        default: return 20
        }
    }

    var body: some View {
        content()
            .padding(pad)
            .frame(width: size.cardWidth, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .background(backgroundLayer)
            .overlay(borderLayer)
            .shadow(color: shadowColor, radius: theme == .neonCyber ? 22 : 16, y: 8)
    }

    @ViewBuilder
    private var backgroundLayer: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        switch theme {
        case .obsidian:
            ZStack {
                shape.fill(.ultraThinMaterial)
                shape.fill(LinearGradient(colors: [.black.opacity(0.55), defaultAccent.opacity(0.14), .black.opacity(0.65)], startPoint: .topLeading, endPoint: .bottomTrailing))
            }
        case .neonCyber:
            shape.fill(LinearGradient(colors: [Color(red: 0.04, green: 0.02, blue: 0.14).opacity(0.86), Color(red: 0.10, green: 0.03, blue: 0.22).opacity(0.88)], startPoint: .topLeading, endPoint: .bottomTrailing))
        case .crystal:
            shape.fill(.ultraThinMaterial.opacity(0.55))
        case .sunset:
            shape.fill(LinearGradient(colors: [Color(red: 0.34, green: 0.09, blue: 0.24).opacity(0.82), Color(red: 0.52, green: 0.17, blue: 0.12).opacity(0.78)], startPoint: .topLeading, endPoint: .bottomTrailing))
        case .matrix:
            shape.fill(Color(red: 0.01, green: 0.07, blue: 0.04).opacity(0.88))
        case .snow:
            ZStack {
                shape.fill(.regularMaterial)
                shape.fill(Color.white.opacity(0.74))
            }
        case .gold:
            shape.fill(LinearGradient(colors: [Color(red: 0.08, green: 0.07, blue: 0.05).opacity(0.90), Color(red: 0.18, green: 0.14, blue: 0.06).opacity(0.86)], startPoint: .topLeading, endPoint: .bottomTrailing))
        }
    }

    @ViewBuilder
    private var borderLayer: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        switch theme {
        case .obsidian:
            shape.stroke(LinearGradient(colors: [.white.opacity(0.30), defaultAccent.opacity(0.32), .white.opacity(0.08)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
        case .neonCyber:
            shape.stroke(LinearGradient(colors: [.cyan, .pink, .purple], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.6)
        case .crystal:
            shape.stroke(.white.opacity(0.28), lineWidth: 0.8)
        case .sunset:
            shape.stroke(LinearGradient(colors: [.yellow.opacity(0.6), .pink.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.1)
        case .matrix:
            shape.stroke(.green.opacity(0.7), lineWidth: 1.2)
        case .snow:
            shape.stroke(.white.opacity(0.9), lineWidth: 1.2)
        case .gold:
            shape.stroke(LinearGradient(colors: [Color(red: 0.98, green: 0.82, blue: 0.42), Color(red: 0.72, green: 0.53, blue: 0.16)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.4)
        }
    }

    private var shadowColor: Color {
        switch theme {
        case .neonCyber: return .cyan.opacity(0.35)
        case .matrix: return .green.opacity(0.28)
        case .gold: return .orange.opacity(0.25)
        default: return .black.opacity(0.38)
        }
    }
}

private func primaryText(_ theme: WidgetTheme) -> Color {
    switch theme {
    case .snow: return Color(white: 0.10)
    case .matrix: return Color(red: 0.72, green: 1.0, blue: 0.82)
    default: return .white
    }
}

private func secondaryText(_ theme: WidgetTheme) -> Color {
    switch theme {
    case .snow: return Color(white: 0.36)
    case .matrix: return Color.green.opacity(0.8)
    default: return .white.opacity(0.68)
    }
}

private func accentFor(_ theme: WidgetTheme, fallback: Color) -> Color {
    switch theme {
    case .neonCyber: return .cyan
    case .sunset: return .orange
    case .matrix: return .green
    case .gold: return Color(red: 0.98, green: 0.80, blue: 0.36)
    case .snow: return .indigo
    default: return fallback
    }
}

private func fontScale(_ size: WidgetSize) -> CGFloat {
    switch size {
    case .small: return 0.90
    case .medium: return 1.0
    case .large: return 1.18
    case .xl: return 1.38
    case .xxl: return 1.58
    }
}

// MARK: - 1. Universal Media Player Widget (Spotify, Apple Music, Chrome/YouTube Music + Seek Slider!)
private struct InteractiveNowPlayingWidget: View {
    let info: NowPlayingInfo
    let size: WidgetSize
    let theme: WidgetTheme
    let onPrev: () -> Void
    let onPlayPause: () -> Void
    let onNext: () -> Void
    let onSeek: (Double) -> Void

    @State private var scrubValue: Double = 0
    @State private var isScrubbing = false

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .pink)
        let duration = max(1.0, info.durationSeconds)
        let currentPos = isScrubbing ? scrubValue : min(duration, max(0, info.positionSeconds))

        ThemedWidgetCard(theme: theme, size: size, defaultAccent: .pink) {
            VStack(alignment: .leading, spacing: 9 * fs) {
                HStack(spacing: 11) {
                    let coverDim = 44 * fs
                    Group {
                        if !info.artworkURL.isEmpty, let artURL = URL(string: info.artworkURL) {
                            AsyncImage(url: artURL) { phase in
                                switch phase {
                                case .success(let img):
                                    img
                                        .resizable()
                                        .scaledToFill()
                                default:
                                    fallbackCover(acc: acc, fs: fs)
                                }
                            }
                        } else {
                            fallbackCover(acc: acc, fs: fs)
                        }
                    }
                    .frame(width: coverDim, height: coverDim)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(.white.opacity(0.22), lineWidth: 0.8)
                    )
                    .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(info.isActive ? info.sourceApp.uppercased() : "SPOTIFY • MUSIC • CHROME")
                            .font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced))
                            .foregroundStyle(acc)
                        Text(info.isActive ? info.title : "Nothing Playing")
                            .font(.system(size: 13 * fs, weight: .semibold, design: .rounded))
                            .foregroundStyle(primaryText(theme))
                            .lineLimit(1)
                        Text(info.isActive ? info.artist : "Play Spotify, Music, or YouTube")
                            .font(.system(size: 11 * fs, design: .rounded))
                            .foregroundStyle(secondaryText(theme))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }

                // Interactive Duration Scrubber Slider
                if info.durationSeconds > 1 {
                    VStack(spacing: 2) {
                        Slider(
                            value: Binding(
                                get: { currentPos },
                                set: { val in
                                    isScrubbing = true
                                    scrubValue = val
                                }
                            ),
                            in: 0...duration,
                            onEditingChanged: { editing in
                                if !editing {
                                    isScrubbing = false
                                    onSeek(scrubValue)
                                }
                            }
                        )
                        .tint(acc)
                        .controlSize(.mini)

                        HStack {
                            Text(mmss(currentPos))
                                .font(.system(size: 9 * fs, design: .monospaced))
                                .foregroundStyle(secondaryText(theme))
                            Spacer()
                            Text(mmss(duration))
                                .font(.system(size: 9 * fs, design: .monospaced))
                                .foregroundStyle(secondaryText(theme))
                        }
                    }
                }

                HStack(spacing: 14 * fs) {
                    Spacer()
                    mediaBtn("backward.fill", fs: fs, action: onPrev)
                    mediaBtn(info.isPlaying ? "pause.fill" : "play.fill", primary: true, fs: fs, action: onPlayPause)
                    mediaBtn("forward.fill", fs: fs, action: onNext)
                    Spacer()
                }
            }
        }
    }

    private func fallbackCover(acc: Color, fs: CGFloat) -> some View {
        ZStack {
            LinearGradient(colors: [acc, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
            Image(systemName: info.isPlaying ? "waveform" : "music.note")
                .font(.system(size: 16 * fs, weight: .semibold))
                .foregroundStyle(.white)
        }
    }

    private func mmss(_ sec: Double) -> String {
        let total = max(0, Int(sec))
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private func mediaBtn(_ symbol: String, primary: Bool = false, fs: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: (primary ? 13 : 11) * fs, weight: .bold))
                .foregroundStyle(primaryText(theme))
                .frame(width: (primary ? 34 : 26) * fs, height: (primary ? 34 : 26) * fs)
                .background(primaryText(theme).opacity(primary ? 0.2 : 0.08), in: Circle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 2. Pomodoro Focus Widget
private struct InteractiveFocusWidget: View {
    let remainingSeconds: Int
    let totalSeconds: Int
    let isRunning: Bool
    let label: String
    let size: WidgetSize
    let theme: WidgetTheme
    let onToggle: () -> Void
    let onReset: () -> Void
    let onAddFive: () -> Void

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .orange)
        let mins = remainingSeconds / 60
        let secs = remainingSeconds % 60
        let progress = 1.0 - (Double(remainingSeconds) / Double(max(60, totalSeconds)))

        ThemedWidgetCard(theme: theme, size: size, defaultAccent: .orange) {
            VStack(spacing: 10 * fs) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().stroke(primaryText(theme).opacity(0.14), lineWidth: 4.5)
                        Circle()
                            .trim(from: 0, to: max(0.03, min(1.0, progress)))
                            .stroke(acc, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Image(systemName: isRunning ? "flame.fill" : "timer")
                            .font(.system(size: 13 * fs))
                            .foregroundStyle(acc)
                    }
                    .frame(width: 42 * fs, height: 42 * fs)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(label.uppercased())
                            .font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced))
                            .foregroundStyle(acc)
                        Text(String(format: "%02d:%02d", mins, secs))
                            .font(.system(size: 24 * fs, weight: .semibold, design: .monospaced))
                            .foregroundStyle(primaryText(theme))
                    }
                    Spacer()
                }

                HStack(spacing: 8) {
                    Button(action: onToggle) {
                        Label(isRunning ? "Pause" : "Start", systemImage: isRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 11 * fs, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5 * fs)
                            .background(acc.opacity(0.55), in: Capsule())
                    }.buttonStyle(.plain)

                    Button(action: onAddFive) {
                        Text("+5m")
                            .font(.system(size: 11 * fs, weight: .semibold))
                            .foregroundStyle(primaryText(theme))
                            .padding(.horizontal, 10 * fs)
                            .padding(.vertical, 5 * fs)
                            .background(primaryText(theme).opacity(0.12), in: Capsule())
                    }.buttonStyle(.plain)

                    Button(action: onReset) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 11 * fs, weight: .semibold))
                            .foregroundStyle(primaryText(theme))
                            .padding(6 * fs)
                            .background(primaryText(theme).opacity(0.12), in: Circle())
                    }.buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - 3. Quick To-Do Checklist Widget
private struct InteractiveTodoWidget: View {
    let todos: [DesktopTodoItem]
    let size: WidgetSize
    let theme: WidgetTheme
    let onToggle: (String) -> Void

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .mint)
        let done = todos.filter(\.isDone).count
        ThemedWidgetCard(theme: theme, size: size, defaultAccent: .mint) {
            VStack(alignment: .leading, spacing: 8 * fs) {
                HStack {
                    Text("QUICK TASKS").font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced)).foregroundStyle(acc)
                    Spacer()
                    Text("\(done)/\(todos.count)").font(.system(size: 10 * fs, weight: .semibold, design: .monospaced)).foregroundStyle(secondaryText(theme))
                }
                if todos.isEmpty {
                    Text("Add tasks in widget Settings").font(.system(size: 11.5 * fs)).foregroundStyle(secondaryText(theme))
                } else {
                    VStack(alignment: .leading, spacing: 6 * fs) {
                        ForEach(todos.prefix(6)) { todo in
                            Button { onToggle(todo.id) } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: todo.isDone ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 13 * fs))
                                        .foregroundStyle(todo.isDone ? acc : secondaryText(theme))
                                    Text(todo.title)
                                        .font(.system(size: 12.5 * fs, weight: .medium, design: .rounded))
                                        .strikethrough(todo.isDone)
                                        .foregroundStyle(todo.isDone ? secondaryText(theme) : primaryText(theme))
                                        .lineLimit(1)
                                    Spacer(minLength: 0)
                                }
                                .contentShape(Rectangle())
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 4. Daily Schedule Widget
private struct InteractiveScheduleWidget: View {
    let events: [ScheduleEventItem]
    let size: WidgetSize
    let theme: WidgetTheme
    let onToggle: (String) -> Void

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .cyan)
        ThemedWidgetCard(theme: theme, size: size, defaultAccent: .cyan) {
            VStack(alignment: .leading, spacing: 8 * fs) {
                HStack {
                    Text("TODAY'S SCHEDULE").font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced)).foregroundStyle(acc)
                    Spacer()
                    Text(Date(), format: .dateTime.weekday(.abbreviated).day()).font(.system(size: 9.5 * fs, weight: .semibold, design: .monospaced)).foregroundStyle(secondaryText(theme))
                }
                if events.isEmpty {
                    Text("Add events in widget Settings").font(.system(size: 11.5 * fs)).foregroundStyle(secondaryText(theme))
                } else {
                    VStack(alignment: .leading, spacing: 7 * fs) {
                        ForEach(events.prefix(6)) { ev in
                            Button { onToggle(ev.id) } label: {
                                HStack(spacing: 9) {
                                    Text(ev.timeLabel)
                                        .font(.system(size: 10.5 * fs, weight: .bold, design: .monospaced))
                                        .foregroundStyle(ev.isDone ? secondaryText(theme) : acc)
                                        .frame(width: 56 * fs, alignment: .leading)
                                    Text(ev.title)
                                        .font(.system(size: 12 * fs, weight: .medium, design: .rounded))
                                        .strikethrough(ev.isDone)
                                        .foregroundStyle(ev.isDone ? secondaryText(theme) : primaryText(theme))
                                        .lineLimit(1)
                                    Spacer(minLength: 0)
                                    Image(systemName: ev.isDone ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 12 * fs))
                                        .foregroundStyle(ev.isDone ? acc : secondaryText(theme).opacity(0.6))
                                }
                                .contentShape(Rectangle())
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 5. Daily Habit Streak Tracker (NEW!)
private struct InteractiveHabitsWidget: View {
    let habits: [HabitItem]
    let size: WidgetSize
    let theme: WidgetTheme
    let onToggle: (String) -> Void

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .orange)
        ThemedWidgetCard(theme: theme, size: size, defaultAccent: .orange) {
            VStack(alignment: .leading, spacing: 8 * fs) {
                Text("DAILY HABITS").font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced)).foregroundStyle(acc)
                ForEach(habits.prefix(5)) { habit in
                    Button { onToggle(habit.id) } label: {
                        HStack(spacing: 8) {
                            Image(systemName: habit.completedToday ? "checkmark.seal.fill" : "circle")
                                .font(.system(size: 13 * fs))
                                .foregroundStyle(habit.completedToday ? acc : secondaryText(theme))
                            Text(habit.title)
                                .font(.system(size: 12 * fs, weight: .medium, design: .rounded))
                                .foregroundStyle(primaryText(theme))
                                .lineLimit(1)
                            Spacer()
                            HStack(spacing: 2) {
                                Image(systemName: "flame.fill").font(.system(size: 10 * fs)).foregroundStyle(.orange)
                                Text("\(habit.streak)").font(.system(size: 11 * fs, weight: .bold, design: .monospaced)).foregroundStyle(primaryText(theme))
                            }
                        }
                        .contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - 6. Event Countdown Widget (NEW!)
private struct EventCountdownWidget: View {
    let title: String
    let targetDate: Date
    let size: WidgetSize
    let theme: WidgetTheme

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .purple)
        TimelineView(.periodic(from: .now, by: 60.0)) { context in
            let diff = max(0, Int(targetDate.timeIntervalSince(context.date)))
            let days = diff / 86400
            let hours = (diff % 86400) / 3600
            let mins = (diff % 3600) / 60

            ThemedWidgetCard(theme: theme, size: size, defaultAccent: .purple) {
                VStack(alignment: .leading, spacing: 8 * fs) {
                    Text(title.uppercased())
                        .font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced))
                        .foregroundStyle(acc)
                        .lineLimit(1)
                    HStack(spacing: 12) {
                        countBlock("\(days)", "DAYS", fs: fs)
                        countBlock("\(hours)", "HRS", fs: fs)
                        countBlock("\(mins)", "MIN", fs: fs)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func countBlock(_ val: String, _ label: String, fs: CGFloat) -> some View {
        VStack(spacing: 2) {
            Text(val).font(.system(size: 20 * fs, weight: .bold, design: .monospaced)).foregroundStyle(primaryText(theme))
            Text(label).font(.system(size: 8 * fs, weight: .bold)).foregroundStyle(secondaryText(theme))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6 * fs)
        .background(primaryText(theme).opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: - 7. Accurate Regional Weather Widget
private struct InteractiveWeatherWidget: View {
    let weather: WeatherInfo
    let useFahrenheit: Bool
    let size: WidgetSize
    let theme: WidgetTheme
    let onToggleUnit: () -> Void
    let onRefresh: () -> Void

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .cyan)
        let temp = useFahrenheit ? Int(round(weather.temperatureC * 9.0 / 5.0 + 32.0)) : Int(round(weather.temperatureC))
        let unit = useFahrenheit ? "°F" : "°C"

        ThemedWidgetCard(theme: theme, size: size, defaultAccent: .cyan) {
            HStack(spacing: 12) {
                Image(systemName: weather.symbolName)
                    .font(.system(size: 26 * fs))
                    .symbolRenderingMode(.multicolor)

                VStack(alignment: .leading, spacing: 2) {
                    Text(weather.city.uppercased())
                        .font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced))
                        .foregroundStyle(acc)
                    Text("\(weather.condition) • \(weather.humidity)% RH")
                        .font(.system(size: 11 * fs, weight: .medium, design: .rounded))
                        .foregroundStyle(secondaryText(theme))
                        .lineLimit(1)
                }
                Spacer()
                Button(action: onToggleUnit) {
                    Text("\(temp)\(unit)")
                        .font(.system(size: 26 * fs, weight: .light, design: .rounded))
                        .foregroundStyle(primaryText(theme))
                        .monospacedDigit()
                }.buttonStyle(.plain)
                Button(action: onRefresh) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 10 * fs, weight: .semibold))
                        .foregroundStyle(secondaryText(theme))
                }.buttonStyle(.plain)
            }
        }
    }
}

// MARK: - 8. Customizable Quick App Launcher (Real macOS App Icons!)
private struct QuickLauncherWidget: View {
    let apps: [LauncherAppItem]
    let size: WidgetSize
    let theme: WidgetTheme

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .indigo)
        ThemedWidgetCard(theme: theme, size: size, defaultAccent: .indigo) {
            VStack(alignment: .leading, spacing: 8 * fs) {
                Text("QUICK LAUNCH")
                    .font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced))
                    .foregroundStyle(acc)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(apps) { app in
                        Button {
                            NSWorkspace.shared.open(URL(fileURLWithPath: app.appPath))
                        } label: {
                            VStack(spacing: 4) {
                                if FileManager.default.fileExists(atPath: app.appPath) {
                                    Image(nsImage: NSWorkspace.shared.icon(forFile: app.appPath))
                                        .resizable()
                                        .frame(width: 24 * fs, height: 24 * fs)
                                } else {
                                    Image(systemName: app.sfSymbol)
                                        .font(.system(size: 16 * fs))
                                        .foregroundStyle(primaryText(theme))
                                }
                                Text(app.name)
                                    .font(.system(size: 9.5 * fs, weight: .medium))
                                    .foregroundStyle(secondaryText(theme))
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6 * fs)
                            .background(primaryText(theme).opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }.buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

// MARK: - 9. Mac Vitals (Customizable CPU/RAM/Battery Rings)
private struct CompactSystemVitalsWidget: View {
    let metrics: LiveSystemMetrics
    let showCPU: Bool
    let showRAM: Bool
    let showBat: Bool
    let size: WidgetSize
    let theme: WidgetTheme

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .indigo)
        let ringDim: CGFloat = 52 * fs

        ThemedWidgetCard(theme: theme, size: size, defaultAccent: .indigo) {
            VStack(alignment: .leading, spacing: 10 * fs) {
                Text("MAC VITALS").font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced)).foregroundStyle(acc)
                HStack(spacing: 12 * fs) {
                    if showCPU { miniRing(Double(metrics.cpuPercent) / 100.0, "\(metrics.cpuPercent)%", "CPU", [.cyan, .blue], dim: ringDim, fs: fs) }
                    if showRAM { miniRing(metrics.memoryRatio, String(format: "%.0fG", metrics.usedMemoryGB), "RAM", [.purple, .pink], dim: ringDim, fs: fs) }
                    if showBat && metrics.hasBattery { miniRing(Double(metrics.batteryPercent) / 100.0, "\(metrics.batteryPercent)%", metrics.isCharging ? "Chg" : "Bat", [.green, .mint], dim: ringDim, fs: fs) }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func miniRing(_ progress: Double, _ value: String, _ label: String, _ colors: [Color], dim: CGFloat, fs: CGFloat) -> some View {
        VStack(spacing: 4) {
            ZStack {
                Circle().stroke(primaryText(theme).opacity(0.14), lineWidth: 4.5)
                Circle()
                    .trim(from: 0, to: max(0.05, min(1.0, progress)))
                    .stroke(AngularGradient(colors: colors, center: .center), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(value).font(.system(size: 11 * fs, weight: .bold, design: .rounded)).foregroundStyle(primaryText(theme)).monospacedDigit()
            }
            .frame(width: dim, height: dim)
            Text(label).font(.system(size: 9.5 * fs, weight: .medium)).foregroundStyle(secondaryText(theme))
        }
    }
}

// MARK: - 10. Disk & Uptime Monitor (NEW!)
private struct StorageUptimeWidget: View {
    let info: StorageUptimeInfo
    let size: WidgetSize
    let theme: WidgetTheme

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .cyan)
        ThemedWidgetCard(theme: theme, size: size, defaultAccent: .cyan) {
            VStack(alignment: .leading, spacing: 8 * fs) {
                HStack {
                    Text("STORAGE & UPTIME").font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced)).foregroundStyle(acc)
                    Spacer()
                    Text("UP \(info.uptimeText)").font(.system(size: 9 * fs, weight: .semibold, design: .monospaced)).foregroundStyle(secondaryText(theme))
                }
                HStack {
                    Text(String(format: "%.0f GB free", info.freeGB))
                        .font(.system(size: 13 * fs, weight: .semibold, design: .rounded))
                        .foregroundStyle(primaryText(theme))
                    Spacer()
                    Text(String(format: "%.0f / %.0f GB", info.usedGB, info.totalGB))
                        .font(.system(size: 10.5 * fs, design: .monospaced))
                        .foregroundStyle(secondaryText(theme))
                }
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(primaryText(theme).opacity(0.14))
                        Capsule().fill(LinearGradient(colors: [acc, .indigo], startPoint: .leading, endPoint: .trailing))
                            .frame(width: max(8, g.size.width * info.usedRatio))
                    }
                }
                .frame(height: 6 * fs)
            }
        }
    }
}

// MARK: - 11. Live Network Speed Widget
private struct LiveNetworkWidget: View {
    let speed: LiveNetworkSpeed
    let size: WidgetSize
    let theme: WidgetTheme

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .cyan)
        ThemedWidgetCard(theme: theme, size: size, defaultAccent: .teal) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Label("DOWN", systemImage: "arrow.down.circle.fill").font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced)).foregroundStyle(acc)
                    Text(speed.formattedDown).font(.system(size: 15 * fs, weight: .semibold, design: .monospaced)).foregroundStyle(primaryText(theme))
                }
                Spacer()
                Divider().frame(height: 28 * fs).overlay(primaryText(theme).opacity(0.18))
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Label("UP", systemImage: "arrow.up.circle.fill").font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced)).foregroundStyle(.mint)
                    Text(speed.formattedUp).font(.system(size: 15 * fs, weight: .semibold, design: .monospaced)).foregroundStyle(primaryText(theme))
                }
            }
        }
    }
}

// MARK: - 12. Sticky Note Widget
private struct StickyNoteWidget: View {
    let title: String
    let text: String
    let size: WidgetSize
    let theme: WidgetTheme

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .yellow)
        ThemedWidgetCard(theme: theme, size: size, defaultAccent: .yellow) {
            VStack(alignment: .leading, spacing: 6 * fs) {
                HStack {
                    Image(systemName: "pin.fill").font(.system(size: 9 * fs)).foregroundStyle(acc)
                    Text(title.uppercased()).font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced)).foregroundStyle(acc)
                }
                Text(text.isEmpty ? "Edit your note in widget Settings..." : text)
                    .font(.system(size: 12 * fs, weight: .regular, design: .rounded))
                    .foregroundStyle(primaryText(theme).opacity(0.92))
                    .lineLimit(6)
            }
        }
    }
}

// MARK: - 13. Mini Calendar Widget (User's Local Region & Timezone)
private struct MiniCalendarWidget: View {
    let size: WidgetSize
    let theme: WidgetTheme
    private let daysHeader = ["S", "M", "T", "W", "T", "F", "S"]

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .indigo)
        let now = Date()
        let cal = Calendar.autoupdatingCurrent
        let today = cal.component(.day, from: now)
        let comps = cal.dateComponents([.year, .month], from: now)
        let firstOfMonth = cal.date(from: comps) ?? now
        let firstWeekday = cal.component(.weekday, from: firstOfMonth) - 1
        let daysInMonth = cal.range(of: .day, in: .month, for: now)?.count ?? 30
        let cells: [Int?] = Array(repeating: nil, count: firstWeekday) + (1...daysInMonth).map { Optional($0) }

        ThemedWidgetCard(theme: theme, size: size, defaultAccent: .blue) {
            VStack(alignment: .leading, spacing: 6 * fs) {
                Text(now, format: .dateTime.month(.wide).year())
                    .font(.system(size: 12 * fs, weight: .bold, design: .rounded))
                    .foregroundStyle(primaryText(theme))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: 3 * fs) {
                    ForEach(0..<7, id: \.self) { i in
                        Text(daysHeader[i]).font(.system(size: 8.5 * fs, weight: .bold)).foregroundStyle(secondaryText(theme))
                    }
                    ForEach(0..<cells.count, id: \.self) { idx in
                        if let day = cells[idx] {
                            Text("\(day)")
                                .font(.system(size: 10.5 * fs, weight: day == today ? .bold : .regular, design: .rounded))
                                .foregroundStyle(day == today ? .white : primaryText(theme).opacity(0.85))
                                .frame(width: 20 * fs, height: 18 * fs)
                                .background(day == today ? acc : Color.clear, in: Circle())
                        } else {
                            Color.clear.frame(height: 18 * fs)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 14. Day & Year Progress Widget (User's Local Timezone)
private struct YearDayProgressWidget: View {
    let size: WidgetSize
    let theme: WidgetTheme

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .purple)
        TimelineView(.periodic(from: .now, by: 60.0)) { context in
            let cal = Calendar.autoupdatingCurrent
            let now = context.date
            let secOfDay = Double(cal.component(.hour, from: now) * 3600 + cal.component(.minute, from: now) * 60)
            let dayPct = secOfDay / 86400.0
            let dayOfYear = Double(cal.ordinality(of: .day, in: .year, for: now) ?? 1)
            let yearPct = dayOfYear / 365.0

            ThemedWidgetCard(theme: theme, size: size, defaultAccent: .purple) {
                VStack(alignment: .leading, spacing: 8 * fs) {
                    Text("TIME PROGRESS").font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced)).foregroundStyle(acc)
                    progressRow("Day", dayPct, [.cyan, .blue], fs: fs)
                    progressRow("Year", yearPct, [acc, .pink], fs: fs)
                }
            }
        }
    }

    private func progressRow(_ label: String, _ pct: Double, _ colors: [Color], fs: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label).font(.system(size: 10.5 * fs, weight: .medium)).foregroundStyle(secondaryText(theme))
                Spacer()
                Text("\(Int(pct * 100))%").font(.system(size: 10.5 * fs, weight: .bold, design: .monospaced)).foregroundStyle(primaryText(theme))
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(primaryText(theme).opacity(0.14))
                    Capsule().fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(6, g.size.width * min(1, max(0, pct))))
                }
            }
            .frame(height: 5 * fs)
        }
    }
}

// MARK: - 15. Customizable World Clock Widget (User-Selected Countries/Cities!)
private struct WorldClockWidget: View {
    let cities: [WorldCity]
    let use24Hour: Bool
    let size: WidgetSize
    let theme: WidgetTheme

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .cyan)
        let shown = cities.isEmpty ? Array(WorldCity.catalog.prefix(3)) : cities

        TimelineView(.periodic(from: .now, by: 15.0)) { context in
            ThemedWidgetCard(theme: theme, size: size, defaultAccent: .cyan) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: min(3, max(1, shown.count))), spacing: 10) {
                    ForEach(shown) { city in
                        VStack(spacing: 2) {
                            Text(city.code)
                                .font(.system(size: 8.5 * fs, weight: .bold, design: .monospaced))
                                .foregroundStyle(acc)
                            Text(timeInZone(context.date, city.timeZoneID))
                                .font(.system(size: 13 * fs, weight: .semibold, design: .monospaced))
                                .foregroundStyle(primaryText(theme))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private func timeInZone(_ date: Date, _ identifier: String) -> String {
        let f = DateFormatter()
        f.timeZone = TimeZone(identifier: identifier) ?? TimeZone.autoupdatingCurrent
        f.dateFormat = use24Hour ? "HH:mm" : "h:mm a"
        return f.string(from: date)
    }
}

// MARK: - 16. Compact Mantra Pill
private struct CompactMantraWidget: View {
    let text: String
    let size: WidgetSize
    let theme: WidgetTheme

    var body: some View {
        let fs = fontScale(size)
        let acc = accentFor(theme, fallback: .purple)
        ThemedWidgetCard(theme: theme, size: size, defaultAccent: .purple) {
            HStack(alignment: .center, spacing: 10) {
                Circle().fill(acc).frame(width: 8 * fs, height: 8 * fs)
                Text(text)
                    .font(.system(size: 13 * fs, weight: .medium, design: .rounded))
                    .foregroundStyle(primaryText(theme))
                    .lineLimit(2)
            }
        }
    }
}
