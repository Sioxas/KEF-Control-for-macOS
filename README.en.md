# KEF Control for macOS

[简体中文](README.md) · **English**

Adjust the volume, mute your KEF speakers, and switch inputs from the Mac menu bar. The app uses SwiftUI and AppKit and connects directly to your speakers over the local network. It requires no account or third-party runtime.

<p align="center">
  <img src="docs/panel-en.png" width="344" alt="KEF Control connected to an LSX II named Study, with volume at 32 and USB-C selected">
</p>

## Download and install

**[Download v1.1 for Apple silicon and Intel Macs](https://github.com/Sioxas/KEF-Control-for-macOS/releases/download/v1.1/KEF-Control-v1.1-macOS-universal.zip)** · [Release notes and SHA-256 checksum](https://github.com/Sioxas/KEF-Control-for-macOS/releases/tag/v1.1)

Requires macOS 14 or later. The universal app has been tested on Apple silicon. Unzip the download, drag `KEF Control.app` to Applications, and open it.

The app is signed locally with an ad hoc signature and has not been notarized by Apple. macOS may block it on first launch. You can also [build it from source](#build-from-source).

## Choose a language

The app follows your macOS language preferences by default. Click the speaker pair in the menu bar, then the gear in the upper-right corner. Select **System**, **English**, or **简体中文** at the bottom. The change takes effect immediately and persists across launches. You can also choose a language on the connection screen before connecting to a speaker.

Speaker names appear as configured on the device. macOS controls the language of system permission prompts.

## Build from source

Install Xcode or the Command Line Tools with a Swift compiler. If needed, run `xcode-select --install` first. The build has been tested with Swift 6.2.1 on macOS 26.1 on Apple silicon.

```sh
git clone https://github.com/Sioxas/KEF-Control-for-macOS.git
cd KEF-Control-for-macOS
./build.sh
open "build/KEF Control.app"
```

The script builds for your Mac’s architecture by default. Use `UNIVERSAL=1 ./build.sh` to include both Apple silicon and Intel. Both options write the app to `build/KEF Control.app`.

## Connect and control your speakers

1. Connect your Mac and speakers to the same local network. Allow Local Network access if macOS asks.
2. On first launch, the app connects to the first speaker it discovers. It remembers the last successful connection. Click the gear to choose another speaker or enter an IPv4 address or a hostname ending in `.local`.
3. Click the speaker pair in the menu bar to open the panel. Drag the slider to adjust volume, click the speaker icon to mute or unmute, or select an input. The active input is highlighted in copper.

| Action | Shortcut while the panel is open |
| --- | --- |
| Raise volume by one step | ↑ or → |
| Lower volume by one step | ↓ or ← |
| Mute or unmute | M |
| Close the panel | Esc |
| Quit the app | ⌘ Q |

**Source selection changes the input on the speakers.** For example, you can switch between a Mac connected via USB-C and a TV connected via HDMI ARC. Your Mac’s default audio output stays unchanged. After selecting Bluetooth or Wi-Fi, connect or start streaming from your playback device.

## Compatibility

| Model | Inputs shown in the panel | Testing |
| --- | --- | --- |
| LSX II | USB-C, Wi-Fi, Bluetooth, HDMI ARC, Optical, AUX | Discovery, status reads, and a write of the existing volume were verified on hardware. All six inputs were tested with a simulator. |
| LSX II LT | USB-C, Wi-Fi, Bluetooth, HDMI ARC, Optical | No hardware testing |
| LS50 Wireless II, LS60 Wireless, LS LUXE | Wi-Fi, Bluetooth, HDMI ARC, Optical, Coaxial, AUX | No hardware testing |
| XIO | Wi-Fi, Bluetooth, HDMI ARC, Optical | No hardware testing |

First-generation LSX and LS50 Wireless speakers are unsupported, as is firmware that requires encrypted control requests.

## Troubleshooting

**Why do I need a network connection when I use USB-C?**

USB-C carries audio. The app discovers speakers using the Bonjour service `_kef-info._tcp` and sends control requests over local HTTP. Use a trusted network because these requests are unencrypted.

**What if the app can’t find my speakers?**

Check KEF Control under System Settings → Privacy & Security → Local Network. Make sure devices on your network can reach each other, then click Rescan. If the router blocks Bonjour discovery, enter the speaker’s IP address manually.

**How soon will I see changes made with the remote?**

The panel refreshes about every two seconds while open. Polling pauses when you close the panel and resumes when you reopen it. During a fast drag, the app keeps the latest unsent volume value and checks the speaker’s actual state after the change.

## Development and tests

The tests require Python 3. The script starts a simulated speaker listening only on `127.0.0.1` and uses temporary preferences. It sends no commands to real speakers.

```sh
./test.sh
```

Tests run in both English and Simplified Chinese. They check translation resources, permission text, live language changes, and saved preferences. Speaker tests cover discovery of the model, rapid volume changes, volume limits, mute, all six LSX II inputs, recovery after a rejected command, and changes made outside the app.

| File | Purpose |
| --- | --- |
| [App.swift](Sources/App.swift) | Menu bar item, popover, and keyboard shortcuts |
| [Panel.swift](Sources/Panel.swift) | Control panel and speaker selection |
| [Control.swift](Sources/Control.swift) | Bonjour discovery, connections, command queue, and state updates |
| [KEF.swift](Sources/KEF.swift) | Model and input mappings, HTTP requests, and response parsing |
| [Language.swift](Sources/Language.swift) | Language selection and localization bundles |
| [English](Resources/en.lproj) · [Simplified Chinese](Resources/zh-Hans.lproj) | Interface strings and local network permission text |
| [Artwork.swift](Resources/Artwork.swift) | App icon and speaker illustrations generated at build time |
| [Tests](Tests) | Local simulator and integration tests |

This independent project is unaffiliated with KEF. The HTTP implementation references the [pykefcontrol documentation](https://github.com/N0ciple/pykefcontrol/blob/main/docs/documentation.md).
