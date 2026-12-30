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

MediaCard {
    id: root

    property playlist playlist
    readonly property bool pinned: Library.pinsRevision >= 0 && Library.isPinned(playlist.id)

    artworkUrl: playlist.artworkUrl
    placeholderSymbol: "queue_music"
    title: playlist.name
    badgeSymbol: ""
    onClicked: Library.selectPlaylist(playlist)
    onSecondaryClicked: UiState.playlistMenuRequested(playlist)

    Loader {
        x: root.artworkSize - width - 10
        y: root.artworkSize - height - 10
        active: root.hovered
        sourceComponent: PlayButton {
            objectName: "playlistPlayButton"
            width: 42
            height: 42
            focusPolicy: Qt.NoFocus
            playing: false
            tooltip: "Play"
            iconColor: Appearance.colors.onPrimary
            onClicked: Library.playPlaylist(root.playlist)
        }
    }

    Loader {
        x: root.artworkSize - width - 8
        y: 8
        active: root.hovered || root.pinned
        sourceComponent: IconButton {
            id: pin
            objectName: "playlistPinButton"
            focusPolicy: Qt.NoFocus
            size: 30
            iconSize: 16
            symbol: root.pinned && hovered ? "keep_off" : "push_pin"
            alwaysFilled: root.pinned
            iconColor: "white"
            colBackground: Qt.rgba(0, 0, 0, 0.55)
            colBackgroundHover: Qt.rgba(0, 0, 0, 0.75)
            colRipple: Qt.rgba(1, 1, 1, 0.24)
            tooltip: root.pinned ? ("Unpin Playlist") : ("Pin Playlist")
            onClicked: {
                if (!root.pinned) {
                    UiState.burst(pin, "pin")
                }
                Qt.callLater(Library.togglePinned, root.playlist)
            }
        }
    }
}
