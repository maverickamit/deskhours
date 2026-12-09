# deskhours

A tiny macOS menu bar app that shows how long you've actively used your Mac each day.

<img src="docs/screenshot.png" width="300" alt="deskhours menu bar panel showing today's active time, goal ring, top apps and the last 7 days">

It counts time only while you're using the Mac: if there has been no mouse, trackpad or keyboard input for 2 minutes, the clock stops. Sleep, a locked screen and walking away don't count.

- Today's active time in the menu bar (`45m`, `3h 12m`)
- Click for a history view of the last 1 to 90 days, with an optional daily goal ring
- Today's top 5 apps by active time (Chrome, Slack, VS Code...)
- Starts automatically at login
- No permissions needed, no network, all data stays on your Mac
- Settings window for history length, daily goal, menu bar style, time format and bar colour
- One Swift file, about 250 lines

## Requirements

macOS 13 (Ventura) or later, on Apple silicon or Intel.

## Install

1. Download `deskhours.zip` from the [latest release](https://github.com/maverickamit/deskhours/releases/latest).
2. Unzip it and drag `deskhours.app` into your **Applications** folder.
3. Open it. A laptop icon with today's time appears in the menu bar.

### First launch: "Apple could not verify deskhours"

deskhours isn't signed with a paid Apple Developer ID, so macOS blocks it the first time. To allow it, once:

1. Open deskhours and click **Done** on the warning.
2. Go to **System Settings → Privacy & Security**.
3. Scroll down to the message about deskhours and click **Open Anyway**, then confirm.

Or, from Terminal:

```sh
xattr -dr com.apple.quarantine /Applications/deskhours.app
```

### Start at login

On launch, deskhours registers itself to start at login using a LaunchAgent at `~/Library/LaunchAgents/local.deskhours.plist`. macOS may show a "Background item added" notification the first time.

## Update

Quit deskhours from its menu, download the latest release, replace `deskhours.app` in Applications, and open it. Your history and settings are kept.

## Build from source

Needs the Xcode Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/maverickamit/deskhours.git
cd deskhours
./build.sh 0.0.0-dev
cp -R build/deskhours.app /Applications/
open /Applications/deskhours.app
```

`build.sh` compiles for Apple silicon and Intel, generates the icon, and writes `build/deskhours.app` and `build/deskhours.zip`.

## How it works

Every 10 seconds the app asks macOS how long it has been since the last input event of any kind (key press, mouse move, click, scroll). If that is under 2 minutes, it adds 10 seconds to today's total.

With app tracking on, those 10 seconds also go to the app in front (for example Chrome), recorded by bundle ID. Only the app counts: it never sees window titles, tabs or URLs.

It never sees what you typed or clicked, only the time since the last input. That is why no Accessibility or Input Monitoring permission is needed.

Daily totals are stored as seconds per date in `~/Library/Preferences/deskhours.plist`, and per-app seconds under `apps.<date>`. To view them:

```sh
defaults read deskhours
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

These need a code change. Edit the constants at the top of `deskhours.swift`, then rebuild:

- `idleLimit`: seconds without input before time stops counting (default `120`). Raise it if you often watch videos or read without touching anything.
- `tick`: how often activity is checked, in seconds (default `10`).

## Uninstall

Quit deskhours from its menu, then:

```sh
rm ~/Library/LaunchAgents/local.deskhours.plist
defaults delete deskhours
rm -rf /Applications/deskhours.app
```

## Releasing

Push a version tag. GitHub Actions builds `deskhours.zip` and publishes it as a release:

```sh
git tag v1.0.0
git push origin v1.0.0
```

## License

[MIT](LICENSE)
