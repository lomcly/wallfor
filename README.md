<img src="./wallfor-header.svg" width="100%" alt="Wallfor — A desktop workspace browser">

<p align="center">
  <img src="./rust.svg" alt="Rust 2024 edition">
  <img src="./cpp.svg" alt="C++17">
  <img src="./qml.svg" alt="QML for Qt 6">
  <img src="./webengine.svg" alt="Qt WebEngine 6.8+">
  <img src="./cmake.svg" alt="CMake 3.24+">
</p>

<p align="center">
  <a href="#desktop-builds">Build</a> · <a href="#keyboard-shortcuts">Shortcuts</a> · <a href="#privacy-and-network-tools">Privacy</a> · <a href="./README.ru.md">Русская документация</a>
</p>

**Wallfor** is a desktop browser built with Rust and Qt WebEngine. Group tabs by workspace, keep work and personal accounts in separate profiles, and view up to three pages side by side.

## Workspaces and profiles

- **Compare pages.** Open a tab in a split view to keep documentation, an issue and a preview visible together.
- **Organize tabs.** Drag tabs into place, switch between vertical and horizontal layouts, or search across open tabs.
- **Resume work.** Persistent workspaces restore their tabs and layout when you restart Wallfor.
- **Separate sessions.** Each profile has its own Chromium storage. Temporary profiles keep site data in memory and exclude browsing history and URLs from saved sessions. Downloads remain on disk.

## Desktop builds

[Releases](https://github.com/lomcly/wallfor/releases) · [Build checks](https://github.com/lomcly/wallfor/actions/workflows/desktop.yml)

Wallfor is in preview. The interface is currently in Russian. The browser requires a local Tor SOCKS listener on port 9150 or 9050. On Windows and macOS, start Tor Browser and connect before opening Wallfor. On Linux, Wallfor can also start an installed Tor service executable. There is no direct fallback if the listener is unavailable.

| Platform | Desktop integration |
| --- | --- |
| Linux | NetworkManager, firewalld and SELinux when installed. X11 window embedding is optional. |
| Windows x64 | Adapter and route information, DNS, Windows Firewall and Defender status via Windows PowerShell. |
| macOS | Network interfaces, routes, DNS, application firewall and System Integrity Protection status. |

The browser uses the same Qt interface for tabs, split views, bookmarks, downloads and site permissions. OS diagnostics are read-only and can be unavailable under restricted accounts. Windows and macOS do not support the X11 embedding panel.

### Fedora

Use Qt 6.8 or later, CMake 3.24 or later, a C++17 compiler and a Rust toolchain that supports the 2024 edition.

```bash
sudo dnf install tor git cargo gcc-c++ cmake libxcb-devel qt6-qtbase-devel qt6-qtdeclarative-devel qt6-qtwebengine-devel
git clone https://github.com/lomcly/wallfor.git
cd wallfor
cmake -S . -B build
cmake --build build --parallel
./build/wallfor
```

To install for the current user, run `cmake --install build --prefix ~/.local`. For the embedded developer tools, install `qt6-qtwebengine-devtools` matching your Qt WebEngine version.

### Other Linux distributions, Windows and macOS

Install Git, CMake, stable Rust and the Qt desktop SDK with Qt Quick, WebEngine, WebChannel and Positioning. Use MSVC 2022 and the matching MSVC Rust toolchain on Windows, or Xcode command line tools on macOS. Match the Rust and Qt architectures. Run these commands from a Qt development shell with the SDK on the search path.

```sh
git clone https://github.com/lomcly/wallfor.git
cd wallfor
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DWALLFOR_X11=OFF
cmake --build build --config Release --parallel
cmake --install build --config Release --prefix stage
```

The staged executable is `stage/bin/wallfor.exe` on Windows, `stage/wallfor.app` on macOS and `stage/bin/wallfor` on Linux. A developer build uses the installed Qt runtime. Run the executable with `--check-ui` to validate QML imports without opening a session.

## Keyboard shortcuts

| Action | Shortcut |
| --- | --- |
| Focus the address bar | `Ctrl+L` |
| Open a section | `Ctrl+K` |
| Open or close a tab | `Ctrl+T` / `Ctrl+W` |
| Reopen a closed tab | `Ctrl+Shift+T` |
| Find an open tab | `Ctrl+Shift+F` |
| Split the view | `Ctrl+Shift+S` |
| Toggle the sidebar | `Ctrl+B` |
| Open history or downloads | `Ctrl+H` / `Ctrl+J` |

## Privacy and network tools

**Site permissions.** Camera, microphone, location and notification requests are blocked by default. Change these settings per profile or site. Canvas, WebGL and WebRTC controls can affect site compatibility and do not change your public IP address.

**Request log.** Start recording to inspect the latest 250 Chromium requests in the current window. The log stays in memory and omits query strings, sensitive header values and request bodies. A request entry alone does not confirm a network connection.

**Tor Browser.** Wallfor can launch a separately installed Tor Browser. Routing a Chromium profile through a Tor proxy does not give it Tor Browser’s fingerprinting protections.

**Local audit.** Run `cargo run --locked -- audit` to inspect the network and security settings available on your platform without changing system rules.

## Development

The [Rust core](./src/lib.rs) handles application state and session data. The [C++ bridge](./src/ui/bridge) connects it to Qt WebEngine, and the [QML interface](./src/ui/qml) defines the desktop UI.

Run the Rust tests with `cargo test --locked`. The [session tests](./tests/session.rs) cover persistence, temporary workspaces and restoration of split views.
