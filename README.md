# deskhours

A tiny macOS menu bar app that shows how long you've actively used your Mac each day.

It counts time only while you're using the Mac: if there has been no mouse, trackpad or keyboard input for 2 minutes, the clock stops. Sleep, a locked screen and walking away don't count.

- Today's active time in the menu bar (`45m`, `3h 12m`)
- Click for a history view of the last 1 to 90 days, with an optional daily goal ring
- Today's top 5 apps by active time (Chrome, Slack, VS Code...)
- Starts automatically at login
- No permissions needed, no network, all data stays on your Mac
- Settings window for history length, daily goal, menu bar style, time format and bar colour
- One Swift file, about 250 lines

## Requirements

- macOS 12 (Monterey) or later
- Xcode Command Line Tools, for `swiftc`. Install them with:

  ```sh
  xcode-select --install
  ```

## Install

```sh
git clone https://github.com/maverickamit/deskhours.git ~/deskhours
cd ~/deskhours
swiftc -O UsageBar.swift -o UsageBar
./UsageBar &
```

A laptop icon with today's time appears in the menu bar.

On launch the app registers itself to start at login, using a LaunchAgent at `~/Library/LaunchAgents/local.usagebar.plist` that points at the built `UsageBar` binary. macOS may show a "Background item added" notification the first time.

Keep the folder where you cloned it. If you move it, rebuild and launch it once from the new location so the login item follows.

## Update

Quit deskhours from its menu, then:

```sh
cd ~/deskhours
git pull
swiftc -O UsageBar.swift -o UsageBar
./UsageBar &
```

Your history is kept.

## How it works

Every 10 seconds the app asks macOS how long it has been since the last input event of any kind (key press, mouse move, click, scroll). If that is under 2 minutes, it adds 10 seconds to today's total.

With app tracking on, those 10 seconds also go to the app in front (for example Chrome), recorded by bundle ID. Only the app counts: it never sees window titles, tabs or URLs.

It never sees what you typed or clicked, only the time since the last input. That is why no Accessibility or Input Monitoring permission is needed.

Daily totals are stored as seconds per date in `~/Library/Preferences/UsageBar.plist`, and per-app seconds under `apps.<date>`. To view them:

```sh
defaults read UsageBar
```

## Settings

Click the menu bar icon, then **Settings…** (or press ⌘, while the menu is open). Changes apply immediately.

- **History (days)**: how many days to show, 1 to 90. Up to 14 days shows a bar per day; more shows a compact column chart.
- **Daily goal (hours)**: decimals are fine, such as `7.5`. When set, a ring next to today's total shows progress and turns green once you reach it. Set it to `0` to turn it off.
- **Menu bar**: icon and time, time only, or icon only.
- **Time format**: `3h 12m` or `3:12`.
- **Bar colour**: your system accent colour, green, blue, orange or purple.
- **Track time per app**: on by default. Turn it off to hide the Top apps section and stop recording app names.

Settings are saved alongside your daily totals.

## Configuration

These need a code change. Edit the constants at the top of `UsageBar.swift`, then rebuild:

- `idleLimit`: seconds without input before time stops counting (default `120`). Raise it if you often watch videos or read without touching anything.
- `tick`: how often activity is checked, in seconds (default `10`).

## Uninstall

Quit deskhours from its menu, then:

```sh
rm ~/Library/LaunchAgents/local.usagebar.plist
defaults delete UsageBar
rm -rf ~/deskhours
```

## License

[MIT](LICENSE)
