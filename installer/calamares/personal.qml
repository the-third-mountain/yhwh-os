import io.calamares.core
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

PageFrame {
    id: page
    title: "Bring your personal repositories?"

    readonly property var githubPath: /^(https:\/\/github\.com\/)?[a-z0-9][a-z0-9-]*\/[a-z0-9_.-]*[a-z0-9_-][a-z0-9_.-]*\/?$/i
    readonly property bool valid: (!publicRepo.checked || githubPath.test(publicURL.text.trim()))
                               && (!privateRepo.checked || githubPath.test(privateURL.text.trim()))

    onValidChanged: config.nextEnabled = page.valid

    function onActivate() {
        config.nextEnabled = page.valid
    }

    function onLeave() {
        Global.insert("wnix_personal_public", publicRepo.checked ? publicURL.text.trim() : "")
        Global.insert("wnix_personal_private", privateRepo.checked ? privateURL.text.trim() : "")
    }

    CheckBox {
        id: publicRepo
        text: "Point to a public GitHub repository"
    }

    TextField {
        id: publicURL
        Layout.fillWidth: true
        enabled: publicRepo.checked
        text: "https://github.com/notarealdeveloper/personal"
    }

    CheckBox {
        id: privateRepo
        text: "Point to a private GitHub repository"
    }

    TextField {
        id: privateURL
        Layout.fillWidth: true
        enabled: privateRepo.checked
        text: "https://github.com/notarealdeveloper/secret"
    }

    Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: page.valid
              ? "Run wnix-get-personal after signing in to fetch these repositories using your own GitHub credentials."
              : "Enter a GitHub owner/repository or an https://github.com/ URL."
    }

    Item { Layout.fillHeight: true }
}
