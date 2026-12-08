import io.calamares.core
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "package-groups.js" as Catalog

PageFrame {
    id: page
    title: "Pick your packages"

    readonly property var requiredYhwh: ["yhwh", "yhwh-el", "yhwh-shaddai", "yhwh-three"]
    property var selected: requiredYhwh.slice()
    property var results: []
    property string expanded: ""
    property string searchMessage: "Search the Nixpkgs catalog by package name."
    property bool searching: false
    readonly property var reserved: ["git", "gnumake", "codex", "claude-code", "claude-code-bin"]

    function onLeave() {
        Global.insert("wnix_packages", JSON.stringify(page.selected))
    }

    function setSelected(names, checked) {
        const remaining = page.selected.filter(name => !names.includes(name) || page.requiredYhwh.includes(name))
        page.selected = Array.from(new Set(checked ? remaining.concat(names) : remaining)).sort()
    }

    function search() {
        const term = query.text.trim()
        if (!term || page.searching)
            return
        page.searching = true
        page.results = []
        page.searchMessage = "Searching Nixpkgs…"
        config.searchPackages(term)
    }

    Connections {
        target: config
        function onSearchFinished(output, error) {
            page.searching = false
            if (error) {
                page.searchMessage = error
                return
            }
            page.results = JSON.parse(output).filter(pkg => !page.reserved.includes(pkg.name))
            page.searchMessage = page.results.length ? page.results.length + " matches"
                                                     : "No optional packages matched."
        }
    }

    TabBar {
        id: tabs
        Layout.fillWidth: true

        TabButton { text: "Groups" }
        TabButton { text: "Search Nixpkgs" }
        TabButton { text: "Selected (" + page.selected.length + ")" }
    }

    StackLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        currentIndex: tabs.currentIndex

        ScrollView {
            id: groups
            contentWidth: availableWidth
            clip: true

            ColumnLayout {
                width: groups.availableWidth
                spacing: 4

                Repeater {
                    model: Catalog.groups

                    ColumnLayout {
                        id: group
                        required property var modelData
                        readonly property int count: group.modelData.packages.filter(name => page.selected.includes(name)).length
                        Layout.fillWidth: true

                        RowLayout {
                            Layout.fillWidth: true

                            Button {
                                Layout.fillWidth: true
                                text: (page.expanded === group.modelData.name ? "▾ " : "▸ ") + group.modelData.name
                                      + " (" + group.count + "/" + group.modelData.packages.length + ")"
                                onClicked: page.expanded = page.expanded === group.modelData.name ? "" : group.modelData.name
                            }

                            Button {
                                enabled: group.count < group.modelData.packages.length
                                text: "Select all"
                                onClicked: page.setSelected(group.modelData.packages, true)
                            }

                            Button {
                                enabled: group.modelData.packages.some(name => page.selected.includes(name) && !page.requiredYhwh.includes(name))
                                text: "Clear"
                                onClicked: page.setSelected(group.modelData.packages, false)
                            }
                        }

                        Flow {
                            visible: page.expanded === group.modelData.name
                            Layout.fillWidth: true
                            spacing: 4

                            Repeater {
                                model: group.modelData.packages
                                CheckBox {
                                    required property string modelData
                                    text: modelData
                                    enabled: !page.requiredYhwh.includes(modelData)
                                    checked: page.selected.includes(modelData)
                                    onToggled: page.setSelected([modelData], checked)
                                }
                            }
                        }
                    }
                }
            }
        }

        ColumnLayout {
            RowLayout {
                Layout.fillWidth: true

                TextField {
                    id: query
                    Layout.fillWidth: true
                    placeholderText: "Try github"
                    onAccepted: page.search()
                }

                Button {
                    text: "Search"
                    enabled: query.text.trim() !== "" && !page.searching
                    onClicked: page.search()
                }
            }

            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                maximumLineCount: 4
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: page.searchMessage
            }

            ListView {
                id: searchList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: page.results
                ScrollBar.vertical: ScrollBar { }

                delegate: CheckDelegate {
                    required property var modelData
                    width: searchList.width
                    text: modelData.name + (modelData.version ? " (" + modelData.version + ")" : "")
                    enabled: !page.requiredYhwh.includes(modelData.name)
                    checked: page.selected.includes(modelData.name)
                    onToggled: page.setSelected([modelData.name], checked)
                }
            }
        }

        ColumnLayout {
            Label {
                Layout.fillWidth: true
                visible: page.selected.length === 0
                text: "Choose optional packages under Groups or Search Nixpkgs."
                wrapMode: Text.WordWrap
            }

            ListView {
                id: selectedList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: page.selected
                ScrollBar.vertical: ScrollBar { }

                delegate: CheckDelegate {
                    required property string modelData
                    width: selectedList.width
                    text: modelData
                    checked: true
                    enabled: !page.requiredYhwh.includes(modelData)
                    onToggled: page.setSelected([modelData], checked)
                }
            }
        }
    }
}
