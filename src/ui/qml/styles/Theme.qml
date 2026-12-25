pragma Singleton
import QtQuick

QtObject {
    readonly property bool light: core.appearance === "light"
    readonly property bool contrast: core.appearance === "contrast"
    readonly property bool animations: core.animations
    readonly property int motionDuration: 140

    readonly property color canvas: light ? "#ffffff" : contrast ? "#0e0f11" : "#16171a"
    readonly property color surface: light ? "#f6f8fa" : contrast ? "#141518" : "#1a1b1f"
    readonly property color shell: light ? "#eff1f4" : contrast ? "#18191d" : "#1e2025"
    readonly property color raised: light ? "#e6e9ee" : contrast ? "#222429" : "#26282f"
    readonly property color hover: light ? "#dfe3e9" : contrast ? "#2a2d33" : "#2e3138"
    readonly property color pressed: light ? "#d2d7df" : contrast ? "#353840" : "#383c44"
    readonly property color accentPressed: light ? "#b8d7ff" : contrast ? "#264870" : "#284a75"
    readonly property color line: light ? "#d8dce2" : contrast ? "#3e4249" : "#2c2e35"
    readonly property color text: light ? "#1f2328" : contrast ? "#ffffff" : "#f0f2f5"
    readonly property color secondary: light ? "#57606a" : contrast ? "#d0d4dc" : "#9da1ab"
    readonly property color muted: light ? "#8c959f" : contrast ? "#9aa0aa" : "#6c717d"
    readonly property color accent: light ? "#0969da" : contrast ? "#79b8ff" : "#4493f8"
    readonly property color accentSurface: light ? "#ddf4ff" : contrast ? "#1b2d45" : "#1b2c42"
    readonly property color warn: light ? "#9a6700" : contrast ? "#f5d085" : "#d29922"
    readonly property color warnSurface: light ? "#fff8c5" : "#342816"
    readonly property color danger: light ? "#cf222e" : contrast ? "#ff9b9b" : "#f85149"
    readonly property color primaryHover: light ? "#0854b0" : Qt.lighter(accent, 1.1)
    readonly property color primaryPressed: light ? "#053d82" : Qt.darker(accent, 1.15)
    readonly property int radius: 8
    readonly property int radiusLarge: 12
    readonly property int pillRadius: 999
    readonly property string family: Qt.application.font.family
    readonly property string mono: "monospace"
}
