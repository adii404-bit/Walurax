import SwiftUI

enum PopoverTab: String, CaseIterable, Identifiable {
    case wallpapers = "Wallpapers"
    case widgets = "Widgets"
    case studio = "Studio"

    var id: String { rawValue }
}

struct PopoverView: View {
    @Bindable var manager: WallpaperManager

    @State private var selectedTab: PopoverTab = .wallpapers
    @State private var configuringWidget: WidgetKind? = nil
    @State private var showingWebSheet = false
    @State private var webNameInput = ""
    @State private var webURLInput = ""
    @State private var webError: String?
    @State private var newTodoText = ""
    @State private var newEventTime = "03:00 PM"
    @State private var newEventTitle = ""
    @State private var newHabitText = ""

    private let gridColumns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        VStack(spacing: 0) {
            headerBar

            Picker("", selection: $selectedTab) {
                ForEach(PopoverTab.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 14)
            .padding(.bottom, 10)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let reason = manager.autoPausedReason {
                        HStack(spacing: 8) {
                            Image(systemName: "bolt.batteryblock.fill")
                                .foregroundStyle(.yellow)
                            Text("Auto-paused (\(reason)) to save energy")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(.yellow.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                    }

                    switch selectedTab {
                    case .wallpapers:
                        wallpapersTab
                    case .widgets:
                        widgetsTab
                    case .studio:
                        studioTab
                    }
                }
                .padding(14)
            }
            .frame(maxHeight: 450)

            Divider()
            footerBar
        }
        .frame(width: 376)
        .sheet(isPresented: $showingWebSheet) {
            webWallpaperSheet
        }
    }

    // MARK: - Header
    private var headerBar: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color(red: 0.05, green: 0.06, blue: 0.09))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(Color.cyan.opacity(0.45), lineWidth: 1)
                    )
                    .frame(width: 30, height: 30)

                Canvas { ctx, sz in
                    let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
                    // Back orbital arc
                    var backRing = Path()
                    backRing.addEllipse(in: CGRect(x: 3.5, y: 11.2, width: 23, height: 7.6))
                    var backCtx = ctx
                    backCtx.translateBy(x: center.x, y: center.y)
                    backCtx.rotate(by: .degrees(-24))
                    backCtx.translateBy(x: -center.x, y: -center.y)
                    backCtx.stroke(backRing, with: .color(.cyan.opacity(0.65)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))

                    // Central matte-black orb with white rim
                    let orbRect = CGRect(x: 9.2, y: 9.2, width: 11.6, height: 11.6)
                    ctx.fill(Path(ellipseIn: orbRect), with: .color(Color(red: 0.04, green: 0.06, blue: 0.09)))
                    ctx.stroke(Path(ellipseIn: orbRect), with: .color(.white.opacity(0.85)), lineWidth: 1.0)

                    // Front sweeping white/cyan ribbon arc
                    var frontArc = Path()
                    frontArc.addArc(center: center, radius: 11.5, startAngle: .degrees(10), endAngle: .degrees(170), clockwise: false)
                    var frontCtx = ctx
                    frontCtx.translateBy(x: center.x, y: center.y)
                    frontCtx.rotate(by: .degrees(-24))
                    frontCtx.scaleBy(x: 1.0, y: 0.36)
                    frontCtx.translateBy(x: -center.x, y: -center.y)
                    frontCtx.stroke(frontArc, with: .color(.white), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
                    frontCtx.stroke(frontArc, with: .color(.cyan), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))

                    // Orbiting star dot
                    ctx.fill(Path(ellipseIn: CGRect(x: 21.5, y: 6.5, width: 2.6, height: 2.6)), with: .color(.white))
                }
                .frame(width: 30, height: 30)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text("Walurax")
                    .font(.headline)
                Text(manager.currentWallpaper.name)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button {
                manager.launchStandbyMode()
            } label: {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .frame(width: 28, height: 28)
                    .background(.quaternary, in: Circle())
            }
            .buttonStyle(.plain)
            .help("Launch Ambient Standby Mode")

            Button {
                manager.togglePlayPause()
            } label: {
                Image(systemName: manager.isUserPaused ? "play.fill" : "pause.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .frame(width: 28, height: 28)
                    .background(.quaternary, in: Circle())
            }
            .buttonStyle(.plain)
            .help(manager.isUserPaused ? "Resume Wallpaper" : "Pause Wallpaper")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }

    // MARK: - TAB 1: Wallpapers (with Visual Previews & Per-Monitor Selector)
    private var wallpapersTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Button {
                    manager.importVideoFile()
                } label: {
                    Label("Import Video", systemImage: "film.stack")
                        .font(.caption.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(.indigo)

                Button {
                    showingWebSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "globe")
                        Text("Web Scene")
                    }
                    .font(.caption.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.bordered)
            }

            if manager.connectedDisplayCount > 1 {
                HStack(spacing: 6) {
                    Text("Target:")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Picker("Display", selection: $manager.editingDisplayIndex) {
                        Text("All (\(manager.connectedDisplayCount))").tag(-1)
                        ForEach(0..<manager.connectedDisplayCount, id: \.self) { idx in
                            Text("Display \(idx + 1)").tag(idx)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
            }

            LazyVGrid(columns: gridColumns, spacing: 10) {
                ForEach(manager.library) { item in
                    wallpaperCard(item)
                }
            }
        }
    }

    private func wallpaperCard(_ item: WallpaperItem) -> some View {
        let isSelected = manager.activeWallpaperIDForEditingDisplay == item.id

        return Button {
            manager.select(item)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                ZStack(alignment: .topTrailing) {
                    WallpaperPreviewThumbnail(item: item)
                        .frame(height: 68)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(.white)
                            .shadow(radius: 3)
                            .padding(5)
                    }
                }

                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 4) {
                        Text(item.name)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                        Spacer()
                        if isSelected {
                            Circle()
                                .fill(.indigo)
                                .frame(width: 6, height: 6)
                        }
                    }
                    Text(item.subtitle)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 2)
            }
            .padding(6)
            .background(
                isSelected ? Color.indigo.opacity(0.16) : Color.primary.opacity(0.04),
                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(isSelected ? Color.indigo.opacity(0.75) : Color.primary.opacity(0.08), lineWidth: isSelected ? 1.4 : 0.8)
            )
        }
        .buttonStyle(.plain)
        .contextMenu {
            if item.kind != .builtInScene && item.kind != .bundledVideo {
                Button("Remove", role: .destructive) {
                    manager.removeCustomItem(item)
                }
            }
        }
    }

    // MARK: - TAB 2: Dedicated Interactive Widgets Tab (16 Widgets, 5 Sizes, 7 Themes, Free-Drag!)
    private var widgetsTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Free-Drag Lock/Unlock + Reset Bar
            HStack(spacing: 8) {
                Button {
                    manager.widgetsLocked.toggle()
                } label: {
                    Label(
                        manager.widgetsLocked ? "Widgets Locked" : "Drag Unlocked",
                        systemImage: manager.widgetsLocked ? "lock.fill" : "lock.open.fill"
                    )
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                }
                .buttonStyle(.borderedProminent)
                .tint(manager.widgetsLocked ? .gray : .indigo)

                Button("Reset Positions") {
                    manager.resetWidgetPositions()
                }
                .font(.caption2)
                .buttonStyle(.bordered)
            }

            // 1. Animated Desktop Clock + 5 Sizes
            sectionBox(title: "Animated Desktop Clock") {
                overlaySizeRow("Show Clock Overlay", isOn: $manager.showClockOverlay, size: $manager.clockSize)
                if manager.showClockOverlay {
                    Picker("Style", selection: $manager.clockStyle) {
                        ForEach(ClockStyle.allCases) { s in Text(s.rawValue).tag(s) }
                    }
                    .pickerStyle(.segmented).labelsHidden()

                    Picker("Position", selection: $manager.clockPosition) {
                        ForEach(ClockPosition.allCases) { p in Text(p.rawValue).tag(p) }
                    }
                    .pickerStyle(.segmented).labelsHidden()

                    if manager.clockStyle != .analogOrbit {
                        Toggle("24-Hour Format", isOn: $manager.use24HourClock).font(.caption2)
                    }
                }
            }

            // 2. Borderless Real-FFT Audio Visualizer + 5 Sizes
            sectionBox(title: "Song-Reactive Visualizer (Borderless)") {
                overlaySizeRow("Audio-Reactive Visualizer", isOn: $manager.showVisualizer, size: $manager.visualizerSize)
                if manager.showVisualizer {
                    Picker("Style", selection: $manager.visualizerStyle) {
                        ForEach(VisualizerStyle.allCases) { st in Text(st.rawValue).tag(st) }
                    }
                    .pickerStyle(.segmented).labelsHidden()

                    Picker("Source", selection: $manager.audioSourceMode) {
                        ForEach(AudioSourceMode.allCases) { src in Text(src.rawValue).tag(src) }
                    }
                    .pickerStyle(.segmented).labelsHidden()

                    HStack(spacing: 6) {
                        Circle()
                            .fill(AudioSpectrumEngine.shared.isCapturing ? Color.green : Color.orange)
                            .frame(width: 7, height: 7)
                        Text(AudioSpectrumEngine.shared.statusText)
                            .font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                        Spacer()
                        if AudioSpectrumEngine.shared.needsSystemPermission {
                            Button("Grant Access") {
                                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
                                    NSWorkspace.shared.open(url)
                                }
                            }
                            .font(.caption2).buttonStyle(.borderedProminent).tint(.indigo)
                        } else {
                            Button("Restart") { manager.syncAudioCaptureState() }
                                .font(.caption2).buttonStyle(.bordered)
                        }
                    }
                }
            }

            // 3. All 16 Draggable Pro Widgets — Each with its own Dedicated Settings View!
            if let activeKind = configuringWidget {
                dedicatedWidgetSettingsPanel(for: activeKind)
            } else {
                sectionBox(title: "Interactive Desktop Widgets (16)") {
                    ForEach(WidgetKind.allCases) { kind in
                        let s = manager.setting(for: kind)
                        HStack(spacing: 8) {
                            Image(systemName: kind.sfSymbol)
                                .font(.caption)
                                .foregroundStyle(s.enabled ? .indigo : .secondary)
                                .frame(width: 16)

                            Toggle(kind.rawValue, isOn: Binding(
                                get: { s.enabled },
                                set: { val in manager.setWidgetEnabled(kind, val) }
                            ))
                            .font(.caption.weight(.medium))

                            Spacer()

                            Button {
                                configuringWidget = kind
                            } label: {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.caption)
                                    .padding(5)
                                    .background(Color.primary.opacity(0.08), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .help("Configure \(kind.rawValue)")
                        }
                        if kind != WidgetKind.allCases.last {
                            Divider().opacity(0.35)
                        }
                    }
                }
            }
        }
    }

    private func dedicatedWidgetSettingsPanel(for kind: WidgetKind) -> some View {
        let s = manager.setting(for: kind)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Button {
                    configuringWidget = nil
                } label: {
                    Label("All Widgets", systemImage: "chevron.left")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)

                Spacer()

                Toggle("Active", isOn: Binding(
                    get: { s.enabled },
                    set: { manager.setWidgetEnabled(kind, $0) }
                ))
                .font(.caption.weight(.semibold))
            }

            sectionBox(title: "\(kind.rawValue) — Appearance") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Size (S to 2XL)").font(.caption2).foregroundStyle(.secondary)
                    Picker("Size", selection: Binding(
                        get: { manager.setting(for: kind).size },
                        set: { manager.setWidgetSize(kind, $0) }
                    )) {
                        ForEach(WidgetSize.allCases) { sz in Text(sz.rawValue).tag(sz) }
                    }
                    .pickerStyle(.segmented).labelsHidden()

                    HStack {
                        Text("Theme Variant (7)").font(.caption2).foregroundStyle(.secondary)
                        Spacer()
                        Picker("Theme", selection: Binding(
                            get: { manager.setting(for: kind).theme },
                            set: { manager.setWidgetTheme(kind, $0) }
                        )) {
                            ForEach(WidgetTheme.allCases) { th in Text(th.rawValue).tag(th) }
                        }
                        .pickerStyle(.menu).labelsHidden().font(.caption2)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text("Opacity").font(.caption2).foregroundStyle(.secondary)
                            Spacer()
                            Text("\(Int(manager.setting(for: kind).opacity * 100))%").font(.caption2.monospacedDigit())
                        }
                        Slider(value: Binding(
                            get: { manager.setting(for: kind).opacity },
                            set: { manager.setWidgetOpacity(kind, $0) }
                        ), in: 0.4...1.0)
                    }
                }
            }

            sectionBox(title: "\(kind.rawValue) — Options") {
                widgetSpecificSettings(for: kind)
            }
        }
    }

    @ViewBuilder
    private func widgetSpecificSettings(for kind: WidgetKind) -> some View {
        switch kind {
        case .nowPlaying:
            VStack(alignment: .leading, spacing: 8) {
                Text("Supports Spotify, Apple Music, Google Chrome (YouTube / YouTube Music), Brave, Arc & Safari—including live duration scrubbing.")
                    .font(.caption2).foregroundStyle(.secondary)
                HStack {
                    Text(manager.nowPlaying.isActive ? "\(manager.nowPlaying.title)" : "No active media detected")
                        .font(.caption2.weight(.medium)).lineLimit(1)
                    Spacer()
                    Button("Sync Now") { manager.refreshNowPlayingUniversal() }.font(.caption2).buttonStyle(.bordered)
                }
            }

        case .weather:
            VStack(alignment: .leading, spacing: 8) {
                Text("Auto-detects your real city & region via geolocation. Leave blank for automatic local weather, or type a city below:")
                    .font(.caption2).foregroundStyle(.secondary)
                HStack(spacing: 6) {
                    TextField("Auto (or enter city, e.g. Mumbai)", text: $manager.customWeatherCity)
                        .textFieldStyle(.roundedBorder).font(.caption2)
                    Button("Apply") { manager.refreshWeather() }.font(.caption2).buttonStyle(.borderedProminent).tint(.indigo)
                }
                Toggle("Use Fahrenheit (°F)", isOn: $manager.useFahrenheit).font(.caption2)
            }

        case .worldClock:
            VStack(alignment: .leading, spacing: 8) {
                Text("Pinned Countries & Cities:").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                ForEach(manager.worldCities) { city in
                    HStack {
                        Text("\(city.code) — \(city.name)").font(.caption2)
                        Spacer()
                        Button { manager.removeWorldCity(id: city.id) } label: {
                            Image(systemName: "trash").font(.caption2).foregroundStyle(.red)
                        }.buttonStyle(.plain)
                    }
                }
                Divider()
                Text("Add a Country / City:").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                Menu("Choose City to Add...") {
                    ForEach(WorldCity.catalog) { city in
                        Button("\(city.code) — \(city.name)") { manager.addWorldCity(city) }
                    }
                }
                .font(.caption2)
            }

        case .launcher:
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    manager.pickAndAddLauncherApp()
                } label: {
                    Label("Add Any Mac App (.app)...", systemImage: "plus.app.fill")
                        .font(.caption2.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).tint(.indigo)

                ForEach(manager.launcherApps) { app in
                    HStack {
                        Text(app.name).font(.caption2)
                        Spacer()
                        Button { manager.removeLauncherApp(id: app.id) } label: {
                            Image(systemName: "xmark").font(.system(size: 9)).foregroundStyle(.secondary)
                        }.buttonStyle(.plain)
                    }
                }
            }

        case .focus:
            VStack(alignment: .leading, spacing: 8) {
                TextField("Session label", text: $manager.focusLabel).textFieldStyle(.roundedBorder).font(.caption2)
                Picker("Duration", selection: $manager.focusDurationMinutes) {
                    Text("15 min").tag(15)
                    Text("25 min").tag(25)
                    Text("45 min").tag(45)
                    Text("60 min").tag(60)
                }
                .pickerStyle(.segmented).labelsHidden()
            }

        case .schedule:
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    TextField("Time", text: $newEventTime).textFieldStyle(.roundedBorder).font(.caption2).frame(width: 72)
                    TextField("Event title...", text: $newEventTitle).textFieldStyle(.roundedBorder).font(.caption2)
                        .onSubmit { manager.addScheduleEvent(timeLabel: newEventTime, title: newEventTitle); newEventTitle = "" }
                    Button("Add") { manager.addScheduleEvent(timeLabel: newEventTime, title: newEventTitle); newEventTitle = "" }
                        .font(.caption2).buttonStyle(.borderedProminent).tint(.indigo)
                }
                ForEach(manager.scheduleEvents) { ev in
                    HStack(spacing: 6) {
                        Text(ev.timeLabel).font(.caption2.monospaced()).foregroundStyle(.cyan)
                        Text(ev.title).font(.caption2).strikethrough(ev.isDone).lineLimit(1)
                        Spacer()
                        Button { manager.removeScheduleEvent(id: ev.id) } label: {
                            Image(systemName: "xmark").font(.system(size: 9)).foregroundStyle(.secondary)
                        }.buttonStyle(.plain)
                    }
                }
            }

        case .todo:
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    TextField("Add a desktop task...", text: $newTodoText).textFieldStyle(.roundedBorder).font(.caption2)
                        .onSubmit { manager.addTodo(title: newTodoText); newTodoText = "" }
                    Button("Add") { manager.addTodo(title: newTodoText); newTodoText = "" }
                        .font(.caption2).buttonStyle(.borderedProminent).tint(.indigo)
                }
                ForEach(manager.todos) { todo in
                    HStack(spacing: 6) {
                        Button { manager.toggleTodo(id: todo.id) } label: {
                            Image(systemName: todo.isDone ? "checkmark.circle.fill" : "circle").font(.caption2).foregroundStyle(todo.isDone ? .green : .secondary)
                        }.buttonStyle(.plain)
                        Text(todo.title).font(.caption2).strikethrough(todo.isDone).lineLimit(1)
                        Spacer()
                        Button { manager.removeTodo(id: todo.id) } label: {
                            Image(systemName: "xmark").font(.system(size: 9)).foregroundStyle(.secondary)
                        }.buttonStyle(.plain)
                    }
                }
            }

        case .habits:
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    TextField("New daily habit...", text: $newHabitText).textFieldStyle(.roundedBorder).font(.caption2)
                        .onSubmit { manager.addHabit(title: newHabitText); newHabitText = "" }
                    Button("Add") { manager.addHabit(title: newHabitText); newHabitText = "" }
                        .font(.caption2).buttonStyle(.borderedProminent).tint(.indigo)
                }
                ForEach(manager.habits) { h in
                    HStack {
                        Text(h.title).font(.caption2)
                        Spacer()
                        Text("🔥 \(h.streak)").font(.caption2.monospaced())
                        Button { manager.removeHabit(id: h.id) } label: {
                            Image(systemName: "xmark").font(.system(size: 9)).foregroundStyle(.secondary)
                        }.buttonStyle(.plain)
                    }
                }
            }

        case .countdown:
            VStack(alignment: .leading, spacing: 8) {
                TextField("Event name", text: $manager.countdownTitle).textFieldStyle(.roundedBorder).font(.caption2)
                DatePicker("Target Date", selection: $manager.countdownDate, displayedComponents: [.date, .hourAndMinute])
                    .font(.caption2)
            }

        case .system:
            VStack(alignment: .leading, spacing: 6) {
                Toggle("Show CPU Ring", isOn: $manager.vitalsShowCPU).font(.caption2)
                Toggle("Show RAM Ring", isOn: $manager.vitalsShowRAM).font(.caption2)
                Toggle("Show Battery Ring", isOn: $manager.vitalsShowBattery).font(.caption2)
            }

        case .notes:
            VStack(alignment: .leading, spacing: 6) {
                TextField("Note title", text: $manager.stickyNoteTitle).textFieldStyle(.roundedBorder).font(.caption2)
                TextEditor(text: $manager.stickyNoteText)
                    .font(.caption).frame(height: 68).scrollContentBackground(.hidden)
                    .padding(4).background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
            }

        case .mantra:
            TextField("Your desktop mantra...", text: $manager.mantraText).textFieldStyle(.roundedBorder).font(.caption2)

        default:
            Text("Automatically synced with your Mac's local region, timezone, and live system telemetry.")
                .font(.caption2).foregroundStyle(.secondary)
        }
    }

    private func overlaySizeRow(_ title: String, isOn: Binding<Bool>, size: Binding<WidgetSize>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle(title, isOn: isOn)
                .font(.caption)
            if isOn.wrappedValue {
                Picker("Size", selection: size) {
                    ForEach(WidgetSize.allCases) { sz in Text(sz.rawValue).tag(sz) }
                }
                .pickerStyle(.segmented).labelsHidden()
            }
        }
    }

    // MARK: - TAB 3: Studio (Standby & Lock Screen, Filters, Scheduler, Curated 4K Packs, Energy)
    private var studioTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionBox(title: "Ambient Standby & Lock Screen") {
                HStack(spacing: 8) {
                    Button {
                        manager.launchStandbyMode()
                    } label: {
                        Label("Launch Standby", systemImage: "moon.stars.fill")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.indigo)

                    Button {
                        manager.syncCurrentWallpaperToLockScreen()
                    } label: {
                        Label("Sync Lock", systemImage: "lock.display")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                }

                HStack {
                    Text("Auto-Standby on Idle").font(.caption)
                    Spacer()
                    Picker("Idle", selection: $manager.standbyIdleMinutes) {
                        Text("Off").tag(0)
                        Text("2 min").tag(2)
                        Text("5 min").tag(5)
                        Text("10 min").tag(10)
                        Text("15 min").tag(15)
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    .font(.caption2)
                }

                Toggle("Auto-Sync Frame to macOS Lock Screen", isOn: $manager.autoSyncLockScreen)
                    .font(.caption)

                if !manager.lockSyncStatus.isEmpty {
                    Text(manager.lockSyncStatus)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            sectionBox(title: "Wallpaper Look & Filters") {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Dimming (Icon Readability)")
                            .font(.caption)
                        Spacer()
                        Text("\(Int(manager.dimAmount * 100))%")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $manager.dimAmount, in: 0...0.75)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Ambient Blur")
                            .font(.caption)
                        Spacer()
                        Text("\(Int(manager.blurAmount)) px")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $manager.blurAmount, in: 0...20, step: 1)
                }

                HStack(spacing: 6) {
                    Text("Tint")
                        .font(.caption)
                    Spacer()
                    ForEach(WallpaperTint.allCases) { t in
                        Button {
                            manager.wallpaperTint = t
                        } label: {
                            Circle()
                                .fill(swatchColor(for: t))
                                .frame(width: 16, height: 16)
                                .overlay(
                                    Circle().stroke(
                                        manager.wallpaperTint == t ? Color.white : Color.primary.opacity(0.2),
                                        lineWidth: manager.wallpaperTint == t ? 2 : 1
                                    )
                                )
                        }
                        .buttonStyle(.plain)
                        .help(t.rawValue)
                    }
                }
            }

            sectionBox(title: "Auto-Scheduler & Playlists") {
                Picker("Mode", selection: $manager.scheduleMode) {
                    ForEach(ScheduleMode.allCases) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                if manager.scheduleMode == .dayNight {
                    Picker("Day (6am–6pm)", selection: $manager.dayWallpaperID) {
                        ForEach(manager.library) { item in
                            Text(item.name).tag(item.id)
                        }
                    }
                    .font(.caption)

                    Picker("Night (6pm–6am)", selection: $manager.nightWallpaperID) {
                        ForEach(manager.library) { item in
                            Text(item.name).tag(item.id)
                        }
                    }
                    .font(.caption)
                } else if manager.scheduleMode == .shuffle {
                    HStack {
                        Picker("Every", selection: $manager.shuffleMinutes) {
                            Text("5 min").tag(5)
                            Text("15 min").tag(15)
                            Text("30 min").tag(30)
                            Text("60 min").tag(60)
                        }
                        .font(.caption)
                        Button("Shuffle Now") {
                            manager.evaluateSchedule(forceShuffle: true)
                        }
                        .font(.caption2)
                        .buttonStyle(.bordered)
                    }
                }
            }

            sectionBox(title: "Curated Wallpaper Packs") {
                ForEach(BuiltInWallpapers.curatedPacks) { pack in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(colorFromHex(pack.accentHex).gradient)
                            .frame(width: 24, height: 24)
                            .overlay(Image(systemName: "sparkles").font(.system(size: 10)).foregroundStyle(.white))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(pack.title)
                                .font(.caption.weight(.semibold))
                            Text(pack.subtitle)
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button(manager.installedPackIDs.contains(pack.id) ? "Applied" : "Apply") {
                            manager.applyCuratedPack(pack)
                        }
                        .font(.caption2)
                        .buttonStyle(.bordered)
                    }
                }
            }

            // Playback, Displays & Energy
            sectionBox(title: "Playback & Energy") {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Speed").font(.caption)
                        Spacer()
                        Text(String(format: "%.1fx", manager.playbackSpeed))
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $manager.playbackSpeed, in: 0.4...2.0, step: 0.1)
                }

                if manager.currentWallpaper.kind == .localVideo || manager.currentWallpaper.kind == .bundledVideo {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Video Audio").font(.caption)
                            Spacer()
                            Text(manager.volume <= 0.01 ? "Muted" : "\(Int(manager.volume * 100))%")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $manager.volume, in: 0...1)
                    }
                }

                Toggle("Pause on Fullscreen App", isOn: $manager.pauseOnFullscreenApp)
                    .font(.caption)
                Toggle("Pause on Battery Power", isOn: $manager.pauseOnBattery)
                    .font(.caption)
                Toggle("Launch at Login", isOn: $manager.launchAtLogin)
                    .font(.caption)
                Toggle("All Connected Displays (\(manager.connectedDisplayCount))", isOn: $manager.spanAllDisplays)
                    .font(.caption)
            }
        }
    }

    // MARK: - Reusable Section Helper
    private func sectionBox<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 8) {
                content()
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 11))
        }
    }

    private var footerBar: some View {
        HStack {
            Text("v1.0")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            Button("Quit") {
                NSApp.terminate(nil)
            }
            .font(.caption)
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var webWallpaperSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Add Interactive Web Scene")
                    .font(.headline)
                Spacer()
                Button("Cancel") { showingWebSheet = false }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
            }

            TextField("Scene Name (e.g. Shadertoy)", text: $webNameInput)
                .textFieldStyle(.roundedBorder)

            TextField("https://...", text: $webURLInput)
                .textFieldStyle(.roundedBorder)

            if let webError {
                Text(webError)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                Spacer()
                Button("Add & Apply") {
                    if manager.addWebWallpaper(name: webNameInput, urlString: webURLInput) {
                        webNameInput = ""
                        webURLInput = ""
                        webError = nil
                        showingWebSheet = false
                    } else {
                        webError = "Please enter a valid http:// or https:// URL."
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.indigo)
            }
        }
        .padding(18)
        .frame(width: 330)
    }

    private func swatchColor(for tint: WallpaperTint) -> Color {
        switch tint {
        case .none: return .gray.opacity(0.35)
        case .cyan: return .cyan
        case .purple: return .purple
        case .rose: return .pink
        case .amber: return .orange
        case .emerald: return .green
        }
    }

    private func colorFromHex(_ hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b)
    }
}
