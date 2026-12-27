import QtQuick
import "jalali.js" as Jalali

// Clock, Jalali and Gregorian dates, and progress through the Jalali year.
// Shared by the emrooz overlay and the aerials screensaver.
Item {
    id: root

    required property date now
    // Needs fg, fgMuted, surface, accent and accent2.
    required property var colors
    readonly property var jalali: Jalali.fromGregorian(now.getFullYear(), now.getMonth() + 1, now.getDate())
    readonly property real progress: Jalali.yearProgress(jalali)

    implicitWidth: 390
    implicitHeight: caption.y + caption.height

    FontLoader { id: light; source: "fonts/Vazirmatn-Light.ttf" }
    FontLoader { id: regular; source: "fonts/Vazirmatn-Regular.ttf" }
    FontLoader { id: bold; source: "fonts/Vazirmatn-Bold.ttf" }

    Text {
        id: time
        y: -26 // the font leaves a lot of room above the digits
        text: Qt.formatTime(root.now, "HH:mm")
        color: root.colors.fg
        font { family: light.name; weight: Font.Light; pixelSize: 116 }
    }
    Text {
        id: jalaliDate
        anchors { top: time.bottom; topMargin: -34 }
        text: Jalali.WEEKDAYS[root.now.getDay()] + " " + Jalali.digits(root.jalali.d) + " "
              + Jalali.MONTHS[root.jalali.m - 1] + " " + Jalali.digits(root.jalali.y)
        color: root.colors.accent
        font { family: bold.name; weight: Font.Bold; pixelSize: 26 }
    }
    Text {
        id: gregorianDate
        anchors { top: jalaliDate.bottom; topMargin: 2 }
        text: root.now.toLocaleDateString(Qt.locale("en_US"), "dddd, d MMMM yyyy")
        color: root.colors.fgMuted
        font { family: regular.name; pixelSize: 15 }
    }
    Rectangle {
        id: bar
        anchors { left: parent.left; right: parent.right; top: gregorianDate.bottom; topMargin: 22 }
        height: 6; radius: 3
        color: root.colors.surface
        Rectangle {
            width: parent.width * root.progress
            height: parent.height; radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: root.colors.accent }
                GradientStop { position: 1; color: root.colors.accent2 }
            }
        }
    }
    Text {
        id: caption
        anchors { top: bar.bottom; topMargin: 6 }
        text: Math.floor(root.progress * 100) + "% of " + root.jalali.y + " is behind you"
        color: root.colors.fgMuted
        font { family: regular.name; pixelSize: 12 }
    }
}
