import QtQuick
import Quickshell.Io

/**
 * Makes missing freedesktop thumbnails one at a time (the grid asks for all of its first
 * screenful at once; this keeps it to a single `magick` at a time) and says when a thumbnail
 * exists, made now or before. Only ever writes the thumbnail cache.
 */
QtObject {
    id: root

    property var queue: [] // [{ source, thumb }]
    property var current: null
    signal made(string thumb)

    function request(source, thumb) {
        if (queue.some(job => job.thumb === thumb) || current?.thumb === thumb) return;
        queue = queue.concat([{ source, thumb }]);
        next();
    }
    function next() {
        if (proc.running || queue.length === 0) return;
        current = queue[0];
        queue = queue.slice(1);
        proc.command = ["bash", "-c", '[ -f "$2" ] || { mkdir -p "$(dirname "$2")" && magick "$1[0]" -resize "$3x$3>" "$2"; }', "thumb", current.source, current.thumb, "256"];
        proc.running = true;
    }

    property Process proc: Process {
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0 && root.current) root.made(root.current.thumb);
            root.current = null;
            root.next();
        }
    }
}
