pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins
import qs.Services
import qs.Widgets

// The toolbar of the capture key (Super+Shift+S, Print), like the one of Windows' Snipping
// Tool: the region selector starts at once, so dragging takes a screenshot as before, and
// this bar above it offers everything else. It only starts commands; Dux Shell takes the
// screenshots and screen-record the recordings, so both go on if the shell restarts.
PluginComponent {
    id: root

    // The selector is on the screen. The bar appears after it: before, it would lie under
    // the frozen picture, and in it.
    property bool ready: false
    property bool recording: false
    property var next: null
    property bool sheet: false

    readonly property var captures: [
        {
            icon: "screenshot_region",
            label: "Region",
            hint: "Drag an area, or click a window"
        },
        {
            icon: "screenshot_monitor",
            label: "Screen",
            hint: "This monitor (Ctrl+Print)",
            command: ["dms", "screenshot", "full"]
        },
        {
            icon: "draw",
            label: "Draw",
            hint: "Select an area and draw on it",
            command: ["dms", "screenshot", "draw"]
        },
        {
            icon: "swipe_vertical",
            label: "Scroll",
            hint: "A long page: select it, scroll, press Enter",
            command: ["dms", "screenshot", "scroll"]
        },
        {
            icon: "document_scanner",
            label: "Text",
            hint: "Copy the text or QR code in an area",
            command: ["screen-capture", "text"]
        },
        {
            icon: "colorize",
            label: "Colour",
            hint: "Copy the colour of a pixel",
            command: ["dms", "color", "pick", "--autocopy"]
        }
    ]
    readonly property var recordings: recording ? [
        {
            icon: "stop_circle",
            label: "Stop",
            hint: "Stop and save the recording (Super+Alt+V)",
            command: ["screen-record", "stop"],
            urgent: true
        }
    ] : [
        {
            icon: "crop_free",
            label: "Area",
            hint: "Record an area or a window's place",
            command: ["screen-record", "region"]
        },
        {
            icon: "videocam",
            label: "Screen",
            hint: "Record this monitor",
            command: ["screen-record", "screen"]
        },
        {
            icon: "select_window",
            label: "Window",
            hint: "Record one window, also while it moves",
            command: ["screen-record", "pick"]
        }
    ]

    function toggle(): string {
        if (selector.running) {
            selector.running = false;
            return "CAPTURE_CLOSED";
        }
        recording = false;
        selector.running = true;
        return "CAPTURE_OPENED";
    }

    // A recording only takes what changes on the screen; that is also how niri tells it from
    // a screenshot. A clear sheet over everything, gone at once, is such a change that nobody
    // sees: it gives a still screen (a slide) its first and its last frame.
    function refresh(): string {
        sheet = true;
        sheetTimer.restart();
        return "CAPTURE_REFRESHED";
    }

    // The selector goes first, so that it is neither in the picture nor in the way.
    function start(command) {
        next = command;
        selector.running = false;
    }

    IpcHandler {
        target: "capture"

        function toggle(): string {
            return root.toggle();
        }

        function refresh(): string {
            return root.refresh();
        }
    }

    Timer {
        id: sheetTimer

        interval: 100
        onTriggered: root.sheet = false
    }

    Variants {
        model: root.sheet ? Quickshell.screens : []

        delegate: PanelWindow {
            required property var modelData

            screen: modelData
            color: "transparent"
            WlrLayershell.namespace: "dms:capture-refresh"
            WlrLayershell.layer: WlrLayershell.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            mask: Region {}
        }
    }

    Process {
        id: selector

        command: ["screen-capture", "select"]
        stdout: SplitParser {
            onRead: line => {
                if (line === "recording")
                    root.recording = true;
                else if (line === "ready")
                    root.ready = true;
            }
        }
        onExited: {
            root.ready = false;
            // Ended from here, the selector cannot say so itself, and pop-outs would go on
            // leaving the keyboard to it.
            PopoutManager.screenshotActive = false;
            const command = root.next;
            root.next = null;
            if (command)
                Quickshell.execDetached(command);
        }
    }

    component Entry: Rectangle {
        id: entry

        required property var modelData
        readonly property bool current: !modelData.command
        readonly property color ink: modelData.urgent ? Theme.onErrorContainer : current ? Theme.onPrimaryContainer : Theme.surfaceText

        implicitWidth: 68
        implicitHeight: column.implicitHeight + Theme.spacingS * 2
        radius: Theme.cornerRadius
        color: modelData.urgent ? Theme.errorContainer : current ? Theme.primaryContainer : "transparent"
        Accessible.role: Accessible.Button
        Accessible.name: modelData.label + ": " + modelData.hint

        Column {
            id: column

            anchors.centerIn: parent
            spacing: Theme.spacingXXS

            DIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: entry.modelData.icon
                size: Theme.iconSize
                color: entry.ink
            }

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: entry.modelData.label
                font.pixelSize: Theme.fontSizeSmall
                color: entry.ink
            }
        }

        StateLayer {
            anchors.fill: parent
            cornerRadius: entry.radius
            stateColor: entry.ink
            tooltipText: entry.modelData.hint
            onClicked: {
                if (entry.modelData.command)
                    root.start(entry.modelData.command);
            }
        }
    }

    LazyLoader {
        active: root.ready

        PanelWindow {
            id: bar

            readonly property real shadowBuffer: 8
            readonly property real dpr: screen ? CompositorService.getScreenScale(screen) : 1

            screen: CompositorService.getFocusedScreen()
            color: "transparent"
            WlrLayershell.namespace: "dms:capture-toolbar"
            WlrLayershell.layer: WlrLayershell.Overlay
            // The selector keeps the keyboard: Esc closes both.
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            anchors.top: true
            margins.top: Theme.spacingL
            implicitWidth: pill.width + shadowBuffer * 2
            implicitHeight: pill.height + shadowBuffer * 2 + 48 // room for the tooltips

            mask: Region {
                item: pill
            }

            Rectangle {
                id: pill

                x: bar.shadowBuffer
                y: bar.shadowBuffer
                width: content.width + Theme.spacingS * 2
                height: content.height + Theme.spacingS * 2
                radius: Theme.cornerRadius + Theme.spacingS
                color: Theme.readableSurface

                ElevationShadow {
                    anchors.fill: parent
                    z: -1
                    level: Theme.elevationLevel3
                    fallbackOffset: 6
                    targetRadius: pill.radius
                    targetColor: pill.color
                    shadowEnabled: Theme.elevationEnabled
                }

                Row {
                    id: content

                    anchors.centerIn: parent
                    spacing: Theme.spacingXS

                    Repeater {
                        model: root.captures
                        delegate: Entry {}
                    }

                    DDivider {
                        vertical: true
                        height: 40
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Not a button: what the ones after it do.
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        leftPadding: Theme.spacingXS
                        spacing: Theme.spacingXXS

                        DIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            name: "radio_button_checked"
                            size: Theme.iconSize
                            color: Theme.error
                        }

                        StyledText {
                            text: "Record"
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.surfaceVariantText
                        }
                    }

                    Repeater {
                        model: root.recordings
                        delegate: Entry {}
                    }

                    DDivider {
                        vertical: true
                        height: 40
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    DActionButton {
                        anchors.verticalCenter: parent.verticalCenter
                        iconName: "close"
                        tooltipText: "Close (Esc)"
                        onClicked: selector.running = false
                    }
                }
            }
        }
    }
}
