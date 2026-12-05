import Cocoa
import SwiftUI

let idleLimit = 120.0  // seconds without mouse/keyboard input before time stops counting
let tick = 10.0

let store = UserDefaults.standard
let keyFmt = DateFormatter()
keyFmt.dateFormat = "yyyy-MM-dd"
let dayFmt = DateFormatter()
dayFmt.dateFormat = "EEE"

func hm(_ s: Double) -> String {
    let m = Int(s) / 60
    if m < 60 { return "\(m)m" }
    return m % 60 == 0 ? "\(m / 60)h" : "\(m / 60)h \(m % 60)m"
}

struct Day { let label: String; let secs: Double }

struct UsageView: View {
    let days: [Day]
    var body: some View {
        let peak = max(days.map(\.secs).max() ?? 0, 3600)
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Today").font(.caption).foregroundStyle(.secondary)
                Text(hm(days[0].secs)).font(.system(size: 28, weight: .semibold, design: .rounded)).monospacedDigit()
            }
            VStack(spacing: 7) {
                ForEach(days.indices, id: \.self) { i in
                    HStack(spacing: 10) {
                        Text(days[i].label).font(.caption).foregroundStyle(.secondary).frame(width: 34, alignment: .leading)
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.quaternary)
                                Capsule().fill(i == 0 ? Color.accentColor : Color.secondary)
                                    .frame(width: days[i].secs > 0 ? max(6, g.size.width * days[i].secs / peak) : 0)
                            }
                        }.frame(height: 6)
                        Text(hm(days[i].secs)).font(.caption).monospacedDigit().frame(width: 50, alignment: .trailing)
                    }
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12).frame(width: 270)
    }
}

// Start at login: a per-user LaunchAgent pointing at this binary, rewritten each launch so it follows the binary if moved.
let agent = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/local.usagebar.plist")
_ = (["Label": "local.usagebar", "ProgramArguments": [Bundle.main.executablePath!], "RunAtLoad": true] as NSDictionary)
    .write(to: agent, atomically: true)

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
// Keep the timer on schedule (no App Nap) while still letting the Mac sleep.
let activity = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Usage tracking")

let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
item.button?.image = NSImage(systemSymbolName: "laptopcomputer", accessibilityDescription: "Usage")
item.button?.imagePosition = .imageLeading
item.button?.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)

let panel = NSHostingView(rootView: UsageView(days: []))
let menu = NSMenu()
let panelItem = NSMenuItem()
panelItem.view = panel
menu.addItem(panelItem)
menu.addItem(.separator())
menu.addItem(withTitle: "Quit UsageBar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
item.menu = menu

func refresh() {
    let days = (0..<7).map { d -> Day in
        let date = Calendar.current.date(byAdding: .day, value: -d, to: Date())!
        return Day(label: d == 0 ? "Today" : dayFmt.string(from: date), secs: store.double(forKey: keyFmt.string(from: date)))
    }
    item.button?.title = " " + hm(days[0].secs)
    panel.rootView = UsageView(days: days)
    panel.frame.size = panel.fittingSize
}

Timer.scheduledTimer(withTimeInterval: tick, repeats: true) { _ in
    let anyInput = CGEventType(rawValue: ~0)!
    if CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput) < idleLimit {
        let today = keyFmt.string(from: Date())
        store.set(store.double(forKey: today) + tick, forKey: today)
    }
    refresh()
}
refresh()
app.run()
