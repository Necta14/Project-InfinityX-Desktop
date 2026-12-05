import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Default apps: one row per role (browser, email, files, terminal, media...). The row shows the
 * current default; a click lists the installed candidates and applies the choice with
 * xdg-settings / xdg-mime, or xdg-terminals.list for the terminal. Nothing is set until a choice is made.
 */
ContentPage {
    id: page
    forceWidth: true
    pageTitle: Translation.tr("Default apps")

    // First MIME type of a role is the one read; a choice is applied to all of them
    readonly property var roles: [
        { key: "browser", icon: "language", label: Translation.tr("Browser"), kind: "browser",
          mimes: ["x-scheme-handler/https", "x-scheme-handler/http", "text/html"] },
        { key: "email", icon: "mail", label: Translation.tr("Email"), kind: "mime", mimes: ["x-scheme-handler/mailto"] },
        { key: "files", icon: "folder", label: Translation.tr("File manager"), kind: "mime", mimes: ["inode/directory"] },
        { key: "terminal", icon: "terminal", label: Translation.tr("Terminal"), kind: "terminal", mimes: [] },
        { key: "text", icon: "edit_note", label: Translation.tr("Text editor"), kind: "mime", mimes: ["text/plain", "text/markdown"] },
        { key: "image", icon: "image", label: Translation.tr("Image viewer"), kind: "mime",
          mimes: ["image/png", "image/jpeg", "image/gif", "image/webp", "image/bmp", "image/svg+xml"] },
        { key: "video", icon: "movie", label: Translation.tr("Video player"), kind: "mime",
          mimes: ["video/mp4", "video/x-matroska", "video/webm", "video/quicktime", "video/x-msvideo"] },
        { key: "music", icon: "music_note", label: Translation.tr("Music player"), kind: "mime",
          mimes: ["audio/mpeg", "audio/flac", "audio/ogg", "audio/x-wav", "audio/mp4", "audio/opus"] },
        { key: "pdf", icon: "picture_as_pdf", label: Translation.tr("PDF viewer"), kind: "mime", mimes: ["application/pdf"] },
        { key: "archive", icon: "folder_zip", label: Translation.tr("Archive manager"), kind: "mime",
          mimes: ["application/zip", "application/x-7z-compressed", "application/x-tar", "application/gzip"] },
        { key: "word", icon: "description", label: Translation.tr("Documents"), kind: "mime",
          mimes: ["application/vnd.openxmlformats-officedocument.wordprocessingml.document", "application/msword", "application/vnd.oasis.opendocument.text"] },
        { key: "sheet", icon: "table_chart", label: Translation.tr("Spreadsheets"), kind: "mime",
          mimes: ["application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "application/vnd.ms-excel", "application/vnd.oasis.opendocument.spreadsheet", "text/csv"] },
        { key: "slides", icon: "slideshow", label: Translation.tr("Presentations"), kind: "mime",
          mimes: ["application/vnd.openxmlformats-officedocument.presentationml.presentation", "application/vnd.ms-powerpoint", "application/vnd.oasis.opendocument.presentation"] }
    ]
    // Desktop entries by id; rebuilt when the entries finish loading, so names resolve late too
    readonly property var entryById: {
        const map = {};
        for (const a of DesktopEntries.applications.values) map[a.id] = a;
        return map;
    }
    property var data: null // output of defaults.py
    property var activeRole: null

    function currentOf(role) {
        if (!data) return "";
        return role.kind === "terminal" ? data.terminals.current : (data.mimes[role.mimes[0]]?.current ?? "");
    }
    function candidatesOf(role) {
        if (!data) return [];
        const list = role.kind === "terminal" ? data.terminals.candidates : (data.mimes[role.mimes[0]]?.candidates ?? []).slice();
        const current = currentOf(role);
        if (current.length > 0 && !list.includes(current)) list.push(current);
        return list.filter(id => id === current || entryById[id] !== undefined).map(id => ({ id: id, name: nameOf(id) }))
            .sort((a, b) => a.name.localeCompare(b.name));
    }
    function nameOf(id) {
        return id.length === 0 ? "" : (entryById[id]?.name ?? id);
    }
    function apply(role, id) {
        if (role.kind === "terminal") {
            setProc.command = ["python3", `${AppsUtil.scripts}/set-default-app.py`, "terminal", id];
            // The shell's own terminal launcher takes a command; kitty keeps its single-instance flag
            const entry = entryById[id];
            if (entry && entry.command.length > 0) {
                const exe = entry.command[0];
                Config.options.apps.terminal = exe.split("/").pop() === "kitty" ? `${exe} -1` : exe;
            }
        } else if (role.kind === "browser") {
            setProc.command = ["python3", `${AppsUtil.scripts}/set-default-app.py`, "browser", id];
        } else {
            setProc.command = ["python3", `${AppsUtil.scripts}/set-default-app.py`, "mime", id].concat(role.mimes);
        }
        setProc.running = true;
    }

    Timer {
        interval: 1
        running: true
        onTriggered: readProc.running = true
    }
    Process {
        id: readProc
        command: ["python3", `${AppsUtil.scripts}/defaults.py`].concat(page.roles.reduce((all, r) => all.concat(r.mimes.slice(0, 1)), []))
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.data = JSON.parse(text);
                } catch (e) {
                    page.data = { mimes: {}, terminals: { current: "", candidates: [] } };
                }
            }
        }
    }
    Process {
        id: setProc
        onExited: readProc.running = true
    }

    ContentSection {
        Repeater {
            model: page.roles.slice(0, 4)
            delegate: roleRow
        }
    }
    ContentSection {
        title: Translation.tr("Files and media")
        Repeater {
            model: page.roles.slice(4)
            delegate: roleRow
        }
    }

    Component {
        id: roleRow
        SegmentedRow {
            required property var modelData
            readonly property string current: page.currentOf(modelData)
            icon: modelData.icon
            title: modelData.label
            subtitle: !page.data ? Translation.tr("Loading…")
                : current.length > 0 ? page.nameOf(current) : Translation.tr("None")
            onClicked: {
                page.activeRole = modelData;
                chooser.open();
            }
        }
    }

    SettingsDialog {
        id: chooser
        title: page.activeRole?.label ?? ""
        showAccept: false
        Repeater {
            model: chooser.opened && page.activeRole ? page.candidatesOf(page.activeRole) : []
            delegate: SettingsRadioRow {
                required property var modelData
                text: modelData.name
                checked: modelData.id === page.currentOf(page.activeRole)
                onClicked: {
                    page.apply(page.activeRole, modelData.id);
                    chooser.close();
                }
            }
        }
        StyledText {
            Layout.fillWidth: true
            Layout.margins: 24
            visible: chooser.opened && page.activeRole && page.candidatesOf(page.activeRole).length === 0
            text: Translation.tr("No installed app can do this.")
            color: Appearance.colors.colOnSurfaceVariant
            font.pixelSize: Appearance.typescale.bodyMedium.size
        }
    }
}
