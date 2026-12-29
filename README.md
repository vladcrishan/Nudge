# Nudge

<p align="center">
  <img width="200" height="200" alt="Nudge icon" src="assets/icon.png" />
  <br/>
  <i>Move and resize windows on macOS with ⌃⌘ and the mouse</i>
</p>

## How it works

macOS can move a window when you hold ⌃⌘ and drag anywhere inside it, but it gives no sign that the gesture is ready or active. Nudge adds that sign, and a matching ⌃⌘ + right-drag that resizes.

| Hover | Move | Resize |
| :---: | :---: | :---: |
| ![Holding ⌃⌘ over a window shows an open hand](assets/screenshots/hover.png) | ![Dragging with ⌃⌘ held moves the window and shows a closed hand](assets/screenshots/move.png) | ![Right-dragging with ⌃⌘ held resizes the window and shows a resize cursor](assets/screenshots/resize.png) |
| Hold ⌃⌘ over any window: the pointer turns into an open hand. | Drag: the window follows a closed hand. | Right-drag: the window's bottom-right corner follows the pointer. |

macOS moves the window itself; Nudge only draws the cursor for that. Nudge does the resizing. A plain ⌃⌘ + right-click without a drag still reaches the app.

### Turn on the ⌃⌘ window drag

The drag has no switch in System Settings, so it's turned on with a terminal command. Without it, only resizing works. In Nudge's menu, choose **Turn On Window Drag in Terminal…**, or run it yourself:

```bash
defaults write -g NSWindowShouldDragOnGesture -bool true
```

Apps that are already open may need a restart to pick it up. To turn it off again:

```bash
defaults delete -g NSWindowShouldDragOnGesture
```

## Menu

The top of the menu shows whether Nudge has Accessibility access and whether the ⌃⌘ window drag is on. If something is missing, the menu item to fix it is right below. Then come the two shortcuts: ⌃⌘ + left-click drag to move a window, ⌃⌘ + right-click drag to resize it.

* **Enabled**: turn the cursors and resizing on or off
* **Launch at Login**
* **Ignored Apps**: apps that don't get the hand cursor or resizing. Click one to remove it, or choose **Add App…**
* **Menu Bar Icon**: outlined, filled or hidden. To bring back a hidden icon, open Nudge again from Applications

A few games and screen overlays are ignored by default (Minecraft, League of Legends, HazeOver, CleanShot X). macOS still lets you drag the windows of an ignored app.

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

   Then drag **Nudge.app** into **Applications** in the Finder sidebar. If an older Nudge is there, quit it first (menu bar icon → **Quit Nudge**) and choose **Replace**.

   Or do it from the terminal:

   ```bash
   ditto build/Release/Nudge.app /Applications/Nudge.app
   ```

4. Open **Nudge** from Applications. It runs in the menu bar, with no Dock icon.

5. Click the menu bar icon → **Allow Accessibility Access…**, then turn on **Nudge** in System Settings → Privacy & Security → Accessibility. macOS requires it for noticing ⌃⌘ while another app is in front, and for resizing windows.

6. If the menu shows **⌃⌘ Window Drag** as off, choose **Turn On Window Drag in Terminal…** ([details](#turn-on-the--window-drag)).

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

## Credits

Nudge is a fork of [SwiftShift](https://github.com/pablopunk/SwiftShift) by [Pablo Varela](https://github.com/pablopunk), used under the MIT License. See `LICENSE`.

## License

MIT License
