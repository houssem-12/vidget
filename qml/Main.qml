import QtQuick 2.12
import QtQuick.Layouts 1.3
import Lomiri.Components 1.3
import Lomiri.Content 1.3
import io.thp.pyotherside 1.5
import Qt.labs.settings 1.0
import "components"
import "js/Strings.js" as S

MainView {
    id: root
    applicationName: "vidget.houssem12"
    automaticOrientation: true
    anchorToKeyboard: true
    backgroundColor: Theme.bg
    theme.name: "Lomiri.Components.Themes.SuruDark"

    property string lang: "en"
    property var st: ({ supported: true, tools: {} })
    property var cfg: ({ auto_update: true, video_dir: "", audio_dir: "" })
    property bool ready: false
    property bool engineBusy: false
    property string engineMsg: ""
    property real enginePct: -1
    property string engineErr: ""
    property var updates: ({})
    property int tab: 0

    property int reqId: 0
    property bool analyzing: false
    property var info: null
    property string infoErr: ""
    property string infoDetail: ""
    property string mode: "video"
    property string quality: "best"
    property string afmt: "m4a"

    readonly property bool hasYtdlp: st.tools && st.tools.ytdlp ? st.tools.ytdlp.installed : false
    readonly property bool hasFfmpeg: st.tools && st.tools.ffmpeg ? st.tools.ffmpeg.installed : false

    property int layoutDirection: lang === "ar" ? Qt.RightToLeft : Qt.LeftToRight
    function tr(k) { return S.t(k, lang) }
    property string exportPath: ""
    property string exportKind: "video"
    property var exportQueue: []
    property var activeTransfer: null
    property string exportMsg: ""
    Connections {
        target: root.activeTransfer
        ignoreUnknownSignals: true
        onStateChanged: {
            var n = ["created", "initiated", "in progress", "charged", "collected", "aborted", "finalized"]
            root.exportMsg = "Transfer: " + (n[root.activeTransfer.state] || root.activeTransfer.state)
            exportMsgTimer.restart()
        }
    }
    Timer { id: exportMsgTimer; interval: 6000; onTriggered: root.exportMsg = "" }
    Text {
        z: 999; visible: root.exportMsg !== ""; text: root.exportMsg; color: Theme.text
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: units.gu(3)
        font.pixelSize: units.dp(13)
    }
    function exportFile(path, kind) {
        if (exportLayer.visible) { exportQueue.push([path, kind]); return }
        exportPath = path; exportKind = kind === "audio" ? "audio" : "video"; exportLayer.visible = true
    }
    function exportDone() {
        exportLayer.visible = false
        if (exportQueue.length) { var n = exportQueue.shift(); exportFile(n[0], n[1]) }
    }
    Component { id: exportItemComp; ContentItem {} }

    Settings { id: ui; property alias lang: root.lang }

    ListModel { id: jobs }

    function jobIndex(id) {
        for (var i = 0; i < jobs.count; i++) if (jobs.get(i).jid === id) return i
        return -1
    }

    Python {
        id: py
        Component.onCompleted: {
            addImportPath(Qt.resolvedUrl("../src/"))
            setHandler("job", function (j) {
                var i = jobIndex(j.id)
                if (i < 0) {
                    jobs.insert(0, { jid: j.id, url: "", title: "", mode: "video", st: "queued", pct: 0,
                                     speed: "", eta: "", size: "", file: "", fsize: "", err: "", detail: "" })
                    i = 0
                }
                for (var k in j) { if (k !== "id") jobs.setProperty(i, k, j[k]) }
                if (j.st === "done" && j.file) root.exportFile(j.file, jobs.get(i).mode)
            })
            setHandler("info", function (r) {
                if (r.req !== root.reqId) return
                root.analyzing = false
                if (r.ok) { root.info = r; root.infoErr = ""
                    if (root.quality !== "best" && r.heights.indexOf(parseInt(root.quality)) < 0) root.quality = "best"
                } else { root.info = null; root.infoErr = S.err(r.code, root.lang); root.infoDetail = r.detail || "" }
            })
            setHandler("engine", function (e) {
                root.engineBusy = true; root.engineMsg = e.msg; root.enginePct = e.pct
            })
            setHandler("engine_done", function (e) {
                root.engineBusy = false; root.enginePct = -1
                root.engineErr = e.ok ? "" : S.t("e_" + e.error, root.lang)
                root.st = e.status
                py.call("backend.check_updates", [], function () {})
            })
            setHandler("updates", function (u) { root.updates = u })
            importModule("backend", function () {
                py.call("backend.init", [], function (r) {
                    root.st = r.status; root.cfg = r.settings; root.ready = true
                    if (r.status.tools.ytdlp.installed) py.call("backend.check_updates", [], function () {})
                })
            })
        }
        onError: console.log("py error: " + traceback)
    }

    function analyze() {
        var u = urlField.text.trim()
        if (!u) return
        if (!hasYtdlp) { infoErr = tr("e_no_engine"); infoDetail = ""; return }
        info = null; infoErr = ""; infoDetail = ""; analyzing = true; reqId++
        py.call("backend.get_info", [u, reqId], function () {})
    }
    function quickDownload() {
        if (!urlField.text.trim()) return
        if (!hasYtdlp) { infoErr = tr("e_no_engine"); infoDetail = ""; return }
        quality = "best"
        startDownload()
    }
    function startDownload() {
        py.call("backend.start_download", [{ url: urlField.text.trim(), mode: mode, quality: quality, afmt: afmt }],
                function () {})
        tab = 1
        urlField.text = ""; info = null
    }
    function installTools(list) { engineErr = ""; engineBusy = true; py.call("backend.install", [list], function () {}) }
    function saveCfg(k, v) {
        var o = {}; o[k] = v
        py.call("backend.set_settings", [o], function (r) { root.cfg = r })
    }

    Page {
        anchors.fill: parent
        header: PageHeader { visible: false; height: 0 }

        Rectangle { anchors.fill: parent; color: Theme.bg }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: units.gu(7)
                RowLayout {
                    anchors { fill: parent; leftMargin: Theme.pad; rightMargin: Theme.pad }
                    layoutDirection: root.layoutDirection
                    Image {
                        source: Qt.resolvedUrl("../assets/logo.svg")
                        sourceSize: Qt.size(units.gu(4.4) * 2, units.gu(4.4) * 2)
                        Layout.preferredWidth: units.gu(4.4); Layout.preferredHeight: units.gu(4.4)
                        smooth: true; asynchronous: true
                    }
                    Text {
                        text: root.tr("app"); color: Theme.text; font.pixelSize: units.dp(22); font.weight: Font.Bold
                        Layout.fillWidth: true
                        horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft
                    }
                }
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: root.tab

                Flickable {
                    id: f0
                    contentHeight: c0.height + units.gu(4)
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: c0
                        x: Theme.pad; width: f0.width - 2 * Theme.pad
                        spacing: units.gu(2)

                        Card {
                            visible: root.ready && !root.hasYtdlp
                            width: parent.width; height: setupCol.height + 2 * Theme.pad
                            Column {
                                id: setupCol
                                x: Theme.pad; y: Theme.pad; width: parent.width - 2 * Theme.pad; spacing: units.gu(1.5)
                                Text { width: parent.width; text: root.tr("setup_title"); color: Theme.text
                                    font.pixelSize: units.dp(18); font.bold: true; horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                Text { width: parent.width; text: root.tr("setup_body"); color: Theme.sub; wrapMode: Text.WordWrap
                                    font.pixelSize: units.dp(14); horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                Bar { visible: root.engineBusy; width: parent.width; value: root.enginePct }
                                Text { visible: root.engineBusy; width: parent.width; text: root.engineMsg; color: Theme.sub; elide: Text.ElideMiddle; font.pixelSize: units.dp(12) }
                                Text { visible: root.engineErr !== ""; width: parent.width; text: root.engineErr; color: Theme.bad; wrapMode: Text.WordWrap }
                                PrimaryButton { width: parent.width; text: root.engineBusy ? root.tr("setup_running") : root.tr("setup_go")
                                    busy: root.engineBusy; onClicked: root.installTools(["ytdlp", "deno", "ffmpeg"]) }
                                PrimaryButton { width: parent.width; flat: true; visible: !root.engineBusy; text: root.tr("setup_skip")
                                    onClicked: root.installTools(["ytdlp", "deno"]) }
                                Text { width: parent.width; text: root.tr("no_ffmpeg"); color: Theme.sub; wrapMode: Text.WordWrap; font.pixelSize: units.dp(12)
                                    horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                            }
                        }

                        Card {
                            width: parent.width; height: units.gu(7)
                            RowLayout {
                                anchors { fill: parent; leftMargin: units.gu(1.5); rightMargin: units.gu(1) }
                                layoutDirection: root.layoutDirection
                                TextInput {
                                    id: urlField
                                    Layout.fillWidth: true
                                    color: Theme.text; font.pixelSize: units.dp(15)
                                    inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoPredictiveText
                                    selectByMouse: true; clip: true
                                    verticalAlignment: TextInput.AlignVCenter
                                    Text { visible: !urlField.text && !urlField.activeFocus; anchors.fill: parent
                                        verticalAlignment: Text.AlignVCenter; text: root.tr("paste_hint"); color: Theme.sub; font.pixelSize: units.dp(15)
                                        horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                    onTextChanged: { root.info = null; root.infoErr = "" }
                                    onAccepted: root.analyze()
                                }
                                Chip {
                                    text: urlField.text ? root.tr("clear") : root.tr("paste")
                                    onClicked: {
                                        if (urlField.text) urlField.text = ""
                                        else { urlField.forceActiveFocus(); urlField.paste() }
                                    }
                                }
                            }
                        }

                        Row {
                            spacing: units.gu(1); layoutDirection: root.layoutDirection
                            Chip { iconName: "video"; text: root.tr("video"); selected: root.mode === "video"; onClicked: root.mode = "video" }
                            Chip { iconName: "music"; text: root.tr("audio"); selected: root.mode === "audio"; onClicked: root.mode = "audio" }
                        }

                        PrimaryButton {
                            width: parent.width
                            text: root.tr("quick")
                            enabled: urlField.text.length > 7
                            onClicked: root.quickDownload()
                        }
                        PrimaryButton {
                            width: parent.width
                            flat: true
                            text: root.tr("analyze")
                            enabled: urlField.text.length > 7
                            busy: root.analyzing
                            onClicked: root.analyze()
                        }

                        Text {
                            visible: root.infoErr !== ""
                            width: parent.width; text: root.infoErr; color: Theme.bad; wrapMode: Text.WordWrap
                            horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft
                        }
                        Text {
                            visible: root.infoDetail !== ""
                            width: parent.width; text: root.infoDetail; color: Theme.sub; wrapMode: Text.WrapAnywhere
                            font.pixelSize: units.dp(11); maximumLineCount: 6; elide: Text.ElideRight
                        }

                        Card {
                            visible: root.info !== null
                            width: parent.width; height: resCol.height + 2 * Theme.pad
                            Column {
                                id: resCol
                                x: Theme.pad; y: Theme.pad; width: parent.width - 2 * Theme.pad; spacing: units.gu(1.8)

                                RowLayout {
                                    width: parent.width; spacing: units.gu(1.5)
                                    layoutDirection: root.layoutDirection
                                    Rectangle {
                                        Layout.preferredWidth: units.gu(12); Layout.preferredHeight: units.gu(7)
                                        radius: units.dp(10); color: Theme.surface2; clip: true
                                        Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true
                                            source: root.info ? root.info.thumb : "" }
                                        Rectangle { visible: root.info && root.info.duration > 0; anchors { right: parent.right; bottom: parent.bottom; margins: 4 }
                                            color: "#B0000000"; radius: 4; width: dl.width + 8; height: dl.height + 4
                                            Text { id: dl; anchors.centerIn: parent; color: "white"; font.pixelSize: units.dp(11)
                                                text: root.info ? S.fmtDur(root.info.duration) : "" } }
                                    }
                                    Column {
                                        Layout.fillWidth: true; spacing: 2
                                        Text { width: parent.width; text: root.info ? root.info.title : ""; color: Theme.text; maximumLineCount: 3
                                            wrapMode: Text.Wrap; elide: Text.ElideRight; font.pixelSize: units.dp(14); font.weight: Font.DemiBold
                                            horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                        Text { width: parent.width; color: Theme.sub; font.pixelSize: units.dp(12); elide: Text.ElideRight
                                            text: root.info ? (root.info.uploader + (root.info.site ? "  •  " + root.info.site : "")) : ""
                                            horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                    }
                                }

                                Column {
                                    visible: root.mode === "video" && root.hasFfmpeg
                                    width: parent.width; spacing: units.gu(1)
                                    Text { text: root.tr("quality"); color: Theme.sub; font.pixelSize: units.dp(12); width: parent.width
                                        horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                    Flow {
                                        width: parent.width; spacing: units.gu(1); layoutDirection: root.layoutDirection
                                        Chip { text: root.tr("best"); selected: root.quality === "best"; onClicked: root.quality = "best" }
                                        Repeater {
                                            model: root.info ? root.info.heights.filter(function (h) { return h >= 240 && h <= 4320 }).slice(0, 7) : []
                                            Chip { text: modelData + "p"; selected: root.quality === String(modelData); onClicked: root.quality = String(modelData) }
                                        }
                                    }
                                }
                                Column {
                                    visible: root.mode === "audio"
                                    width: parent.width; spacing: units.gu(1)
                                    Text { text: root.tr("format"); color: Theme.sub; font.pixelSize: units.dp(12); width: parent.width
                                        horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                    Row {
                                        spacing: units.gu(1); layoutDirection: root.layoutDirection
                                        Chip { text: "M4A"; selected: root.afmt === "m4a"; onClicked: root.afmt = "m4a" }
                                        Chip { visible: root.hasFfmpeg; text: "MP3"; selected: root.afmt === "mp3"; onClicked: root.afmt = "mp3" }
                                        Chip { visible: root.hasFfmpeg; text: "OPUS"; selected: root.afmt === "opus"; onClicked: root.afmt = "opus" }
                                    }
                                }

                                PrimaryButton { width: parent.width; text: root.tr("start"); onClicked: root.startDownload() }
                            }
                        }

                        Text {
                            width: parent.width; text: root.tr("about"); color: Theme.sub; font.pixelSize: units.dp(11)
                            wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; topPadding: units.gu(2)
                        }
                    }
                }

                Item {
                    ListView {
                        id: lv
                        anchors.fill: parent
                        model: jobs
                        spacing: units.gu(1.5)
                        topMargin: units.gu(0.5); bottomMargin: units.gu(2)
                        clip: true
                        header: Item {
                            width: lv.width; height: jobs.count ? units.gu(5) : 0; visible: jobs.count > 0
                            RowLayout {
                              anchors { fill: parent; leftMargin: Theme.pad; rightMargin: Theme.pad }
                              layoutDirection: root.layoutDirection
                              Item { Layout.fillWidth: true }
                              Chip {
                                iconName: "check"
                                text: root.tr("clear_done")
                                onClicked: {
                                    for (var i = jobs.count - 1; i >= 0; i--) {
                                        var s = jobs.get(i).st
                                        if (s === "done" || s === "failed" || s === "cancelled") jobs.remove(i)
                                    }
                                }
                              }
                            }
                        }
                        delegate: Item {
                            width: lv.width; height: card.height
                            readonly property bool active: st === "downloading" || st === "processing" || st === "queued"
                            Card {
                                id: card
                                x: Theme.pad; width: parent.width - 2 * Theme.pad
                                height: col.height + 2 * Theme.pad
                                Column {
                                    id: col
                                    x: Theme.pad; y: Theme.pad; width: parent.width - 2 * Theme.pad; spacing: units.gu(1)
                                    RowLayout {
                                        width: parent.width; layoutDirection: root.layoutDirection; spacing: units.gu(1)
                                        Rectangle {
                                            Layout.preferredWidth: units.gu(4.6); Layout.preferredHeight: units.gu(4.6)
                                            radius: width / 2.6; color: Theme.surface2
                                            VIcon { anchors.centerIn: parent; size: units.gu(2.4)
                                                name: mode === "audio" ? "music" : "video"; color: Theme.accentText }
                                        }
                                        Text { Layout.fillWidth: true; text: title || url; color: Theme.text; elide: Text.ElideRight
                                            maximumLineCount: 2; wrapMode: Text.Wrap; font.pixelSize: units.dp(14); font.weight: Font.DemiBold
                                            horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                    }
                                    Bar { visible: active; width: parent.width
                                        value: st === "queued" || (st === "processing") ? -1 : pct
                                        tint: st === "processing" ? Theme.warn : Theme.accent }
                                    RowLayout {
                                        width: parent.width; layoutDirection: root.layoutDirection
                                        Text { Layout.fillWidth: true; font.pixelSize: units.dp(12)
                                            color: st === "done" ? Theme.ok : (st === "failed" ? Theme.bad : Theme.sub)
                                            elide: Text.ElideRight
                                            horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft
                                            text: {
                                                if (st === "failed") return root.tr("s_failed") + " — " + S.err(err, root.lang)
                                                if (err === "updating") return S.err("updating", root.lang)
                                                var base = root.tr("s_" + st)
                                                if (st === "downloading") {
                                                    var p = Math.round(pct) + "%"
                                                    return base + "  " + p + (speed ? "  •  " + speed : "") + (eta ? "  •  " + eta : "")
                                                }
                                                return base
                                            } }
                                        Chip { visible: active; text: root.tr("cancel"); onClicked: py.call("backend.cancel", [jid], function () {}) }
                                        Chip { visible: st === "failed" || st === "cancelled"; text: root.tr("retry")
                                            onClicked: { var u = url, m = mode; jobs.remove(index)
                                                py.call("backend.start_download", [{ url: u, mode: m, quality: "best", afmt: root.afmt }], function () {}) } }
                                        Chip { visible: st === "done" && file !== ""; text: root.tr("export")
                                            onClicked: root.exportFile(file, mode) }
                                        Chip { visible: !active; text: "✕"; onClicked: jobs.remove(index) }
                                    }
                                                                        Text { visible: st === "done" && file !== ""; width: parent.width; color: Theme.sub; font.pixelSize: units.dp(11)
                                        text: root.tr("where") + "\n" + file + "  (" + fsize + ")"; wrapMode: Text.WrapAnywhere }
                                    Text { visible: st === "failed" && detail !== ""; width: parent.width; color: Theme.sub; font.pixelSize: units.dp(11)
                                        text: detail; wrapMode: Text.WrapAnywhere; maximumLineCount: 6; elide: Text.ElideRight }
                                }
                            }
                        }
                    }
                    Column {
                        visible: jobs.count === 0
                        anchors.centerIn: parent; width: parent.width * 0.8; spacing: units.gu(1)
                        Item { width: parent.width; height: units.gu(11)
                            Rectangle { anchors.centerIn: parent; width: units.gu(9); height: width; radius: width / 2.6
                                color: Theme.surface; border.width: 1; border.color: Theme.line
                                VIcon { anchors.centerIn: parent; size: units.gu(4.4); name: "download"; color: Theme.accentText } }
                        }
                        Text { width: parent.width; text: root.tr("q_empty"); color: Theme.text; font.pixelSize: units.dp(17); font.bold: true; horizontalAlignment: Text.AlignHCenter }
                        Text { width: parent.width; text: root.tr("q_empty2"); color: Theme.sub; font.pixelSize: units.dp(13); wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter }
                    }
                }

                Flickable {
                    id: f2
                    contentHeight: c2.height + units.gu(4)
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: c2
                        x: Theme.pad; width: f2.width - 2 * Theme.pad; spacing: units.gu(2)

                        Card {
                            width: parent.width; height: eng.height + 2 * Theme.pad
                            Column {
                                id: eng
                                x: Theme.pad; y: Theme.pad; width: parent.width - 2 * Theme.pad; spacing: units.gu(1.5)
                                Text { width: parent.width; text: root.tr("engine"); color: Theme.text; font.pixelSize: units.dp(17); font.bold: true
                                    horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                Text { width: parent.width; text: root.tr("engine_hint"); color: Theme.sub; font.pixelSize: units.dp(12); wrapMode: Text.WordWrap
                                    horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }

                                Repeater {
                                    model: ["ytdlp", "deno", "ffmpeg"]
                                    delegate: RowLayout {
                                        width: eng.width; layoutDirection: root.layoutDirection; spacing: units.gu(1)
                                        readonly property var ti: root.st.tools && root.st.tools[modelData] ? root.st.tools[modelData] : { installed: false, version: "" }
                                        readonly property bool upd: root.updates[modelData] ? root.updates[modelData].available : false
                                        Column {
                                            Layout.fillWidth: true
                                            Text { width: parent.width; text: root.tr("t_" + modelData); color: Theme.text; font.pixelSize: units.dp(14); elide: Text.ElideRight
                                                horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                            Text { width: parent.width; font.pixelSize: units.dp(12)
                                                color: !ti.installed ? Theme.warn : (upd ? Theme.accentText : Theme.ok)
                                                text: !ti.installed ? root.tr("not_installed") : (ti.version + "  •  " + (upd ? root.tr("avail") : root.tr("up_to_date")))
                                                horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                        }
                                        Chip { visible: !ti.installed || upd; text: ti.installed ? root.tr("update") : root.tr("install")
                                            enabled: !root.engineBusy; onClicked: root.installTools([modelData]) }
                                    }
                                }

                                Bar { visible: root.engineBusy; width: parent.width; value: root.enginePct }
                                Text { visible: root.engineBusy; width: parent.width; text: root.engineMsg; color: Theme.sub; elide: Text.ElideMiddle; font.pixelSize: units.dp(12) }
                                Text { visible: root.engineErr !== ""; width: parent.width; text: root.engineErr; color: Theme.bad; wrapMode: Text.WordWrap }

                                Row {
                                    spacing: units.gu(1); layoutDirection: root.layoutDirection
                                    Chip { text: root.tr("check_updates"); enabled: !root.engineBusy && root.hasYtdlp
                                        onClicked: py.call("backend.check_updates", [], function () {}) }
                                    Chip { text: root.tr("update_all"); selected: true; enabled: !root.engineBusy
                                        onClicked: root.installTools(["ytdlp", "deno", "ffmpeg"]) }
                                }
                            }
                        }

                        Card {
                            width: parent.width; height: opt.height + 2 * Theme.pad
                            Column {
                                id: opt
                                x: Theme.pad; y: Theme.pad; width: parent.width - 2 * Theme.pad; spacing: units.gu(2)
                                RowLayout {
                                    width: parent.width; layoutDirection: root.layoutDirection; spacing: units.gu(1)
                                    Column {
                                        Layout.fillWidth: true
                                        Text { width: parent.width; text: root.tr("auto_update"); color: Theme.text; font.pixelSize: units.dp(14)
                                            horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                        Text { width: parent.width; text: root.tr("auto_update_d"); color: Theme.sub; font.pixelSize: units.dp(12); wrapMode: Text.WordWrap
                                            horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                    }
                                    Toggle { checked: root.cfg.auto_update; onToggled: root.saveCfg("auto_update", value) }
                                }
                                Column {
                                    width: parent.width; spacing: units.gu(1)
                                    Text { width: parent.width; text: root.tr("lang"); color: Theme.sub; font.pixelSize: units.dp(12)
                                        horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                    Row {
                                        spacing: units.gu(1); layoutDirection: root.layoutDirection
                                        Chip { text: "العربية"; selected: root.lang === "ar"; onClicked: root.lang = "ar" }
                                        Chip { text: "English"; selected: root.lang === "en"; onClicked: root.lang = "en" }
                                    }
                                }
                            }
                        }

                        Card {
                            width: parent.width; height: fol.height + 2 * Theme.pad
                            Column {
                                id: fol
                                x: Theme.pad; y: Theme.pad; width: parent.width - 2 * Theme.pad; spacing: units.gu(1)
                                Text { width: parent.width; text: root.tr("folders"); color: Theme.text; font.pixelSize: units.dp(15); font.bold: true
                                    horizontalAlignment: root.lang === "ar" ? Text.AlignRight : Text.AlignLeft }
                                Text { width: parent.width; text: root.tr("video_dir") + ": " + root.cfg.video_dir; color: Theme.sub; font.pixelSize: units.dp(12); wrapMode: Text.WrapAnywhere }
                                Text { width: parent.width; text: root.tr("audio_dir") + ": " + root.cfg.audio_dir; color: Theme.sub; font.pixelSize: units.dp(12); wrapMode: Text.WrapAnywhere }
                                Text { width: parent.width; text: root.tr("where"); color: Theme.text; font.pixelSize: units.dp(12); wrapMode: Text.Wrap }
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: units.gu(8)
                color: Theme.surface
                Rectangle { width: parent.width; height: 1; color: Theme.line }
                RowLayout {
                    anchors.fill: parent
                    layoutDirection: root.layoutDirection
                    spacing: 0
                    Repeater {
                        model: [
                            { k: "tab_dl", ic: "download" },
                            { k: "tab_q", ic: "list" },
                            { k: "tab_set", ic: "sliders" }
                        ]
                        delegate: Item {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            readonly property bool on: root.tab === index
                            Column {
                                anchors.centerIn: parent; spacing: 2
                                VIcon { anchors.horizontalCenter: parent.horizontalCenter; name: modelData.ic; size: units.dp(26)
                                    color: on ? Theme.accentText : Theme.sub }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.tr(modelData.k); font.pixelSize: units.dp(12)
                                    color: on ? Theme.accentText : Theme.sub; font.weight: on ? Font.DemiBold : Font.Normal }
                            }
                            Rectangle { visible: on; width: units.gu(5); height: 3; radius: 2; color: Theme.accentText
                                anchors { top: parent.top; horizontalCenter: parent.horizontalCenter } }
                            MouseArea { anchors.fill: parent; onClicked: root.tab = index }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: exportLayer
        anchors.fill: parent; visible: false; z: 1000; color: Theme.bg
        ContentPeerPicker {
            anchors.fill: parent
            showTitle: true
            handler: ContentHandler.Destination
            contentType: root.exportKind === "audio" ? ContentType.Music : ContentType.Videos
            onPeerSelected: {
                peer.selectionType = ContentTransfer.Single
                root.exportMsg = ""
                root.activeTransfer = peer.request()
                root.activeTransfer.items = [exportItemComp.createObject(root, { "url": "file://" + encodeURI(root.exportPath).replace(/#/g, "%23").replace(/\?/g, "%3F") })]
                root.activeTransfer.state = ContentTransfer.Charged
                root.exportDone()
            }
            onCancelPressed: root.exportDone()
        }
    }
}
