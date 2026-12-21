/*
 * Swiftify, a spotify player for desktop
 * Copyright (C) 2026  shred0s
 * Copyright (C) 2026  ImAlekz (modified for Swifty)
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

pragma ComponentBehavior: Bound
import QtQuick
import Swifty

// minimise, maximise and close, for compositors that do not draw their own,
// each on a shape of its own as the top bar's other buttons are
Item {
    id: root

    required property Window window
    property bool compact: false
    property MaterialScheme scheme: Appearance.colors

    // a finger first grows the buttons, then presses one. the mouse is unchanged
    property bool expanded: false
    readonly property int restSize: compact ? 28 : 36
    readonly property int buttonSize: expanded ? 48 : restSize

    // the resting size, so nothing laid out around the buttons moves as they grow
    implicitWidth: restSize * 3 + row.spacing * 2
    implicitHeight: restSize

    Timer {
        id: shrink
        interval: 3000
        running: root.expanded
        onTriggered: root.expanded = false
    }

    Row {
        id: row
        spacing: root.expanded ? 10 : 4

        ToolbarButton {
            objectName: "closeWindowButton"
            scheme: root.scheme
            size: root.buttonSize
            iconSize: root.expanded ? 22 : root.compact ? 15 : 18
            Behavior on size { ElementMoveFast {} }
            shape: "cookie9"
            shapeHoverColor: root.scheme.errorContainer
            shapePressedColor: root.scheme.errorContainerActive
            symbol: "close"
            tooltip: "Close window"
            onClicked: root.window.close()
        }
        ToolbarButton {
            objectName: "maximizeWindowButton"
            scheme: root.scheme
            size: root.buttonSize
            iconSize: root.expanded ? 22 : root.compact ? 14 : 16
            Behavior on size { ElementMoveFast {} }
            shape: "cookie6"
            symbol: root.window.visibility === Window.Maximized ? "close_fullscreen" : "open_in_full"
            tooltip: root.window.visibility === Window.Maximized ? "Restore" : "Maximize"
            onClicked: root.window.visibility === Window.Maximized ? root.window.showNormal() : root.window.showMaximized()
        }
        ToolbarButton {
            objectName: "minimizeWindowButton"
            scheme: root.scheme
            size: root.buttonSize
            iconSize: root.expanded ? 22 : root.compact ? 15 : 18
            Behavior on size { ElementMoveFast {} }
            shape: "pill"
            turnsOnHover: false
            symbol: "remove"
            tooltip: "Minimize"
            onClicked: root.window.showMinimized()
        }
    }

    // takes the first touch so it cannot close the window by accident
    MultiPointTouchArea {
        objectName: "windowControlsTouchGuard"
        anchors.fill: parent
        anchors.margins: -10
        enabled: !root.expanded
        mouseEnabled: false
        onPressed: root.expanded = true
    }
}
