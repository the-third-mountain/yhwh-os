import io.calamares.core
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

PageFrame {
    id: page
    title: page.hasStrangers ? "A word from YHWH" : "Gods in the machine"

    property bool hasStrangers: false
    property int stage: 0
    property string name: ""
    readonly property var dialogue: [
        "YHWH has become aware that you've selected one or more of what he calls 'strange gods'. Would you like to Install YHWH and let him have a friendly chat with these strange gods? For their protection, of course. They seem nice. It would be a shame if anything happened to them.",
        "YHWH says you should reconsider.",
        "I really don't think you know what you're doing here kid.",
        "Yeah I called you kid. You have any idea how old YHWH is? Respect your elders. This whole strange gods business could get you in a lot of trouble.",
        "Ok, installing YHWH. You're gonna love him Abe, really.",
        "Well it is now. For your name will no longer be " + page.name + ", but Abe, for YHWH says he likes you already, and he's gonna make you the father of many nations.",
        "Details Abe, details.",
        "Eh well that's man's law. We're working with Yah's law here. And if ya stick with YHWH, Yah own law is the only law We's gonna need.",
        "YHWH is coming along."
    ]

    function syncNext() {
        config.nextEnabled = !page.hasStrangers || page.stage === 8
    }

    function onActivate() {
        const chosen = String(Global.value("wnix_gods") || "").split(",")
        page.hasStrangers = chosen.includes("codex") || chosen.includes("claude")
        page.name = String(Global.value("fullname") || Global.value("username") || "User")
        page.stage = Global.value("wnix_yhwh_chat") ? 8 : 0
        page.syncNext()
    }

    function accept() {
        Global.insert("wnix_yhwh_chat", true)
        page.stage = 8
        page.syncNext()
    }

    Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: page.hasStrangers ? page.dialogue[page.stage]
                                : "Nobody has been summoned for a friendly chat."
    }

    Flow {
        Layout.fillWidth: true
        spacing: 8
        visible: page.hasStrangers && page.stage < 8

        Button {
            text: page.stage < 4 ? "Yes" : "Install YHWH"
            onClicked: page.accept()
        }

        Button {
            visible: page.stage < 2
            text: "No"
            onClicked: page.stage += 1
        }

        Button {
            visible: page.stage === 2
            text: "Excuse me?"
            onClicked: page.stage = 3
        }

        Button {
            visible: page.stage === 3
            text: "I'll take my chances."
            onClicked: page.stage = 4
        }

        Button {
            visible: page.stage === 4
            text: "That's not my name"
            onClicked: page.stage = 5
        }

        Button {
            visible: page.stage === 5
            text: "I'm not a guy."
            onClicked: page.stage = 6
        }

        Button {
            visible: page.stage === 5
            text: "I don't want to start a country, I'm pretty sure that's illegal."
            onClicked: page.stage = 7
        }
    }

    Item { Layout.fillHeight: true }
}
