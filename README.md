# Switch Panel

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

A native Pomodoro timer and seven Mac controls in one menu bar panel. Start a focus session, hide desktop clutter for the duration, and harvest a pixel tomato when time’s up.

![Switch Panel showing the focus timer and Mac controls, a tomato harvest, and a break](docs/images/en.png)

## A quieter desktop for 25 minutes

Turn on **Keep Mac awake during focus** and **Hide desktop icons during focus** in Settings → Pomodoro. Now one click on ▶ clears the desktop and keeps your screen on while you work. Pause or finish, and Switch Panel releases the sleep prevention and brings back the icons it hid. Changing icon visibility restarts Finder.

The seven controls also work independently: Dark Mode, Hide Desktop Icons, Keep Awake, Low Power Mode, Screen Cleaning, Empty Trash, and Lock Screen. The standalone Keep Awake switch remembers its setting across launches.

## Your first session

1. Click the stacked cards in the menu bar. Switch Panel has no Dock icon. Start a **25-minute focus session** and follow the countdown in the menu bar. You can pause and resume, even after relaunching the app.
2. Finish a session to collect a tomato, occasionally a golden one. Take a **5-minute break** or start another session. Every fourth completed session of the day earns a **15-minute break**.
3. Check today’s focus minutes in the panel. Open **Settings** to browse your harvest history, adjust future sessions and breaks, or hide the countdown. The timer and history are saved locally.

Drag controls in Settings to reorder them. Uncheck one to hide it without changing its state. **Open at Login** stays at the bottom of the panel.

**Language:** Switch Panel follows macOS by default. Use the **Language** menu at the bottom of Settings to choose English, 简体中文, 繁體中文, 日本語, or 한국어. Switch Panel remembers your choice and applies it immediately. macOS still controls the language of system dialogs.

## Tomato Island

![Fishing, a coastal drive, and a decorated Tomato Island](docs/images/island-en.png)

Choose **Fish** or **Drive** next to **Focus** in the menu bar panel. Neither requires a focus session. Pick 5 minutes, 15 minutes, or no limit. Fish automatically join your island’s pond, and each drive brings back a postcard. Trade tomatoes for decorations without losing your focus history.

Switching modes pauses the current timer. Click the pin to keep the scene on your desktop. With no time limit, you get a fish or a postcard every five minutes.

The island follows your Mac’s clock by default, with weather sync off. In **My Island → Weather**, choose a city or use your current location to sync weather, sunrise, and sunset. Switch Panel rounds your location to the nearest 0.1° before sending it to [Open-Meteo](https://open-meteo.com/). It uses Open-Meteo to search cities (place names from [GeoNames](https://www.geonames.org/)) and refresh model estimates of current weather about every 15 minutes. Open-Meteo’s free API is for noncommercial use only.

## Permissions and safety

- **Empty Trash** asks Finder to permanently delete the contents of the Trash. Check first: the switch resets, but that does **not** undo deletion. Requires Automation access to Finder.
- **Screen Cleaning** covers all displays in black. Click anywhere or press Esc to exit. It does **not** lock your Mac. Use **Lock Screen** instead when stepping away (Accessibility access to send ⌃⌘Q).
- **Dark Mode** can turn off automatic appearance. It uses private SkyLight APIs first; the AppleScript fallback may require Automation access to System Events. Set Chrome to follow the system appearance if needed.
- **Low Power Mode** is available when `pmset -g` reports `lowpowermode`. Changes apply to all power sources via `pmset -a` and may require administrator approval. The app caches authorization until quit.

## Build and test

Requires macOS 13+, Xcode 15+ (Swift 5.9), and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
git clone https://github.com/sakuraity/switchpanel.git
cd switchpanel
make generate
open SwitchPanel.xcodeproj
```

Press ⌘R in Xcode to run. From the command line, `make build` builds Debug and `make test` runs unit tests. Both regenerate the project.

This local build (`dev.kangyuan.switchpanel`) runs without App Sandbox. Review private API use before Mac App Store distribution. Use a consistent development signing identity to retain macOS permissions (TCC). Test login items (`SMAppService`) from `/Applications` or `~/Applications`, not DerivedData.

## License

[MIT](LICENSE) © 2026 Kangyuan Chan (Sakuraity)
