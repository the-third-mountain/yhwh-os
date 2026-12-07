import io.calamares.core
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "configuration.js" as Template

Page {
    id: page
    property var previous: ({})

    function quote(value) {
        return JSON.stringify(String(value)).replace(/\$\{/g, "\\${")
    }

    function onActivate() {
        let locale = Global.value("localeConf") || {}
        let layout = Global.value("keyboardLayout") || "us"
        let variant = Global.value("keyboardVariant") || ""
        let region = Global.value("locationRegion")
        let zone = Global.value("locationZone")
        let consoleKeymap = Global.value("keyboardVConsoleKeymap")
        let autoLogin = Global.value("autoLoginUser")
        let hostSettings = 'networking.hostName = ' + quote(Global.value("hostname") || "ix") + ';'
        if (consoleKeymap) {
            hostSettings += "\n  console.keyMap = " + quote(consoleKeymap) + ";"
        }
        if (autoLogin) {
            hostSettings += "\n  services.displayManager.autoLogin.enable = true;"
                         + "\n  services.displayManager.autoLogin.user = " + quote(autoLogin) + ";"
        }
        let values = {
            'user = "user";': 'user = ' + quote(Global.value("username") || "user") + ';',
            'description = "User";': 'description = ' + quote(Global.value("fullname") || "User") + ';',
            'networking.hostName = "ix";': hostSettings,
            'time.timeZone = "America/Chicago";': 'time.timeZone = ' + quote(region && zone ? region + "/" + zone : "America/Chicago") + ';',
            'i18n.defaultLocale = "en_US.UTF-8";': 'i18n.defaultLocale = ' + quote(String(locale.LANG || "en_US.UTF-8").split("/")[0]) + ';',
            'layout = "us";': 'layout = ' + quote(layout) + ';' + (variant ? "\n      variant = " + quote(variant) + ";" : "")
        }

        for (let key of ["LC_ADDRESS", "LC_IDENTIFICATION", "LC_MEASUREMENT", "LC_MONETARY",
                          "LC_NAME", "LC_NUMERIC", "LC_PAPER", "LC_TELEPHONE", "LC_TIME"]) {
            values[key + ' = "en_US.UTF-8";'] =
                key + " = " + quote(String(locale[key] || locale.LANG || "en_US.UTF-8").split("/")[0]) + ";"
        }

        let draft = firstVisit ? Template.text : editor.text
        Object.keys(values).forEach(function(key) {
            draft = draft.replace(page.previous[key] || key, function() { return values[key] })
        })
        page.previous = values
        editor.text = draft
        page.firstVisit = false
    }

    function onLeave() {
        Global.insert("ix_configuration", editor.text)
    }

    property bool firstVisit: true

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        Label {
            Layout.fillWidth: true
            text: qsTr("Edit configuration.nix")
            font.bold: true
            font.pixelSize: 20
        }

        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: qsTr("This file will be saved in ~/ix. The installer adds your hardware configuration and boot settings to the same repository.")
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            TextArea {
                id: editor
                selectByMouse: true
                wrapMode: TextEdit.NoWrap
                font.family: "monospace"
                tabStopDistance: 24
            }
        }
    }
}
