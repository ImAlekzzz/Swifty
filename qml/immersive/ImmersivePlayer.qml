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

// the immersive player (FullscreenPlayerView): the cover's colours poured over
// the window, what is playing, one of lyrics, the queue, the sleep timer or
// Sound beside it, and the spectrum along the bottom. it is always dark, and
// while it is open the keys drive playback: space, ←/→ to seek, ↑/↓ for the
// volume, and Esc to leave.
FocusScope {
    id: root

    signal closeRequested()

    property MaterialScheme scheme: PlayerStyle.darkScheme
    property real windowControlsTopInset: 0

    readonly property bool lyricsAvailable: Player.loadingLyrics || (Player.hasLyrics && Player.lyrics.count > 0)
    /// the switch's segments, in order; "" is the artwork alone
    readonly property list<string> panels: ["", "lyrics", "queue", "sleep", "audio"]

    /// what the layout makes room for beside the artwork
    property string panel
    /// what the panel area shows: the panel, or the one still sliding away
    property string shownPanel
    property real panelOpacity: 1
    /// how far the panel sits off to the right of its place, 0 to 1
    property real panelShift: 0
    /// true while a panel arrives or leaves, so the layout eases rather than
    /// snapping; resizing the window still snaps
    property bool layoutMoving: false

    property bool lyricsFullscreen: false
    /// whether going fullscreen was the lyrics' doing, so leaving undoes it
    property bool lyricsTookScreen: false
    property int savedVisibility: Window.Windowed
    readonly property bool lyricsFill: lyricsFullscreen && panel === "lyrics"

    function setLyricsFullscreen(enable: bool) {
        if (lyricsFullscreen === enable || (enable && !lyricsAvailable)) {
            return
        }
        lyricsFullscreen = enable
        const win = root.Window.window
        if (enable) {
            if (panel !== "lyrics") {
                swapPanel("lyrics", true)
            }
            lyricsTookScreen = win !== null && win.visibility !== Window.FullScreen
            if (lyricsTookScreen) {
                savedVisibility = win.visibility
                win.showFullScreen()
            }
        } else if (lyricsTookScreen) {
            lyricsTookScreen = false
            if (win && savedVisibility === Window.Maximized) {
                win.showMaximized()
            } else if (win) {
                win.showNormal()
            }
        }
    }

    Component.onDestruction: setLyricsFullscreen(false)

    readonly property bool usesPanelLayout: panel.length > 0
    readonly property bool showsSpectrum: !lyricsFill && Settings.visualizersEnabled && !Settings.circularVisualizer

    readonly property real metadataWidth: Math.max(300, Math.min(400, width * 0.32))
    readonly property real horizontalPadding: Math.max(28, Math.min(64, width * 0.05))
    readonly property real rowSpace: Math.min(1250, width - 2 * horizontalPadding)
    readonly property real gap: Math.max(32, Math.min(72, width * 0.055))
    readonly property bool sideBySide: usesPanelLayout && !lyricsFill && rowSpace >= 900
    readonly property bool panelOnly: usesPanelLayout && !sideBySide
    readonly property real panelWidth: sideBySide ? Math.min(540, (rowSpace - gap) / 2) : (lyricsFill ? Math.min(1400, width - 2 * horizontalPadding) : rowSpace)
    readonly property real nowPlayingWidth: sideBySide ? Math.min(500, rowSpace - gap - panelWidth) : Math.min(620, rowSpace)
    readonly property real rowWidth: sideBySide ? nowPlayingWidth + gap + panelWidth : nowPlayingWidth
    readonly property real lyricsBarSpace: lyricsFill ? lyricsBar.height + 16 : 0
    readonly property real panelHeight: lyricsFill ? Math.max(0, immersiveLayout.contentHeight - lyricsBarSpace)
                                                   : Math.min(520, immersiveLayout.contentHeight)
    // where the panel stands when shown, worked out from the panel layout
    // whether or not it is in use, so a panel sliding away keeps its track
    readonly property real panelX: sideBySide ? (width - rowWidth) / 2 + nowPlayingWidth + gap
                                              : (width - panelWidth) / 2
    readonly property real panelSlide: Math.min(140, panelWidth * 0.3)
    /// the mac's traffic lights stay over the top-left corner
    readonly property real titleBarInset: App.macOS ? Math.max(28, SafeArea.margins.top) : windowControlsTopInset

    component LayoutMotion: NumberAnimation {
        duration: Appearance.motion(500)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.curves.expressiveDefaultSpatial
    }

    function resolvedPanel(preference: string): string {
        if (preference === "artwork" || panels.indexOf(preference) < 0) {
            return ""
        }
        return preference === "lyrics" && !lyricsAvailable ? "" : preference
    }

    // a panel opening slides in from the right, fading in, while the cover
    // and its controls move aside for it; closing, it slides back out,
    // fading, as they return to the middle. one panel for another fades
    // across where it stands. a change the player makes on its own, such as
    // lyrics going missing, is not remembered as the person's choice.
    property string pendingPanel
    property bool pendingRemembers: true

    function swapPanel(next: string, remembers: bool) {
        if (next === panel && !swap.running && !leavePanel.running) {
            return
        }
        pendingPanel = next
        pendingRemembers = remembers
        swap.stop()
        enterPanel.stop()
        leavePanel.stop()
        if (next.length > 0 && panel.length === 0) {
            commitPanel()
            if (shownPanel !== next) {
                shownPanel = next
                panelOpacity = 0
                panelShift = 1
            }
            enterPanel.start()
        } else if (next.length === 0) {
            commitPanel()
            leavePanel.start()
        } else {
            swap.start()
        }
    }

    function commitPanel() {
        if (pendingRemembers) {
            Settings.immersivePlayerPanel = pendingPanel.length > 0 ? pendingPanel : "artwork"
        }
        if (pendingPanel.length > 0 !== usesPanelLayout) {
            layoutMoving = true
            settle.restart()
        }
        panel = pendingPanel
    }

    ParallelAnimation {
        id: enterPanel
        LayoutMotion { target: root; property: "panelShift"; to: 0 }
        NumberAnimation { target: root; property: "panelOpacity"; to: 1; duration: Appearance.duration(320); easing.type: Easing.OutCubic }
    }

    SequentialAnimation {
        id: leavePanel
        ParallelAnimation {
            LayoutMotion { target: root; property: "panelShift"; to: 1 }
            NumberAnimation { target: root; property: "panelOpacity"; to: 0; duration: Appearance.duration(260); easing.type: Easing.OutQuad }
        }
        ScriptAction {
            script: if (root.panel.length === 0) root.shownPanel = ""
        }
    }

    SequentialAnimation {
        id: swap
        NumberAnimation {
            target: root
            property: "panelOpacity"
            to: 0
            duration: Appearance.duration(160)
            easing.type: Easing.OutQuad
        }
        ScriptAction {
            script: {
                root.commitPanel()
                root.shownPanel = root.pendingPanel
                root.panelShift = 0
            }
        }
        NumberAnimation {
            target: root
            property: "panelOpacity"
            to: 1
            duration: Appearance.duration(380)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.curves.emphasizedDecel
        }
    }

    Timer {
        id: settle
        interval: 520
        onTriggered: root.layoutMoving = false
    }

    onLyricsAvailableChanged: {
        if (!lyricsAvailable && panel === "lyrics") {
            swapPanel("", false)
        } else if (lyricsAvailable && panel.length === 0 && Settings.immersivePlayerPanel === "lyrics") {
            swapPanel("lyrics", false)
        }
    }

    Component.onCompleted: {
        panel = resolvedPanel(Settings.immersivePlayerPanel)
        shownPanel = panel
        forceActiveFocus()
    }

    Keys.onPressed: (event) => {
        switch (event.key) {
        case Qt.Key_Space:
            Player.togglePlayback()
            break
        case Qt.Key_Escape:
            if (root.lyricsFill) {
                root.setLyricsFullscreen(false)
            } else {
                root.closeRequested()
            }
            break
        case Qt.Key_Left:
            Player.seekBy(-10000)
            break
        case Qt.Key_Right:
            Player.seekBy(10000)
            break
        case Qt.Key_Up:
            Player.setVolume(Math.min(Player.volume + 0.05, 1))
            break
        case Qt.Key_Down:
            Player.setVolume(Math.max(Player.volume - 0.05, 0))
            break
        default:
            return
        }
        event.accepted = true
    }

    ImmersiveLayout {
        id: immersiveLayout
        windowWidth: root.width
        windowHeight: root.height - (topBar.height - immersiveLayout.topBarHeight)
        showsSpectrum: root.showsSpectrum
        showsPanel: root.sideBySide
        circular: Settings.visualizersEnabled && Settings.circularVisualizer
    }

    LiquidBackdrop {
        id: backdrop
        anchors.fill: parent
        shown: root.visible
    }

    // a click anywhere empty takes the keys back from whatever had them
    TapHandler {
        onTapped: root.forceActiveFocus()
    }

    // --- top bar -------------------------------------------------------------------

    Item {
        id: topBar
        width: parent.width
        height: Math.max(immersiveLayout.topBarHeight, immersiveClose.y + immersiveClose.height + 2)

        // behind the buttons so presses on controls never reach the drag handler
        Item {
            anchors.fill: parent

            DragHandler {
                target: null
                grabPermissions: PointerHandler.TakeOverForbidden
                onActiveChanged: if (active) root.Window.window.startSystemMove()
            }
            TapHandler {
                acceptedButtons: Qt.LeftButton
                onDoubleTapped: {
                    const window = root.Window.window
                    window.visibility === Window.Maximized ? window.showNormal() : window.showMaximized()
                }
            }
        }

        IconButton {
            id: immersiveClose
            objectName: "immersiveCloseButton"
            anchors.left: parent.left
            anchors.leftMargin: 24
            y: Math.max(18, root.titleBarInset + 6)
            scheme: root.scheme
            symbol: "close"
            size: 34
            iconSize: 18
            iconColor: "white"
            colBackground: Qt.rgba(1, 1, 1, 0.12)
            colBackgroundHover: Qt.rgba(1, 1, 1, 0.2)
            colRipple: Qt.rgba(1, 1, 1, 0.24)
            backgroundItem.border.width: 1
            backgroundItem.border.color: Qt.rgba(1, 1, 1, 0.14)
            tooltip: "Close Immersive Player"
            onClicked: root.closeRequested()
        }

        IconButton {
            objectName: "immersiveLyricsFullscreenButton"
            anchors.left: immersiveClose.right
            anchors.leftMargin: 8
            y: immersiveClose.y
            visible: root.panel === "lyrics"
            scheme: root.scheme
            symbol: root.lyricsFill ? "close_fullscreen" : "open_in_full"
            size: 34
            iconSize: 18
            iconColor: "white"
            colBackground: Qt.rgba(1, 1, 1, root.lyricsFill ? 0.24 : 0.12)
            colBackgroundHover: Qt.rgba(1, 1, 1, 0.2)
            colRipple: Qt.rgba(1, 1, 1, 0.24)
            tooltip: root.lyricsFill ? "Exit Fullscreen Lyrics" : "Fullscreen Lyrics"
            onClicked: root.setLyricsFullscreen(!root.lyricsFill)
        }

        SegmentedControl {
            id: switcher
            objectName: "immersiveSwitcher"
            anchors.right: parent.right
            anchors.rightMargin: 24
            y: 18
            scheme: root.scheme
            segmentHeight: 30
            horizontalPadding: 12
            iconSize: 19
            trackColor: Qt.rgba(1, 1, 1, 0.12)
            indicatorColor: Qt.rgba(1, 1, 1, 0.92)
            contentColor: Qt.rgba(1, 1, 1, 0.86)
            selectedContentColor: "#141414"
            currentIndex: root.panels.indexOf(root.panel)
            segments: [
                Segment { symbol: "image"; tooltip: "Artwork" },
                Segment { symbol: "lyrics"; tooltip: "Lyrics"; enabled: root.lyricsAvailable },
                Segment { symbol: "queue_music"; tooltip: "Playing Next" },
                Segment { symbol: "bedtime"; tooltip: "Sleep Timer" },
                Segment { symbol: "tune"; tooltip: "Sound" }
            ]
            onActivated: (index) => {
                const next = root.panels[index]
                if (next !== "lyrics" || root.lyricsAvailable) {
                    if (next !== "lyrics") {
                        root.setLyricsFullscreen(false)
                    }
                    root.swapPanel(next, true)
                }
            }
        }

        LoadingSpinner {
            anchors.horizontalCenter: switcher.horizontalCenter
            anchors.bottom: switcher.top
            anchors.bottomMargin: 2
            width: 12
            height: 12
            Reveal.shown: Player.loadingLyrics
            running: visible
            color: "white"
            trackColor: Qt.rgba(1, 1, 1, 0.16)
        }
    }

    // --- content -------------------------------------------------------------------

    Item {
        id: content
        y: topBar.height
        width: parent.width
        height: immersiveLayout.contentHeight

        ImmersiveNowPlaying {
            id: nowPlaying
            objectName: "immersiveNowPlaying"
            Reveal.shown: Player.hasSong && !root.panelOnly
            layout: immersiveLayout
            metadataWidth: Math.min(root.metadataWidth, root.nowPlayingWidth)
            animateLayout: root.layoutMoving
            scheme: root.scheme
            width: root.nowPlayingWidth
            x: (content.width - root.rowWidth) / 2
            anchors.verticalCenter: parent.verticalCenter

            Behavior on x {
                enabled: root.layoutMoving
                LayoutMotion {}
            }
        }

        Loader {
            id: panelHost
            objectName: "immersivePanel"
            visible: Player.hasSong && root.shownPanel.length > 0 && opacity > 0
            x: root.panelX + root.panelShift * root.panelSlide
            width: root.panelWidth
            height: root.panelHeight
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -root.lyricsBarSpace / 2
            opacity: root.panelOpacity
            active: Player.hasSong && root.shownPanel.length > 0
            sourceComponent: {
                switch (root.shownPanel) {
                case "lyrics": return lyrics
                case "queue": return queue
                case "sleep": return sleep
                case "audio": return sound
                default: return null
                }
            }
        }

        Loader {
            id: lyricsBar
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: Math.min(1100, parent.width - 2 * root.horizontalPadding)
            active: root.lyricsFill
            sourceComponent: ImmersiveLyricsBar {
                scheme: root.scheme
            }
        }

        EmptyState {
            anchors.centerIn: parent
            Reveal.shown: !Player.hasSong
            scheme: root.scheme
            symbol: "music_note"
            title: "Nothing Playing"
            description: "Choose a song to open the immersive player."
        }
    }

    Component {
        id: lyrics
        ImmersiveLyrics {
            scheme: root.scheme
            fontSize: root.lyricsFill ? Math.round(Math.max(30, Math.min(64, root.width * 0.034, root.height * 0.06))) : 30
        }
    }
    Component {
        id: queue
        ImmersiveQueue {
            scheme: root.scheme
        }
    }
    Component {
        id: sleep
        SleepTimerPanel {
            scheme: root.scheme
        }
    }
    Component {
        id: sound
        // Sound is taller than the panel on short windows, so it scrolls
        Flickable {
            WheelScroll {}
            id: soundScroll
            contentHeight: soundPanel.implicitHeight + 24
            clip: true

            OverscrollBounce { target: soundScroll }

            SoundPanel {
                id: soundPanel
                y: 12
                width: soundScroll.width
                scheme: root.scheme
            }
        }
    }

    // --- spectrum ------------------------------------------------------------------

    SpectrumView {
        // fades in and out with the setting, and dims beside a panel
        visible: opacity > 0
        x: 42
        y: content.y + content.height + immersiveLayout.spectrumSpacing
        width: parent.width - 84
        height: immersiveLayout.spectrumHeight
        kind: SpectrumView.Immersive
        wave: Settings.visualizerShape === "wave"
        sensitivity: Settings.visualizerSensitivity
        active: Player.playing
        opacity: !root.showsSpectrum ? 0 : (root.usesPanelLayout ? 0.74 : 1)

        Behavior on opacity {
            NumberAnimation { duration: Appearance.duration(240); easing.type: Easing.OutQuad }
        }
    }
}
