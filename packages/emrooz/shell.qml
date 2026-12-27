import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import Quickshell.Wayland
import "jalali.js" as Jalali
import "theme.js" as Theme

PanelWindow {
    id: root

    readonly property var c: Theme.palette
    readonly property date now: clock.date
    readonly property var today: Jalali.fromGregorian(now.getFullYear(), now.getMonth() + 1, now.getDate())
    // Months away from the current one; the calendar shows today's month at 0.
    property int offset: 0
    readonly property var shown: Jalali.shiftMonth(today.y, today.m, offset)
    readonly property var player: Mpris.players.values.find(p => p.isPlaying)
                                  ?? Mpris.players.values.find(p => p.trackTitle) ?? null
    readonly property var battery: UPower.displayDevice
    readonly property string journalDir: Quickshell.env("JOURNALS")
                                         || Quickshell.env("HOME") + "/Documents/Logbook/Journal"
    property string status: ""
    property bool failed: false

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "emrooz"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function saveNote() {
        const text = note.text.trim();
        if (!text || writer.running)
            return;
        const file = Qt.formatDate(now, "yyyy-MM-dd") + ".md";
        // Passed as arguments, never interpolated into the script.
        writer.command = ["sh", "-c",
            'mkdir -p "$1" && printf -- "- %s %s\\n" "$3" "$4" >> "$1/$2"',
            "sh", journalDir, file, Qt.formatTime(now, "HH:mm"), text];
        writer.file = file;
        writer.running = true;
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    FontLoader { id: regular; source: "fonts/Vazirmatn-Regular.ttf" }
    FontLoader { id: bold; source: "fonts/Vazirmatn-Bold.ttf" }

    Process {
        id: writer
        property string file
        onExited: code => {
            root.failed = code !== 0;
            root.status = root.failed ? "Could not write to " + root.journalDir : "Saved to " + file;
            if (!root.failed)
                note.clear();
        }
    }

    component Label: Text {
        color: root.c.fg
        font.family: regular.name
        font.pixelSize: 14
    }

    component IconButton: Rectangle {
        id: button
        property string path
        property real size: 34
        signal clicked
        width: size; height: size; radius: size / 2
        color: area.containsMouse ? root.c.surfaceAlt : root.c.surface
        opacity: enabled ? 1 : 0.35
        Shape {
            anchors.centerIn: parent
            width: 24; height: 24
            scale: button.size / 44
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: root.c.fg
                strokeColor: "transparent"
                PathSvg { path: button.path }
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    // Dimmed backdrop; clicking it closes the overlay.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.55 * card.opacity
        MouseArea { anchors.fill: parent; onClicked: Qt.quit() }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 920; height: 540
        radius: Theme.rounding * 2
        color: root.c.bg
        border { width: 1; color: root.c.surfaceAlt }
        MouseArea { anchors.fill: parent } // keep clicks off the backdrop

        ParallelAnimation {
            running: true
            NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: 140 }
            NumberAnimation { target: card; property: "scale"; from: 0.96; to: 1; duration: 220; easing.type: Easing.OutCubic }
        }

        // Left: today and media
        Item {
            id: left
            anchors { left: parent.left; top: parent.top; bottom: noteBox.top; margins: 32 }
            width: 390

            Today {
                anchors { left: parent.left; right: parent.right; top: parent.top }
                now: root.now
                colors: root.c
            }

            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 92
                radius: Theme.rounding
                color: root.c.bgAlt

                Rectangle {
                    id: art
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 14 }
                    width: 64; height: 64; radius: 8
                    color: root.c.surface
                    clip: true
                    Label { anchors.centerIn: parent; text: "♪"; font.pixelSize: 26; color: root.c.accent2 }
                    Image {
                        anchors.fill: parent
                        source: root.player?.trackArtUrl ?? ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }
                Column {
                    anchors { left: art.right; right: controls.left; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 10 }
                    Label {
                        width: parent.width
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: root.player?.trackTitle || "Nothing playing"
                        font { family: bold.name; weight: Font.Bold }
                    }
                    Label {
                        width: parent.width
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: root.player ? (root.player.trackArtist || root.player.identity) : "Enjoy the quiet"
                        color: root.c.fgMuted
                        font.pixelSize: 12
                    }
                }
                Row {
                    id: controls
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 14 }
                    spacing: 6
                    visible: root.player !== null
                    width: visible ? implicitWidth : 0
                    IconButton {
                        path: "M6 5h3v14H6z M20 5v14L9.5 12z"
                        enabled: root.player?.canGoPrevious ?? false
                        onClicked: root.player.previous()
                    }
                    IconButton {
                        path: root.player?.isPlaying ? "M6 5h4v14H6z M14 5h4v14h-4z" : "M7 4v16l13-8z"
                        enabled: root.player?.canTogglePlaying ?? false
                        onClicked: root.player.togglePlaying()
                    }
                    IconButton {
                        path: "M15 5h3v14h-3z M4 5v14l10.5-7z"
                        enabled: root.player?.canGoNext ?? false
                        onClicked: root.player.next()
                    }
                }
            }
        }

        // Right: Jalali month, Saturday first, right to left
        Item {
            id: calendar
            readonly property real cell: width / 7
            anchors { left: left.right; right: parent.right; top: parent.top; bottom: noteBox.top; margins: 32; leftMargin: 40 }

            Label {
                id: month
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: -4 }
                text: Jalali.MONTHS[root.shown.m - 1] + " " + Jalali.digits(root.shown.y)
                font { family: bold.name; weight: Font.Bold; pixelSize: 20 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.offset = 0 }
            }
            // Right-to-left calendar: the next month is to the left.
            IconButton {
                anchors { left: parent.left; verticalCenter: month.verticalCenter }
                size: 30
                path: "M15.5 4.5L17 6l-6 6 6 6-1.5 1.5L8 12z"
                onClicked: root.offset++
            }
            IconButton {
                anchors { right: parent.right; verticalCenter: month.verticalCenter }
                size: 30
                path: "M8.5 4.5L7 6l6 6-6 6 1.5 1.5L16 12z"
                onClicked: root.offset--
            }

            Row {
                id: letters
                anchors { left: parent.left; right: parent.right; top: month.bottom; topMargin: 12 }
                layoutDirection: Qt.RightToLeft
                Repeater {
                    model: Jalali.WEEK_LETTERS
                    Label {
                        required property string modelData
                        required property int index
                        width: calendar.cell
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: index === 6 ? root.c.urgent : root.c.fgMuted
                        font.pixelSize: 13
                    }
                }
            }
            Grid {
                anchors { left: parent.left; right: parent.right; top: letters.bottom; topMargin: 4 }
                columns: 7
                layoutDirection: Qt.RightToLeft
                Repeater {
                    model: Jalali.monthCells(root.shown.y, root.shown.m)
                    Item {
                        id: day
                        required property var modelData
                        readonly property bool isToday: root.offset === 0 && modelData?.day === root.today.d
                        width: calendar.cell; height: 52
                        Rectangle {
                            anchors.centerIn: parent
                            width: 46; height: 46; radius: Theme.rounding
                            visible: day.isToday
                            gradient: Gradient {
                                GradientStop { position: 0; color: root.c.accent }
                                GradientStop { position: 1; color: root.c.accent2 }
                            }
                        }
                        Column {
                            visible: day.modelData !== null
                            anchors.centerIn: parent
                            spacing: -5
                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Jalali.digits(day.modelData?.day ?? "")
                                color: day.isToday ? root.c.bg : day.modelData?.friday ? root.c.urgent : root.c.fg
                                font { family: day.isToday ? bold.name : regular.name; weight: day.isToday ? Font.Bold : Font.Normal; pixelSize: 18 }
                            }
                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: day.modelData?.gday ?? ""
                                color: day.isToday ? root.c.bg : root.c.fgMuted
                                font.pixelSize: 10
                            }
                        }
                    }
                }
            }
        }

        // Bottom: quick note into today's journal
        Rectangle {
            id: noteBox
            anchors { left: parent.left; right: power.left; bottom: parent.bottom; margins: 32; bottomMargin: 28; rightMargin: power.visible ? 20 : 0 }
            height: 46
            radius: Theme.rounding
            color: root.c.surface
            border { width: 1; color: note.text ? root.c.accent : root.c.surfaceAlt }

            TextInput {
                id: note
                anchors { left: parent.left; right: state.left; verticalCenter: parent.verticalCenter; leftMargin: 16; rightMargin: 12 }
                focus: true
                clip: true
                color: root.c.fg
                selectionColor: root.c.accent2
                font { family: regular.name; pixelSize: 15 }
                onTextEdited: root.status = ""
                onAccepted: root.saveNote()
                Keys.onEscapePressed: Qt.quit()
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_PageDown) root.offset++;
                    else if (event.key === Qt.Key_PageUp) root.offset--;
                    else return;
                    event.accepted = true;
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !note.text && !root.status
                    text: "Write a note for today…"
                    color: root.c.fgMuted
                    font.pixelSize: 15
                }
            }
            Label {
                id: state
                anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 16 }
                text: root.status || (note.text ? "Enter to save" : "")
                color: root.failed && root.status ? root.c.urgent : root.status ? root.c.ok : root.c.fgMuted
                font.pixelSize: 12
            }
        }
        Item {
            id: power
            visible: root.battery?.isLaptopBattery ?? false
            anchors { right: parent.right; verticalCenter: noteBox.verticalCenter; rightMargin: visible ? 32 : 12 }
            width: visible ? 92 : 0; height: 46
            readonly property real level: root.battery?.percentage ?? 0
            readonly property bool charging: root.battery?.state === UPowerDeviceState.Charging
                                             || root.battery?.state === UPowerDeviceState.FullyCharged
            Rectangle {
                id: shell
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                width: 38; height: 18; radius: 5
                color: "transparent"
                border { width: 1.5; color: root.c.fgMuted }
                Rectangle {
                    x: 3.5; y: 3.5
                    width: Math.max(2, (parent.width - 7) * power.level); height: parent.height - 7
                    radius: 2
                    color: power.charging ? root.c.ok : power.level <= 0.2 ? root.c.urgent : root.c.accent2
                }
            }
            Label {
                anchors { left: shell.right; verticalCenter: parent.verticalCenter; leftMargin: 10 }
                text: Math.round(power.level * 100) + "%"
            }
        }
    }
}
