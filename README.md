# deskhours

Tiny macOS menu bar app that shows how long you've actively used your Mac each day (mouse/keyboard activity, 2 min idle cutoff), with a 7-day view.

```sh
swiftc -O UsageBar.swift -o UsageBar && ./UsageBar &
```

Starts at login via `~/Library/LaunchAgents/local.usagebar.plist` (written on each launch). Daily totals live in `~/Library/Preferences/UsageBar.plist`.
