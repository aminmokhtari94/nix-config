import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import Quickshell.Wayland
import "theme.js" as Theme

ShellRoot {
    id: root

    // [{ file, name, caption }], written by the aerials command.
    readonly property var videos: JSON.parse(Quickshell.env("AERIALS_PLAYLIST") || "[]")
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null
    readonly property var battery: UPower.displayDevice
    readonly property var colors: ({
        fg: "#ffffff", fgMuted: "#d0ffffff", surface: "#50ffffff",
        accent: Theme.palette.accent, accent2: Theme.palette.accent2
    })

    function shuffled(list) {
        const out = list.slice();
        for (let i = out.length - 1; i > 0; i--) {
            const j = Math.floor(Math.random() * (i + 1));
            [out[i], out[j]] = [out[j], out[i]];
        }
        return out;
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    FontLoader { id: regular; source: "fonts/Vazirmatn-Regular.ttf" }
    FontLoader { id: bold; source: "fonts/Vazirmatn-Bold.ttf" }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window
            required property var modelData
            property var queue: []
            property var current: null
            property int failures: 0

            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "aerials"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            function next() {
                // Give up once every video has failed in a row; the clock stays.
                if (failures >= root.videos.length) {
                    current = null;
                    return;
                }
                if (!queue.length) {
                    queue = root.shuffled(root.videos);
                    if (queue.length > 1 && queue[0].file === current?.file)
                        queue.push(queue.shift());
                }
                current = queue.shift();
                video.source = "file://" + current.file.split("/").map(encodeURIComponent).join("/");
                video.play();
            }

            MediaPlayer {
                id: video
                videoOutput: output
                loops: root.videos.length === 1 ? MediaPlayer.Infinite : 1
                onMediaStatusChanged: if (mediaStatus === MediaPlayer.EndOfMedia) Qt.callLater(window.next)
                onPositionChanged: if (video.position > 0) window.failures = 0
                onErrorOccurred: (error, message) => {
                    console.warn("cannot play", window.current?.file, message);
                    window.failures++;
                    Qt.callLater(window.next);
                }
            }
            Component.onCompleted: next()

            Item {
                id: scene
                anchors.fill: parent
                focus: true
                Keys.onPressed: Qt.quit()
                NumberAnimation on opacity { from: 0; to: 1; duration: 900 }

                Rectangle { anchors.fill: parent; color: "black" }
                VideoOutput {
                    id: output
                    anchors.fill: parent
                    fillMode: VideoOutput.PreserveAspectCrop
                    // Fade through black between videos.
                    opacity: video.position > 0 && (video.loops !== 1 || video.duration - video.position > 1500) ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 1300; easing.type: Easing.InOutQuad } }
                }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: parent.height * 0.45
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 1; color: "#b0000000" }
                    }
                }

                Today {
                    anchors { left: parent.left; bottom: parent.bottom; margins: 56 }
                    now: clock.date
                    colors: root.colors
                }

                Column {
                    anchors { right: parent.right; bottom: parent.bottom; margins: 56 }
                    width: parent.width * 0.4
                    spacing: 2

                    component Line: Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        visible: text !== ""
                        color: root.colors.fgMuted
                        font { family: regular.name; pixelSize: 15 }
                    }
                    Line {
                        text: root.player?.trackTitle
                              ? "♪ " + [root.player.trackTitle, root.player.trackArtist].filter(Boolean).join(" · ") : ""
                    }
                    Line {
                        text: window.current?.name ?? (root.videos.length ? "" : "No videos yet: run “aerials download”")
                        color: root.colors.fg
                        font { family: bold.name; weight: Font.Bold; pixelSize: 24 }
                    }
                    Line { text: window.current?.caption ?? "" }
                    Line {
                        text: root.battery?.isLaptopBattery ? "Battery " + Math.round(root.battery.percentage * 100) + "%" : ""
                        font.pixelSize: 12
                    }
                }

                MouseArea {
                    property point origin: Qt.point(-1, -1)
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.BlankCursor
                    onPressed: Qt.quit()
                    onWheel: Qt.quit()
                    onPositionChanged: mouse => {
                        // The first event only reports where the pointer already was.
                        if (origin.x < 0)
                            origin = Qt.point(mouse.x, mouse.y);
                        else if (Math.abs(mouse.x - origin.x) + Math.abs(mouse.y - origin.y) > 8)
                            Qt.quit();
                    }
                }
            }
        }
    }
}
