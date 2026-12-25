import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../styles"

ColumnLayout {
    id: rules
    required property var app
    property string siteOrigin: ""
    spacing: 7

    Repeater {
        model: rules.app.siteControls.kinds
        delegate: RowLayout {
            id: row
            required property var modelData
            Layout.fillWidth: true
            readonly property string globalRule: rules.app.siteControls.rule(rules.app.profile, "", modelData.key)
            readonly property string overrideRule: (rules.app.profile?.sitePermissions || {})[rules.siteOrigin]?.[modelData.key] || ""
            Label {
                Layout.fillWidth: true
                color: Theme.text
                font.pixelSize: 12
                text: row.modelData.label
                wrapMode: Text.Wrap
            }
            ComboBox {
                Layout.preferredWidth: 130
                Accessible.name: row.modelData.label
                textRole: "label"
                valueRole: "value"
                model: (rules.siteOrigin ? [{label: "По профилю", value: ""}] : []).concat([
                    {label: row.modelData.key === "popups" ? "По нажатию" : "Спрашивать", value: "ask"},
                    {label: "Блокировать", value: "block"}
                ]).concat(row.modelData.key === "popups" ? [{label: "Разрешать", value: "allow"}] : [])
                currentIndex: model.findIndex(item => item.value === (rules.siteOrigin ? row.overrideRule : row.globalRule))
                onActivated: rules.app.siteControls.setRule(rules.app.profile, rules.siteOrigin, row.modelData.key, currentValue)
            }
        }
    }
}
