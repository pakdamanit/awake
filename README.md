# Dusk

Dusk is a macOS menu bar app for keeping your Mac awake, setting sleep timers and scheduling sleep once, daily or on weekdays.

## Build and run

On macOS 14 or later with Xcode command line tools installed, run the following from the project directory.

```sh
bash build.sh
open Dusk.app
```

## Controls

- **⌃⌥⌘D** opens Dusk.
- **⌃⌥⌘A** toggles Keep Awake.
- **⌃⌥⌘B** toggles Blackout.
- **Sleep now** asks for confirmation before sleeping. If Dusk is preventing sleep, choose **Sleep Anyway** to override it. Scheduled sleep runs automatically.

Closed-lid mode requires AC power and administrator approval. It changes the system sleep setting. Keep your Mac ventilated and check the setting after an unexpected shutdown.
