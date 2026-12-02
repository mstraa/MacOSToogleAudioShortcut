# ToggleAudio

A tiny macOS menu bar app that **switches the audio output between two favorite devices** with a global keyboard shortcut (**F10** by default).

No dependencies: about 500 lines of Swift on top of CoreAudio, and that's it.

## Features

- ⇄ **Menu bar icon**, no Dock icon.
- 🎧 **Two favorites** picked from the available outputs (speakers, Bluetooth headphones, USB interface, HDMI…).
- ⌨️ **Configurable global shortcut**: F10 by default, any key from F1 to F20, or a combination with ⌘ / ⌥ / ⌃.
- 💬 **Small on-screen bubble** showing the active output after each switch (can be turned off).
- 🔔 **System sounds** follow the main output (can be turned off).
- 🚀 **Launch at login** (macOS 13+).
- 🔌 Favorites are stored by **hardware UID**: disconnected headphones stay a favorite and work again as soon as they reconnect.
- 🔒 **No Accessibility permission** required.
- 🌍 **English or French** interface, following the system language.

## How it works

| Current output | What the shortcut does |
|---|---|
| Favorite 1 | switches to Favorite 2 |
| Favorite 2 | switches to Favorite 1 |
| Anything else | switches to Favorite 1 |
| Target favorite is disconnected | beeps and shows "… is not available" |

Under the hood:

- **CoreAudio** (`AudioObjectGetPropertyData` / `AudioObjectSetPropertyData`) lists output devices and sets `kAudioHardwarePropertyDefaultOutputDevice` (and `DefaultSystemOutputDevice`).
- **Carbon `RegisterEventHotKey`** handles the global shortcut. It is macOS's long-standing hotkey API and does not need the Accessibility permission.
- **AppKit** powers the menu, the shortcut recorder window and the bubble.
- **ServiceManagement** (`SMAppService`) handles launch at login.
- Settings live in `UserDefaults` (domain `com.mstraa.ToggleAudio`).

> The interface is in English, or in French when macOS's preferred language is French.

## Requirements

- macOS 12 Monterey or later (Apple Silicon or Intel).
- Xcode Command Line Tools (full Xcode is not needed):

```bash
xcode-select --install
```

## Build and install

```bash
git clone https://github.com/mstraa/MacOSToogleAudioShortcut.git
cd MacOSToogleAudioShortcut
./build.sh --install
```

- `./build.sh` only builds, into `build/ToggleAudio.app`.
- `./build.sh --install` builds, copies the app to `/Applications` and launches it (replacing any running copy).

There is no Xcode project: the script calls `swiftc` directly, assembles the `.app` bundle with `Info.plist`, and signs it locally (ad hoc). If macOS blocks the app on first launch, right-click it and choose **Open**.

## Usage

Click the ⇄ icon in the menu bar:

1. **Favorite 1** and **Favorite 2**: pick your two outputs. On first launch, the current output automatically becomes Favorite 1.
2. Press **F10** to switch.
3. **Change shortcut…**: a window opens, press the new combination (Esc to cancel).
4. **Choose output**: pick any output directly, without going through the favorites.
5. Options: include system sounds, show the on-screen bubble, launch at login.

### ⚠️ F10 on an Apple keyboard

By default, the F10 key on an Apple keyboard sends "Mute", not "F10". Either:

- press **fn + F10**,
- or enable *System Settings → Keyboard → Keyboard Shortcuts… → Function Keys → Use F1, F2, etc. keys as standard function keys*.

Also remove F10 from any other app that already uses it, otherwise the shortcut won't be available.

## Project layout

```
.
├── build.sh                    # builds, bundles and signs the app (+ --install)
├── Info.plist                  # agent app (LSUIElement), macOS 12+
└── Sources/
    ├── main.swift              # NSApplication entry point
    ├── AppDelegate.swift       # menu, settings, toggle logic
    ├── AudioManager.swift      # CoreAudio: list / read / set the output
    ├── HotKey.swift            # Carbon global hotkey + key display names
    ├── ShortcutRecorder.swift  # window that records a new shortcut
    ├── HUD.swift               # on-screen confirmation bubble
    └── L10n.swift              # English / French strings
```

## Uninstall

```bash
pkill -x ToggleAudio; rm -rf /Applications/ToggleAudio.app
defaults delete com.mstraa.ToggleAudio   # optional: wipes the settings
```

If you enabled launch at login, untick it in the menu before deleting the app (or remove it in *System Settings → General → Login Items*).
