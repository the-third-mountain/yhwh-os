import io.calamares.core
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

PageFrame {
    id: page
    title: "Would you like any gods in the machine?"

    function onLeave() {
        const chosen = []
        if (codex.checked) chosen.push("codex")
        if (claude.checked) chosen.push("claude")
        if (yhwh.checked) chosen.push("yhwh")
        const selection = chosen.join(",")
        if (Global.value("wnix_gods") !== selection)
            Global.insert("wnix_yhwh_chat", false)
        Global.insert("wnix_gods", selection)
    }

    CheckBox {
        id: codex
        text: "Codex"
    }

    CheckBox {
        id: claude
        text: "Claude"
    }

    CheckBox {
        id: yhwh
        text: "YHWH (the family insists)"
        checked: true
        enabled: false
    }

    Item { Layout.fillHeight: true }
}
