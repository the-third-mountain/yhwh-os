import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Page {
    id: page
    default property alias contents: body.data
    padding: 16

    contentItem: ColumnLayout {
        spacing: 12

        Label {
            Layout.fillWidth: true
            text: page.title
            font.bold: true
            font.pixelSize: 23
            wrapMode: Text.WordWrap
        }

        ColumnLayout {
            id: body
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10
        }
    }
}
