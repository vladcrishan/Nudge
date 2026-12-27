# Nudge

<p align="center">
  <img width="200" height="200" alt="Nudge icon" src="assets/icon.png" />
  <br/>
  <i>Move and resize windows on macOS with a modifier and a mouse drag</i>
</p>

## Features

* Move and resize the window under the pointer with a modifier + mouse button
* Native cursor feedback: open hand while ⌃⌘ is held over a window, closed hand while dragging, resize cursor while resizing
* Smart resizing with quadrants
* Focus on window
* Ignore custom apps
* Launch at login
* Hide menu bar icon

## Install

There are no prebuilt downloads, so you build Nudge from source.

Requirements: macOS 13 or later, and Xcode 26 or later (the app icon uses the Icon Composer format).

1. Clone the repo:

   ```bash
   git clone https://github.com/vladcrishan/Nudge.git
   cd Nudge
   ```

2. Build a Release copy and install it to `/Applications`. This quits a running Nudge, replaces it, and opens the new one:

   ```bash
   make install
   ```

3. Grant Accessibility access. On first launch Nudge shows **Permissions Required**: click **Grant Access**, then turn on **Nudge** in System Settings → Privacy & Security → Accessibility. Nudge can't move or resize windows without it.

4. Optional: open Nudge's menu bar icon → Settings to choose your shortcuts and turn on **Launch at login**.

**To update:** `git pull`, then `make install` again. The build is not signed with a developer certificate, so macOS treats each new build as a different app. If Nudge stops responding after an update, remove it from the Accessibility list with the **−** button, add `/Applications/Nudge.app` again, and restart Nudge. Or reset the entry from the terminal:

```bash
tccutil reset Accessibility app.nudge.Nudge
```

**To uninstall:** quit Nudge from its menu bar icon, delete `/Applications/Nudge.app`, and run the `tccutil` command above.

## Build and run

```bash
make run    # build the Debug app and open it
make test   # run the unit tests
```

Local Debug builds use a separate app identity (`Nudge Dev` / `app.nudge.Nudge.dev`), so they can coexist with a Release build without sharing the same Accessibility permission entry.

Builds are not signed (`CODE_SIGNING_ALLOWED=NO`), so macOS asks for Accessibility again after each rebuild. Reset the stale entry with:

```bash
tccutil reset Accessibility app.nudge.Nudge.dev
```

Nudge has no auto-updater.

## Icons

* App icon: `assets/AppIcon.icon` (Icon Composer). Its layers are generated from `assets/Nudge-Black-Sapphire.svg`:

  ```bash
  swift scripts/generate-app-icon.swift
  ```

* Menu bar icons: vector template PDFs generated from `assets/menubar/*.svg`:

  ```bash
  swift scripts/generate-menubar-icons.swift
  ```

## Credits

Nudge is a fork of [SwiftShift](https://github.com/pablopunk/SwiftShift) by [Pablo Varela](https://github.com/pablopunk), used under the MIT License. See `LICENSE`.

## License

MIT License
