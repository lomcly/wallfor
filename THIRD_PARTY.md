# Wallfor desktop dependencies

Wallfor uses dynamically linked Qt Quick, Qt WebEngine, Qt WebChannel and Qt Positioning from the Qt Project. Qt WebEngine includes Chromium. The Windows and macOS bundles use the unmodified Qt 6.8.3 desktop libraries distributed by Qt. The Fedora package uses the system Qt libraries.

- [Qt licensing and third-party notices](https://doc.qt.io/qt-6/licenses-used-in-qt.html)
- [Qt WebEngine and Chromium notices](https://doc.qt.io/qt-6/qtwebengine-licensing.html)
- [Qt 6.8.3 source archives](https://download.qt.io/archive/qt/6.8/6.8.3/submodules/)
- [GNU LGPL version 3](https://www.gnu.org/licenses/lgpl-3.0.html)

You may replace the dynamically linked Qt libraries with compatible builds and debug modifications to those libraries under their applicable licenses. A modified macOS app may require local signing. Chromium credits are available through the engine's chrome://credits page where supported.

Rust dependencies and exact versions are listed in Cargo.lock. Wallfor does not bundle Tor Browser or a Tor daemon.
