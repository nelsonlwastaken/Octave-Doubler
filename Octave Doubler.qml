import QtQuick 2.15
import MuseScore 3.0

MuseScore {
    title: "Octave Doubler"
    menuPath: "Plugins.Octave Doubler"
    description: "Automatically doubles newly entered notes"
    version: "1.0"

    pluginType: "dock"
    dockArea: "right"
    implicitWidth: 280
    implicitHeight: 290

    property var previousNotes: ({})
    property bool initialized: false
    property bool enabledDoubling: false
    property int octaveDirection: -1
    property string scoreToken: ""
    property string statusText: "Doubling is OFF."

    function scanScore() {
        if (!curScore) {
            statusText = "No score open."
            initialized = false
            return
        }

        if (scoreToken !== curScore.scoreName) {
            scoreToken = curScore.scoreName
            initialized = false
            previousNotes = ({})
        }

        var currentNotes = {}
        var newNotes = []
        var cursor = curScore.newCursor()

        for (var track = 0; track < curScore.ntracks; track++) {
            cursor.track = track
            cursor.rewind(0)

            var safety = 0

            while (safety < 100000) {
                var element = cursor.element
                var tick = cursor.tick

                if (element && element.type === Element.CHORD) {
                    for (var n = 0; n < element.notes.length; n++) {
                        var pitch = element.notes[n].pitch
                        var key = track + ":" + tick + ":" + pitch

                        currentNotes[key] = pitch

                        if (initialized &&
                            previousNotes[key] === undefined) {
                            newNotes.push({
                                track: track,
                                tick: tick,
                                pitch: pitch
                            })
                        }
                    }
                }

                safety++

                if (!cursor.next())
                    break
            }
        }

        if (!initialized) {
            previousNotes = currentNotes
            initialized = true
            statusText = enabledDoubling
                ? "Ready! Enter a new note."
                : "Doubling is OFF."
            return
        }

        if (!enabledDoubling) {
            previousNotes = currentNotes
            return
        }

        var additions = []
        var addedCount = 0
        var skippedCount = 0

        for (var i = 0; i < newNotes.length; i++) {
            var item = newNotes[i]
            var targetPitch = item.pitch + (12 * octaveDirection)

            var targetKey = item.track + ":" +
                            item.tick + ":" + targetPitch

            if (targetPitch < 0 || targetPitch > 127) {
                skippedCount++
                continue
            }

            if (currentNotes[targetKey] !== undefined) {
                skippedCount++
                continue
            }

            additions.push({
                track: item.track,
                tick: item.tick,
                pitch: targetPitch,
                key: targetKey
            })
        }

        if (additions.length > 0) {
            curScore.startCmd()

            try {
                for (var j = 0; j < additions.length; j++) {
                    var addItem = additions[j]
                    var addCursor = curScore.newCursor()

                    addCursor.track = addItem.track
                    addCursor.rewindToTick(addItem.tick)
                    addCursor.addNote(addItem.pitch, true)

                    currentNotes[addItem.key] = addItem.pitch
                    addedCount++
                }

                curScore.endCmd()

                statusText = "Added " + addedCount +
                             " octave note(s)."
            } catch (error) {
                curScore.endCmd()
                statusText = "Insertion error: " + error
            }
        } else if (skippedCount > 0) {
            statusText = "No new octave notes needed."
        }

        previousNotes = currentNotes
    }

    Timer {
        interval: 500
        repeat: true
        running: true
        onTriggered: scanScore()
    }

    Rectangle {
        anchors.fill: parent
        color: "#252525"

        Column {
            anchors.centerIn: parent
            width: parent.width - 30
            spacing: 15

            Text {
                text: "OCTAVE DOUBLER"
                font.pixelSize: 19
                font.bold: true
                color: "white"
                horizontalAlignment: Text.AlignHCenter
                width: parent.width
            }

            Rectangle {
                width: parent.width
                height: 48
                radius: 10
                color: enabledDoubling ? "#23864b" : "#555555"

                Text {
                    anchors.centerIn: parent
                    text: enabledDoubling ? "DOUBLING ON" : "DOUBLING OFF"
                    color: "white"
                    font.pixelSize: 15
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent

                    onClicked: {
                        enabledDoubling = !enabledDoubling
                        initialized = false

                        statusText = enabledDoubling
                            ? "Preparing score..."
                            : "Doubling is OFF."
                    }
                }
            }

            Text {
                text: "OCTAVE DIRECTION"
                color: "#bbbbbb"
                font.pixelSize: 11
                font.bold: true
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
            }

            Row {
                width: parent.width
                spacing: 8

                Rectangle {
                    width: (parent.width - 8) / 2
                    height: 38
                    radius: 7
                    color: octaveDirection === -1
                           ? "#23864b" : "#444444"

                    Text {
                        anchors.centerIn: parent
                        text: "OCTAVE DOWN"
                        color: "white"
                        font.pixelSize: 11
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: octaveDirection = -1
                    }
                }

                Rectangle {
                    width: (parent.width - 8) / 2
                    height: 38
                    radius: 7
                    color: octaveDirection === 1
                           ? "#23864b" : "#444444"

                    Text {
                        anchors.centerIn: parent
                        text: "OCTAVE UP"
                        color: "white"
                        font.pixelSize: 11
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: octaveDirection = 1
                    }
                }
            }

            Row {
                spacing: 8
                anchors.horizontalCenter: parent.horizontalCenter

                Rectangle {
                    width: 9
                    height: 9
                    radius: 5
                    color: enabledDoubling ? "#35c46a" : "#888888"
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: enabledDoubling ? "Active" : "Inactive"
                    color: "#dddddd"
                    font.pixelSize: 13
                }
            }

            Text {
                width: parent.width
                text: statusText
                color: "#bbbbbb"
                font.pixelSize: 12
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
            }

            Text {
                text: "VERSION 1.0"
                color: "#777777"
                font.pixelSize: 10
                horizontalAlignment: Text.AlignHCenter
                width: parent.width
            }
        }
    }
}