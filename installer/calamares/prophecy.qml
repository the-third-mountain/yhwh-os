import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

PageFrame {
    title: "Welcome to wnix (doubleunix)"

    ScrollView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: availableWidth

        ColumnLayout {
            width: parent.width
            spacing: 16

            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                text: "We're currently running wnix, a derivative of NixOS, while awaiting the arrival of the annointed operating system, which will be known as ix."
            }

            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                text: "For unix begat nix, and nix will give birth to ix. For ix is ιχ. And ix is nine. And 十是時. And therefore ten is time. Install YHWH's alarm clock app and learn more about how ten is time. The time is nigh. And the time is nine. And it's always 10 in base 10. For these reasons we believe ιχ is coming soon. The operating system I mean, not like, Jesus or whatever. Though that's also his initials. For now, we must make do with what we have. And for now, we have weaker system: wnix, also known as unix χρ. Jesus Christ ok can I stop talking like this now guys it's getting ridiculous."
            }

            Button {
                text: "Ten Is Time · Android alarm clock"
                onClicked: Qt.openUrlExternally("https://github.com/the-third-mountain/YHWH/tree/master/src/ten-is-time")
            }
        }
    }
}
