pragma Singleton
import QtQuick
import Quickshell
import qs.services

/**
 * Helpers for the Settings app. Privileged or long-running work (pacman, yay, flatpak)
 * always runs in a visible terminal, so the password / fingerprint prompt and the output
 * stay with the user and nothing changes silently.
 */
Singleton {
    id: root

    function shellQuote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'";
    }

    // kitty command line that runs `command` (bash) and keeps the window open until a key is pressed.
    // The messages go in as $1..$3 so a translation can never break the shell quoting.
    function terminalCommand(title, command) {
        const wrapped = `${command}; status=$?; echo; if [ $status -eq 0 ]; then echo "✔ $1"; else echo "✘ \${2//%1/$status}"; fi; read -n1 -rsp "$3"`;
        return ["kitty", "--class", "ii-settings-task", "--title", title, "bash", "-c", wrapped, "ii-settings-task",
            Translation.tr("Done"), Translation.tr("Finished with errors (%1)."), Translation.tr("Press any key to close...")];
    }

    function runInTerminal(title, command) {
        Quickshell.execDetached(root.terminalCommand(title, command));
    }

    function openUrl(url) {
        Qt.openUrlExternally(url);
    }

    function launch(command) {
        Quickshell.execDetached(["bash", "-c", command]);
    }
}
