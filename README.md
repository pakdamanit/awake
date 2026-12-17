<div align="center">
  <img src="Artwork/Awake.png" width="116" alt="Awake sunrise icon">
  <h1>Awake</h1>
  <p>Keep your Mac awake through a long download, then let it sleep on your schedule.</p>
  <p><strong>macOS 14+</strong> · SwiftUI · Menu bar app</p>
</div>

## Screenshots

<div align="center">
  <img src="Artwork/Panel.png" width="46%" align="top" alt="Timer set to 30 minutes with normal sleep enabled">
  <img src="Artwork/Schedule.png" width="46%" align="top" alt="Schedule showing a daily bedtime of 23:30 with Keep awake enabled">
</div>

## ☀️ Choose what stays awake

- **Keep awake** prevents idle sleep while your Mac works. The display can still turn off.
- **Keep display on** keeps the screen visible during a demo or presentation.
- **Blackout** covers your displays with black windows. Press ⌃⌥⌘B again to bring them back.

The menu bar shows an outlined sunrise for normal sleep, a bright sun when Awake is keeping your Mac up, and a clock when sleep is scheduled.

## 🌙 Wind down

**Timer** keeps your Mac awake for a set duration, then puts it to sleep. Pick 15 minutes, 30 minutes, an hour or two hours, or dial in a custom duration.

**Schedule** lets you choose a bedtime once, every day or on weekdays. Use the five-minute buttons for quick adjustments and check the next sleep time before saving. Choose **Edit** to change an active schedule or **Cancel** to remove it.

**Sleep now** asks for confirmation. If Awake is preventing sleep, choose **Sleep Anyway** to override it. Scheduled sleep runs automatically, so save your work before the deadline.

## ⌨️ Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| ⌃⌥⌘D | Open or close Awake |
| ⌃⌥⌘A | Toggle Keep awake |
| ⌃⌥⌘B | Toggle Blackout |

## 🔋 Power settings

Open **Settings** to start keeping your Mac awake when you plug it in and stop when you unplug it. **Battery protection** pauses Keep awake at 20% or less. You can also launch Awake at login.

<p align="center">
  <img src="Artwork/Settings.png" width="386" alt="Awake settings for battery protection, charger detection, closed-lid mode, launch at login and keyboard shortcuts">
</p>

> [!WARNING]
> Closed-lid mode requires AC power and administrator approval. It disables system sleep globally. Keep your Mac ventilated, turn this mode off before putting it in a bag and check the sleep setting after an unexpected shutdown.

## 🛠️ Build and run

Install the Xcode command line tools, then run these commands from the repository folder.

```sh
bash build.sh
open Awake.app
```

The app lives in the menu bar. Press **⌃⌥⌘D** to open it.
