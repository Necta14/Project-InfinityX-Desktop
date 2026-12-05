# Storage

**Settings > Storage** shows how much space your home drive uses and what takes it. The scan is read-only and runs at low priority (`scripts/storage/scan.sh`, one `du` at a time). Sizes are cached and shown at once the next time you open the page.

## Requirements

| Tool | Used for | If missing |
|---|---|---|
| `df`, `du` (coreutils) | Totals and category sizes | The usage bar stays empty. |
| `xdg-open` | Opening a folder or the file manager | The open rows do nothing. |
| `gio` | Emptying the trash | "The trash could not be emptied." |
| `paccache` (pacman-contrib) | Cleaning the package cache | The row is hidden. |
| `pkexec` (polkit) | Cleaning the package cache | "Nothing was changed: permission was not granted." |

**Administrator rights:** only **Clean package cache** (see below). Emptying the trash needs none.

## Storage (main page)

| Element | What it does |
|---|---|
| Usage bar | Used and total space of the drive that holds your home folder, split into categories. |
| Recalculate | Measures every category again. A line shows "Sizes updated just now" or "x min ago". |
| Categories | Apps, Images, Videos, Audio, Documents, Downloads, Trash, System & other. Click one for its page. |
| Free up space | Banner that opens your home folder in the file manager (Open Files). |
| Other storage | Free space against total. |

## Storage category

| Element | What it does |
|---|---|
| Header | Category name and size ("Calculating…" while measuring). |
| Location | The folders the category covers. Click one to open it. Home folder for System & other. |
| Largest items | The 20 largest items of the category. |
| Free up space > Empty trash | Trash category only. Deletes everything in the trash permanently after a confirmation. Runs `gio trash --empty`. |
| Free up space > Clean package cache | Apps category only. Removes cached package files that are not the latest version. A dialog first shows how many files and how much space (from `paccache -dk1`). Runs `pkexec paccache -rk1`; polkit asks for your password. |
| Open in File Manager | Opens the first folder of the category with `xdg-open`. |

No `config.json` option belongs to this page.
