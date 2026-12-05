import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions as CF
import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell

HubPage {
    id: page

    SectionCard {
        title: Translation.tr("Send to phone")
        DropZone {
            id: dropZone
            hub: page.hub
            adb: page.adb
        }
    }

    // Live transfers (fast ADB path): progress, speed, verification
    SectionCard {
        id: transfersCard
        readonly property var items: page.adb?.transfers ?? []
        title: Translation.tr("Transfers")
        actionText: items.some(t => t.state === "done" || t.state === "failed") ? Translation.tr("Clear finished") : ""
        onActionClicked: page.adb.clearFinishedTransfers()
        visible: items.length > 0

        Repeater {
            model: transfersCard.items
            delegate: TransferRow {
                required property var modelData
                required property int index
                transfer: modelData
                first: index === 0
                last: index === (page.adb?.transfers?.length ?? 1) - 1
            }
        }
    }

    SectionCard {
        title: Translation.tr("Phone storage")
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 76
            radius: 24
            color: Appearance.colors.colSegmentFill
            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 16
                    rightMargin: 16
                }
                spacing: 16
                Rectangle {
                    implicitWidth: 44
                    implicitHeight: 44
                    radius: 14
                    color: Appearance.colors.colTertiaryContainer
                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: "folder_data"
                        iconSize: 24
                        color: Appearance.colors.colOnTertiaryContainer
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StyledText {
                        text: Translation.tr("Browse the phone")
                        color: Appearance.colors.colOnSurface
                        font.pixelSize: Appearance.typescale.titleSmall.size
                        font.weight: Appearance.typescale.titleSmall.weight
                    }
                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: Translation.tr("Photos, Downloads and everything else, in the file manager")
                        color: Appearance.colors.colOnSurfaceVariant
                        font.pixelSize: Appearance.typescale.bodySmall.size
                    }
                }
                M3Button {
                    variant: "filled"
                    size: 40
                    iconName: "folder_open"
                    label: Translation.tr("Open")
                    enabled: page.hub?.connected ?? false
                    onClicked: page.hub.browse()
                }
            }
        }
    }

    SectionCard {
        id: received
        title: Translation.tr("Received from phone")
        readonly property string downloads: CF.FileUtils.trimFileProtocol(Directories.downloads ?? `${Quickshell.env("HOME")}/Downloads`)

        FolderListModel {
            id: recentFiles
            folder: `file://${received.downloads}`
            showDirs: false
            showHidden: false
            sortField: FolderListModel.Time
        }

        Repeater {
            model: recentFiles
            delegate: RippleButton {
                id: fileRow
                required property int index
                required property string fileName
                required property url fileUrl
                required property var fileModified
                required property int fileSize
                visible: index < 6
                Layout.fillWidth: true
                implicitHeight: 64
                readonly property bool edge: index === 0 || index === Math.min(5, recentFiles.count - 1)
                buttonRadius: edge ? 20 : 6
                colBackground: Appearance.colors.colSegmentFill
                colBackgroundHover: Appearance.colors.colSegmentFillHover
                colRipple: Appearance.colors.colSegmentFillActive
                onClicked: Qt.openUrlExternally(fileUrl)
                readonly property bool isImage: /\.(png|jpe?g|webp|gif)$/i.test(fileName)
                contentItem: RowLayout {
                    spacing: 14
                    // Thumbnail for pictures, a tonal file-type icon otherwise
                    Rectangle {
                        Layout.leftMargin: 2
                        implicitWidth: 44
                        implicitHeight: 44
                        radius: 12
                        clip: true
                        color: Appearance.colors.colSecondaryContainer
                        Image {
                            id: thumb
                            anchors.fill: parent
                            visible: fileRow.isImage && status === Image.Ready
                            source: fileRow.isImage ? fileRow.fileUrl : ""
                            sourceSize.width: 96
                            sourceSize.height: 96
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            visible: !thumb.visible
                            text: fileRow.isImage ? "image" : /\.(mp4|mkv|mov|webm)$/i.test(fileRow.fileName) ? "movie" : /\.pdf$/i.test(fileRow.fileName) ? "picture_as_pdf" : /\.(zip|7z|rar|tar|gz)$/i.test(fileRow.fileName) ? "folder_zip" : "draft"
                            iconSize: 22
                            color: Appearance.colors.colOnSecondaryContainer
                        }
                    }
                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideMiddle
                        text: fileRow.fileName
                        color: Appearance.colors.colOnSurface
                        font.pixelSize: Appearance.typescale.bodyLarge.size
                    }
                    StyledText {
                        Layout.rightMargin: 6
                        text: `${fileRow.fileSize >= 1e9 ? (fileRow.fileSize / 1e9).toFixed(1) + " GB" : fileRow.fileSize >= 1e6 ? (fileRow.fileSize / 1e6).toFixed(1) + " MB" : Math.max(1, Math.round(fileRow.fileSize / 1e3)) + " KB"} · ${Qt.formatDateTime(fileRow.fileModified, "d MMM, HH:mm")}`
                        color: Appearance.colors.colOnSurfaceVariant
                        font.pixelSize: Appearance.typescale.bodySmall.size
                    }
                }
            }
        }
    }
}
