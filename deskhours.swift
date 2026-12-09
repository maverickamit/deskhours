import Cocoa
import SwiftUI

let idleLimit = 120.0  // seconds without mouse/keyboard input before time stops counting
let tick = 10.0

// Named store so the .app (which has a bundle ID) and a bare build share the same data.
let store = UserDefaults(suiteName: "deskhours")!
let keyFmt = DateFormatter()
keyFmt.dateFormat = "yyyy-MM-dd"
let dayFmt = DateFormatter()
dayFmt.dateFormat = "EEE d"

struct Setting { let key: String; let title: String; let choices: [(String, Int)] }
let settings = [
    Setting(key: "menuBarStyle", title: "Menu bar", choices: [("Icon and time", 0), ("Time only", 1), ("Icon only", 2)]),
    Setting(key: "timeFormat", title: "Time format", choices: [("3h 12m", 0), ("3:12", 1)]),
    Setting(key: "barColour", title: "Bar colour", choices: [("Accent", 0), ("Green", 1), ("Blue", 2), ("Orange", 3), ("Purple", 4)]),
]
store.register(defaults: ["historyDays": 7, "trackApps": true])
let maxHistoryDays = 90  // more bars than this don't fit the panel
let barColours: [Color] = [.accentColor, .green, .blue, .orange, .purple]

func fmtTime(_ s: Double) -> String {
    let m = Int(s) / 60
    if store.integer(forKey: "timeFormat") == 1 { return String(format: "%d:%02d", m / 60, m % 60) }
    if m < 60 { return "\(m)m" }
    return m % 60 == 0 ? "\(m / 60)h" : "\(m / 60)h \(m % 60)m"
}

struct Day { let label: String; let secs: Double }
struct AppUse { let name: String; let icon: NSImage; let secs: Double }

// Apps are stored by bundle ID; resolve the name and icon from the installed app.
func appUse(_ id: String, _ secs: Double) -> AppUse {
    guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else {
        return AppUse(name: id, icon: NSImage(systemSymbolName: "app", accessibilityDescription: nil)!, secs: secs)
    }
    return AppUse(name: url.deletingPathExtension().lastPathComponent, icon: NSWorkspace.shared.icon(forFile: url.path), secs: secs)
}

struct Bar: View {
    let fraction: Double
    let colour: Color
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule().fill(colour).frame(width: fraction > 0 ? max(6, g.size.width * min(fraction, 1)) : 0)
            }
        }.frame(height: 6)
    }
}

struct UsageView: View {
    let days: [Day]  // newest first
    let apps: [AppUse]  // today's top apps, most used first
    let colour: Color
    let goal: Double  // seconds, 0 when off

    var reached: Bool { goal > 0 && (days.first?.secs ?? 0) >= goal }
    var peak: Double { max(days.map(\.secs).max() ?? 0, goal, 3600) }
    func barColour(_ i: Int) -> Color { i == 0 ? (reached ? .green : colour) : colour.opacity(0.45) }

    var body: some View {
        let today = days.first?.secs ?? 0
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Today").font(.caption).foregroundStyle(.secondary)
                    Text(fmtTime(today)).font(.system(size: 28, weight: .semibold, design: .rounded)).monospacedDigit()
                    if goal > 0 {
                        Text(reached ? "Goal reached" : "of \(fmtTime(goal)) goal").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if goal > 0 {
                    ZStack {
                        Circle().stroke(.quaternary, lineWidth: 6)
                        Circle().trim(from: 0, to: min(today / goal, 1))
                            .stroke(reached ? Color.green : colour, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("\(Int(today / goal * 100))%").font(.caption.weight(.semibold)).monospacedDigit()
                    }
                    .frame(width: 56, height: 56)
                }
            }
            if !apps.isEmpty {
                Divider()
                topApps
                Divider()
            }
            if days.count > 14 { columns } else { rows }
        }
        .padding(.horizontal, 16).padding(.vertical, 12).frame(width: 270)
    }

    var topApps: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Top apps").font(.caption).foregroundStyle(.secondary)
            ForEach(apps.indices, id: \.self) { i in
                HStack(spacing: 8) {
                    Image(nsImage: apps[i].icon).resizable().frame(width: 16, height: 16)
                    Text(apps[i].name).font(.caption).lineLimit(1).truncationMode(.tail).frame(width: 84, alignment: .leading)
                    Bar(fraction: apps[i].secs / apps[0].secs, colour: colour)
                    Text(fmtTime(apps[i].secs)).font(.caption).monospacedDigit().frame(width: 50, alignment: .trailing)
                }
            }
        }
    }

    var rows: some View {
        VStack(spacing: 7) {
            ForEach(days.indices, id: \.self) { i in
                HStack(spacing: 10) {
                    Text(days[i].label).font(.caption).foregroundStyle(.secondary).frame(width: 46, alignment: .leading)
                    Bar(fraction: days[i].secs / peak, colour: barColour(i))
                    Text(fmtTime(days[i].secs)).font(.caption).monospacedDigit().frame(width: 50, alignment: .trailing)
                }
            }
        }
    }

    var columns: some View {
        VStack(spacing: 4) {
            HStack(alignment: .bottom, spacing: days.count > 45 ? 1 : 2) {
                ForEach(Array(days.indices.reversed()), id: \.self) { i in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(days[i].secs > 0 ? barColour(i) : Color.secondary.opacity(0.2))
                        .frame(height: max(3, 64 * days[i].secs / peak))
                }
            }
            .frame(height: 64, alignment: .bottom)
            .overlay(alignment: .bottom) {
                if goal > 0 {
                    Rectangle().fill(Color.secondary.opacity(0.6)).frame(height: 1).offset(y: -64 * goal / peak)
                }
            }
            HStack { Text(days.last?.label ?? ""); Spacer(); Text("Today") }.font(.caption2).foregroundStyle(.secondary)
        }
    }
}

struct SettingRow: View {
    let setting: Setting
    @AppStorage var value: Int
    init(_ setting: Setting) {
        self.setting = setting
        _value = AppStorage(wrappedValue: 0, setting.key, store: store)
    }
    var body: some View {
        Picker(setting.title, selection: $value) {
            ForEach(setting.choices, id: \.1) { Text($0.0).tag($0.1) }
        }
    }
}

struct SettingsView: View {
    @AppStorage("historyDays", store: store) var historyDays = 7
    @AppStorage("dailyGoalHours", store: store) var goalHours = 0.0
    @AppStorage("trackApps", store: store) var trackApps = true
    var body: some View {
        Form {
            TextField("History (days)", value: Binding(get: { historyDays }, set: { historyDays = min(max($0, 1), maxHistoryDays) }), format: .number)
            TextField("Daily goal (hours)", value: Binding(get: { goalHours }, set: { goalHours = max($0, 0) }), format: .number)
            Text("History: 1 to \(maxHistoryDays) days. Set the goal to 0 to turn it off.").font(.caption).foregroundStyle(.secondary)
            ForEach(settings, id: \.key) { SettingRow($0) }
            Toggle("Track time per app", isOn: $trackApps)
        }
        .padding(20).frame(width: 320)
    }
}

// Start at login: a per-user LaunchAgent pointing at this binary, rewritten each launch so it follows the binary if moved.
let agent = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/local.deskhours.plist")
_ = (["Label": "local.deskhours", "ProgramArguments": [Bundle.main.executablePath!], "RunAtLoad": true] as NSDictionary)
    .write(to: agent, atomically: true)

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
// Keep the timer on schedule (no App Nap) while still letting the Mac sleep.
let activity = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Usage tracking")

let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
let icon = NSImage(systemSymbolName: "laptopcomputer", accessibilityDescription: "deskhours")
item.button?.imagePosition = .imageLeading
item.button?.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)

let settingsWindow = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
settingsWindow.title = "deskhours Settings"
settingsWindow.styleMask = [.titled, .closable]
settingsWindow.isReleasedWhenClosed = false
settingsWindow.center()

final class Actions: NSObject {
    @objc func openSettings() {
        if #available(macOS 14, *) { NSApp.activate() } else { NSApp.activate(ignoringOtherApps: true) }
        settingsWindow.makeKeyAndOrderFront(nil)
    }
}
let actions = Actions()

let panel = NSHostingView(rootView: UsageView(days: [], apps: [], colour: .accentColor, goal: 0))
let menu = NSMenu()
let panelItem = NSMenuItem()
panelItem.view = panel
menu.addItem(panelItem)
menu.addItem(.separator())
menu.addItem(withTitle: "Settings…", action: #selector(Actions.openSettings), keyEquivalent: ",").target = actions
menu.addItem(withTitle: "Quit deskhours", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
item.menu = menu

func refresh() {
    let days = (0..<min(max(store.integer(forKey: "historyDays"), 1), maxHistoryDays)).map { d -> Day in
        let date = Calendar.current.date(byAdding: .day, value: -d, to: Date())!
        return Day(label: d == 0 ? "Today" : dayFmt.string(from: date), secs: store.double(forKey: keyFmt.string(from: date)))
    }
    let todayApps = store.dictionary(forKey: "apps." + keyFmt.string(from: Date())) as? [String: Double] ?? [:]
    let apps = store.bool(forKey: "trackApps")
        ? todayApps.sorted { $0.value > $1.value }.prefix(5).map { appUse($0.key, $0.value) }
        : []
    let style = store.integer(forKey: "menuBarStyle")
    item.button?.image = style == 1 ? nil : icon
    item.button?.title = style == 2 ? "" : (style == 0 ? " " : "") + fmtTime(days[0].secs)
    panel.rootView = UsageView(
        days: days,
        apps: apps,
        colour: barColours[store.integer(forKey: "barColour")],
        goal: max(store.double(forKey: "dailyGoalHours"), 0) * 3600
    )
    panel.frame.size = panel.fittingSize
}

Timer.scheduledTimer(withTimeInterval: tick, repeats: true) { _ in
    let anyInput = CGEventType(rawValue: ~0)!
    if CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput) < idleLimit {
        let today = keyFmt.string(from: Date())
        store.set(store.double(forKey: today) + tick, forKey: today)
        if store.bool(forKey: "trackApps"), let front = NSWorkspace.shared.frontmostApplication,
           front.processIdentifier != getpid() {
            var apps = store.dictionary(forKey: "apps." + today) as? [String: Double] ?? [:]
            apps[front.bundleIdentifier ?? front.localizedName ?? "Unknown", default: 0] += tick
            store.set(apps, forKey: "apps." + today)
        }
    }
    refresh()
}
// Settings window writes straight to UserDefaults; redraw on any change.
NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { _ in refresh() }
refresh()
app.run()
