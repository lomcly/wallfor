import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtWebEngine
import "../components"
import "../styles"
import "../browser/BrowserFingerprint.js" as Fingerprint

Dialog {
    id: editor
    property var profile
    signal saved(string profileId, var settings)
    property string validationError: ""
    property var generated: null

    function generateFingerprint() {
        generated = Fingerprint.generate(templateChoice.currentValue, WebEngine.defaultProfile.httpUserAgent, languages.text)
        if (!generated) {
            validationError = "Не удалось определить версию Chromium."
            return
        }
        validationError = ""
        agent.text = generated.userAgent
        platform.currentIndex = platforms.findIndex(item => item.value === generated.platformHint)
        mobile.checked = false
    }

    readonly property var platforms: [
        {label: "Системная", value: ""}, {label: "Linux", value: "Linux"},
        {label: "Windows", value: "Windows"}, {label: "macOS", value: "macOS"},
        {label: "Android", value: "Android"}, {label: "Chrome OS", value: "Chrome OS"}
    ]
    anchors.centerIn: parent
    width: Math.min(520, parent.width - 28)
    modal: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside | Popup.CloseOnPressOutsideParent
    padding: 14

    onOpened: {
        validationError = ""
        generated = Fingerprint.generate(profile.fingerprintPreset, WebEngine.defaultProfile.httpUserAgent, profile.acceptLanguage || "")
        agent.text = generated?.userAgent || profile.userAgent || ""
        languages.text = profile.acceptLanguage || ""
        templateChoice.currentIndex = Math.max(0, Fingerprint.presets.findIndex(item => item.id === profile.fingerprintPreset))
        proxy.text = profile.proxy || ""
        platform.currentIndex = Math.max(0, platforms.findIndex(item => item.value === profile.platformHint))
        mobile.checked = profile.mobileHint === true
        details.checked = profile.detailedHints !== false
        canvas.checked = profile.canvasAllowed
        webgl.checked = profile.webglAllowed
        webrtc.checked = profile.publicWebrtc
        agent.forceActiveFocus()
    }

    background: Rectangle { radius: 6; color: Theme.surface; border.color: Theme.line }
    Overlay.modal: Rectangle { color: "#990c0e11" }
    contentItem: ColumnLayout {
        spacing: 8

        Text {
            Layout.fillWidth: true
            text: editor.profile ? "Профиль «" + editor.profile.name + "»" : "Профиль Chromium"
            color: Theme.text
            font.family: Theme.family
            font.pixelSize: 16
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            ComboBox {
                id: templateChoice
                Layout.fillWidth: true
                model: Fingerprint.presets
                textRole: "label"
                valueRole: "id"
                Accessible.name: "Шаблон отпечатка Chromium"
            }
            ToolAction { text: "Сгенерировать"; iconName: "fingerprint"; outlined: true; onClicked: editor.generateFingerprint() }
        }
        Label { text: "User-Agent"; color: Theme.secondary; Layout.topMargin: 5 }
        ProfileField { id: agent; placeholderText: "По умолчанию Qt WebEngine"; maximumLength: 512 }
        Label { text: "Предпочитаемые языки"; color: Theme.secondary; Layout.topMargin: 5 }
        ProfileField { id: languages; placeholderText: "Например, ru-RU, ru, en"; maximumLength: 128 }
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Label { text: "Платформа Client Hints"; color: Theme.secondary }
            ComboBox {
                id: platform
                Layout.fillWidth: true
                model: editor.platforms
                textRole: "label"
                valueRole: "value"
                Accessible.name: "Платформа Client Hints"
            }
        }
        RowLayout {
            Layout.fillWidth: true
            ProfileCheck { id: mobile; text: "Мобильный признак" }
            ProfileCheck { id: details; text: "Подробные Client Hints" }
        }
        RowLayout {
            Layout.fillWidth: true
            ProfileCheck { id: canvas; text: "Чтение Canvas" }
            ProfileCheck { id: webgl; text: "WebGL" }
            ProfileCheck { id: webrtc; text: "Публичные адреса WebRTC" }
        }
        Label { text: "Адрес прокси"; color: Theme.secondary; Layout.topMargin: 5 }
        ProfileField { id: proxy; placeholderText: "http://host:port, https://host:port или socks5://host:port"; maximumLength: 512 }
        Text {
            Layout.fillWidth: true
            color: editor.validationError ? Theme.warn : Theme.muted
            text: editor.validationError || "Профиль с заданным прокси открывается отдельным окном."
            font.family: Theme.family
            font.pixelSize: 12
            wrapMode: Text.Wrap
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            Layout.topMargin: 3
            ToolAction { text: "Отмена"; onClicked: editor.close() }
            ToolAction {
                primary: true
                text: "Сохранить"
                onClicked: {
                    const result = core.checkProfileSettings(agent.text, languages.text, proxy.text)
                    editor.validationError = result.error || ""
                    if (!editor.validationError) {
                        const settings = Object.assign({}, result, {
                            platformHint: platform.currentValue,
                            fingerprintPreset: editor.generated && editor.generated.userAgent === result.userAgent
                                && editor.generated.platformHint === platform.currentValue && !mobile.checked
                                ? editor.generated.fingerprintPreset : "",
                            mobileHint: mobile.checked,
                            detailedHints: details.checked,
                            canvasAllowed: canvas.checked,
                            webglAllowed: webgl.checked,
                            publicWebrtc: webrtc.checked
                        })
                        editor.saved(editor.profile.id, settings)
                        editor.close()
                    }
                }
            }
        }
    }

    component ProfileCheck: CheckBox {
        id: option
        implicitHeight: 25
        spacing: 6
        font.family: Theme.family
        font.pixelSize: 12
        indicator: Rectangle {
            x: option.leftPadding
            y: (option.height - height) / 2
            implicitWidth: 15
            implicitHeight: 15
            radius: Theme.radius
            color: option.checked ? Theme.accentSurface : Theme.canvas
            border.color: option.activeFocus ? Theme.accent : Theme.line
            Icon {
                anchors.centerIn: parent
                visible: option.checked
                width: 12
                height: 12
                name: "check"
                ink: Theme.accent
            }
        }
    }

    component ProfileField: TextField {
        Layout.fillWidth: true
        implicitHeight: 34
        color: Theme.text
        placeholderTextColor: Theme.muted
        font.family: Theme.family
        selectByMouse: true
        background: Rectangle {
            radius: Theme.radius
            color: Theme.canvas
            border.color: parent.activeFocus ? Theme.accent : Theme.line
        }
    }
}
