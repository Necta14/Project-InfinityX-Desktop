import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * The first two levels of the phone's wallpaper flow in one page: the categories as 3-column
 * tiles, and the grid of the category that is open. A thumbnail opens WallpaperPreviewConfig.
 * Nothing is applied here. Grids are created a screenful at a time as the page scrolls.
 * Headless hook: II_WALLPAPER_CATEGORY=device|infinityx|animated opens that category.
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)
    signal openPageWith(string name, var args)
    signal openLabel(string name, string label)

    readonly property string currentWallpaper: Config.options.background.wallpaperPath ?? ""
    readonly property real contentWidth: Math.max(280, Math.min(baseWidth, width - 48))
    readonly property int columns: 3 // the phone uses 3 below 820dp
    readonly property real gap: 12
    readonly property real tile: (contentWidth - gap * (columns - 1)) / columns

    property string category: Quickshell.env("II_WALLPAPER_CATEGORY") ?? ""
    property string folderId: "wallpapers"
    property int shown: 18 // how many thumbnails are created so far
    property var packs: []
    // The pack that ships with the shell comes first, then the ones the user added
    readonly property string builtInStill: Quickshell.shellPath("assets/images/default_wallpaper.png")
    readonly property var animatedItems: [{ name: "InfinityX Shapes", still: builtInStill, preview: builtInStill }].concat(packs)
    property bool packsLoaded: false

    readonly property var folders: [
        { id: "wallpapers", name: Translation.tr("Wallpapers"), path: `${Directories.pictures}/Wallpapers` },
        { id: "pictures", name: Translation.tr("Pictures"), path: Directories.pictures },
        { id: "downloads", name: Translation.tr("Downloads"), path: Directories.downloads }
    ]
    readonly property string categoryTitle: category === "device" ? Translation.tr("On this device")
        : category === "infinityx" ? Translation.tr("Project InfinityX")
        : category === "animated" ? Translation.tr("Animated") : ""
    pageTitle: categoryTitle

    function openCategory(id) {
        shown = 18;
        category = id;
        contentY = 0;
        if (id === "animated" && !packsLoaded) listPacksProc.running = true;
    }
    function openPreview(path) {
        page.openPageWith("WallpaperPreviewConfig", { path: path });
    }
    // Create more thumbnails when the user nears the end of what exists
    onContentYChanged: {
        const available = category === "device" ? deviceModel.count : category === "infinityx" ? shippedModel.count : 0;
        if (shown < available && contentY + height > contentHeight - 600) shown += 18;
    }
    Component.onCompleted: {
        if (category === "animated") listPacksProc.running = true;
    }

    ThumbnailQueue {
        id: thumbs
    }

    Process {
        id: pickPhotoProc
        command: ["kdialog", "--title", Translation.tr("Choose a wallpaper"), "--getopenfilename", FileUtils.trimFileProtocol(Directories.pictures), "*.jpg *.jpeg *.png *.webp *.avif *.bmp|" + Translation.tr("Pictures")]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path.length > 0) page.openPreview(path);
            }
        }
    }
    Process {
        id: listPacksProc
        command: [`${FileUtils.trimFileProtocol(Directories.state)}/.venv/bin/python`, Quickshell.shellPath("scripts/images/animated-wallpaper.py"), "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.packs = JSON.parse(text);
                } catch (e) {
                    page.packs = [];
                }
                page.packsLoaded = true;
            }
        }
    }

    FolderListModel {
        id: deviceModel
        readonly property var folder_: page.folders.find(f => f.id === page.folderId)
        folder: page.category === "device" && folder_ ? Qt.resolvedUrl(folder_.path) : ""
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.avif", "*.bmp"]
        caseSensitive: false
        showDirs: false
        showOnlyReadable: true
        sortField: FolderListModel.Time
    }
    FolderListModel {
        id: shippedModel
        folder: page.category === "infinityx" ? Qt.resolvedUrl(Quickshell.shellPath("assets/images")) : ""
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    // One category tile of the first level
    component CategoryTile: ColumnLayout {
        id: categoryTile
        property string icon: ""
        property string title: ""
        property string coverPath: ""
        signal clicked()
        Layout.preferredWidth: page.tile
        Layout.alignment: Qt.AlignTop
        spacing: 6

        ClippingRectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: page.tile
            radius: 20
            color: Appearance.colors.colSecondaryContainer
            scale: tileMouse.pressed ? 0.97 : 1
            Behavior on scale {
                NumberAnimation { duration: 120 }
            }
            Image {
                anchors.fill: parent
                visible: categoryTile.coverPath.length > 0
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(256, 256)
                source: categoryTile.coverPath.length > 0 ? `file://${categoryTile.coverPath}` : ""
            }
            Rectangle {
                anchors.fill: parent
                visible: categoryTile.coverPath.length > 0
                color: Qt.rgba(0, 0, 0, 0.28)
            }
            MaterialSymbol {
                anchors.centerIn: parent
                text: categoryTile.icon
                fill: 1
                iconSize: 40
                color: categoryTile.coverPath.length > 0 ? "#FFFFFF" : Appearance.colors.colOnSecondaryContainer
            }
            Rectangle {
                anchors.fill: parent
                color: Appearance.colors.colOnSurface
                opacity: tileMouse.pressed ? 0.12 : tileMouse.containsMouse ? 0.08 : 0
            }
            MouseArea {
                id: tileMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: categoryTile.clicked()
            }
        }
        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: categoryTile.title
            elide: Text.ElideRight
            font.pixelSize: Appearance.typescale.labelLarge.size
            color: Appearance.colors.colOnSurface
        }
    }

    // First level: the categories
    GridLayout {
        visible: page.category.length === 0
        Layout.fillWidth: true
        columns: page.columns
        columnSpacing: page.gap
        rowSpacing: 16

        CategoryTile {
            icon: "photo_library"
            title: Translation.tr("My photos")
            onClicked: pickPhotoProc.running = true
        }
        CategoryTile {
            icon: "folder_open"
            title: Translation.tr("On this device")
            onClicked: page.openCategory("device")
        }
        CategoryTile {
            icon: "auto_awesome"
            title: Translation.tr("Project InfinityX")
            coverPath: Quickshell.shellPath("assets/images/default_wallpaper.png")
            onClicked: page.openCategory("infinityx")
        }
        CategoryTile {
            icon: "animation"
            title: Translation.tr("Animated")
            onClicked: page.openCategory("animated")
        }
    }

    // Second level: back to the categories, then the grid of the open category
    RowLayout {
        visible: page.category.length > 0
        Layout.fillWidth: true
        spacing: 8
        M3Button {
            variant: "tonal"
            iconName: "arrow_back"
            label: Translation.tr("Categories")
            onClicked: page.openCategory("")
        }
        StyledText {
            Layout.fillWidth: true
            text: page.categoryTitle
            font.pixelSize: Appearance.typescale.titleMedium.size
            color: Appearance.colors.colOnSurface
            elide: Text.ElideRight
        }
    }

    SettingsFilterChips {
        visible: page.category === "device"
        options: page.folders.map(f => ({ label: f.name, value: f.id }))
        current: page.folderId
        onSelected: value => {
            page.folderId = value;
            page.shown = 18;
        }
    }

    // Grid of pictures (device folders and the pictures shipped with the shell)
    Flow {
        id: pictureGrid
        visible: page.category === "device" || page.category === "infinityx"
        Layout.fillWidth: true
        spacing: page.gap
        readonly property var model_: page.category === "device" ? deviceModel : shippedModel
        Repeater {
            model: Math.min(page.shown, pictureGrid.model_.count)
            delegate: WallpaperThumb {
                id: pictureThumb
                required property int index
                readonly property string filePath: pictureGrid.model_.get(index, "filePath") ?? ""
                width: page.tile
                height: page.tile
                path: filePath
                queue: thumbs
                selected: filePath.length > 0 && filePath === page.currentWallpaper
                onClicked: page.openPreview(filePath)
            }
        }
    }
    SettingsEmptyState {
        visible: (page.category === "device" && deviceModel.count === 0 && deviceModel.status === FolderListModel.Ready)
            || (page.category === "infinityx" && shippedModel.count === 0 && shippedModel.status === FolderListModel.Ready)
        icon: "image_not_supported"
        title: Translation.tr("No pictures here")
        text: page.category === "device" ? Translation.tr("Pick another folder, or choose My photos.") : ""
    }

    // Animated packs
    Flow {
        visible: page.category === "animated"
        Layout.fillWidth: true
        spacing: page.gap
        Repeater {
            model: page.category === "animated" ? page.animatedItems : []
            delegate: ColumnLayout {
                id: packCell
                required property var modelData
                width: page.tile
                spacing: 6
                WallpaperThumb {
                    Layout.preferredWidth: page.tile
                    Layout.preferredHeight: page.tile
                    path: packCell.modelData.still
                    previewPath: packCell.modelData.preview
                    selected: packCell.modelData.still === page.currentWallpaper
                    onClicked: page.openPreview(packCell.modelData.still)
                }
                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: packCell.modelData.name
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.typescale.labelLarge.size
                    color: Appearance.colors.colOnSurface
                }
            }
        }
    }
    ContentSection {
        visible: page.category === "animated"
        SegmentedRow {
            icon: "folder_zip"
            title: Translation.tr("Add or make an animated pack")
            subtitle: Translation.tr("Open the animated wallpaper settings")
            onClicked: page.openLabel("BackgroundConfig", "Animated wallpaper")
        }
    }
    MaterialLoadingIndicator {
        visible: page.category === "animated" && !page.packsLoaded
        Layout.alignment: Qt.AlignHCenter
    }
}
