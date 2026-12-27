# Nudge

<p align="center">
  <img width="200" height="200" alt="Nudge icon" src="assets/icon.png" />
  <br/>
  <i>Move and resize windows on macOS with a modifier and a mouse drag</i>
</p>

## How it works

| Hover | Move | Resize |
| :---: | :---: | :---: |
| ![Holding ⌃⌘ over a window shows an open hand](assets/screenshots/hover.png) | ![Dragging with the move shortcut moves the window and shows a closed hand](assets/screenshots/move.png) | ![Dragging with the resize shortcut resizes the window and shows a resize cursor](assets/screenshots/resize.png) |
| Hold ⌃⌘ over any window: the pointer turns into an open hand. | Drag with your move shortcut (or ⌃⌘): the window follows a closed hand. | Use your resize shortcut and drag: the window grows or shrinks under a resize cursor. |

The ⌃⌘ open hand appears when macOS's own ⌃⌘ window drag is turned on:

```bash
defaults write -g NSWindowShouldDragOnGesture -bool true
```

Log out and back in for apps to pick it up. The illustrations are drawn with placeholder windows by `swift scripts/generate-readme-screenshots.swift`.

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

2. Build the app:

   ```bash
   make release
   ```

   The app is created at `build/Release/Nudge.app` inside the cloned `Nudge` folder.

3. Move it into Applications. Open the build folder in Finder:

   ```bash
   open build/Release
   ```

   Then drag **Nudge.app** into **Applications** in the Finder sidebar. If an older Nudge is there, quit it first (menu bar icon → **Quit**) and choose **Replace**.

   Or do it from the terminal:

   ```bash
   ditto build/Release/Nudge.app /Applications/Nudge.app
   ```

4. Open **Nudge** from Applications. It runs in the menu bar, with no Dock icon.

5. Grant Accessibility access. On first launch Nudge shows **Permissions Required**: click **Grant Access**, then turn on **Nudge** in System Settings → Privacy & Security → Accessibility. Nudge can't move or resize windows without it.

6. Optional: open Nudge's menu bar icon → **Settings** to choose your shortcuts and turn on **Launch at login**.

Shortcut: `make install` does steps 2–4 in one go. It quits a running Nudge, replaces `/Applications/Nudge.app`, and opens the new one.

**To update:** `git pull`, then repeat steps 2–4 (or run `make install`). The build is not signed with a developer certificate, so macOS treats each new build as a different app. If Nudge stops responding after an update, remove it from the Accessibility list with the **−** button, add `/Applications/Nudge.app` again, and restart Nudge. Or reset the entry from the terminal:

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
