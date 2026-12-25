<img src="./wallfor-header.svg" width="100%" alt="Wallfor — A workspace browser for Fedora">

<p align="center">
  <img src="./rust.svg" alt="Rust 2024 edition">
  <img src="./cpp.svg" alt="C++17">
  <img src="./qml.svg" alt="QML for Qt 6">
  <img src="./webengine.svg" alt="Qt WebEngine 6.8+">
  <img src="./cmake.svg" alt="CMake 3.24+">
</p>

<p align="center">
  <a href="#build-on-fedora">Build</a> · <a href="#keyboard-shortcuts">Shortcuts</a> · <a href="#privacy-and-network-tools">Privacy</a> · <a href="./README.ru.md">Русская документация</a>
</p>

**Wallfor** is a desktop browser for Fedora. Group tabs by workspace, keep work and personal accounts in separate profiles, and view up to three pages side by side.

## Workspaces and profiles

- **Compare pages.** Open a tab in a split view to keep documentation, an issue and a preview visible together.
- **Organize tabs.** Drag tabs into place, switch between vertical and horizontal layouts, or search across open tabs.
- **Resume work.** Persistent workspaces restore their tabs and layout when you restart Wallfor.
- **Separate sessions.** Each profile has its own Chromium storage. Temporary profiles keep site data in memory and exclude browsing history and URLs from saved sessions. Downloads remain on disk.

## Build on Fedora

Use Qt 6.8 or later, CMake 3.24 or later, a C++17 compiler and a Rust toolchain that supports the 2024 edition.

```bash
sudo dnf install git cargo gcc-c++ cmake libxcb-devel qt6-qtbase-devel qt6-qtdeclarative-devel qt6-qtwebengine-devel
git clone https://github.com/lomcly/wallfor.git
cd wallfor
cmake -S . -B build
cmake --build build --parallel
./build/wallfor
```

To install for the current user, run `cmake --install build --prefix ~/.local`. For the embedded developer tools, install `qt6-qtwebengine-devtools` matching your Qt WebEngine version.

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

**Local audit.** Run `cargo run --locked -- audit` to inspect local network settings, DNS, firewall status and SELinux mode without changing system rules.

## Development

The [Rust core](./src/lib.rs) handles application state and session data. The [C++ bridge](./src/ui/bridge) connects it to Qt WebEngine, and the [QML interface](./src/ui/qml) defines the desktop UI.

Run the Rust tests with `cargo test --locked`. The [session tests](./tests/session.rs) cover persistence, temporary workspaces and restoration of split views.
