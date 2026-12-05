# Theme store

The theme store finds, installs and applies **theme packs**: small `.zip` files that change the look of the shell (wallpaper, colour mode and scheme, clock style, bar shape, icon shape, fonts and similar look-only options). Installing a pack changes nothing by itself. Only **Apply** does, and you can go back with **Restore previous look**.

![The Theme store page](images/settings-theme-store.png)

## Contents

- [Opening the store](#opening-the-store)
- [Browsing](#browsing)
- [The theme page](#the-theme-page)
- [Install, apply, update, delete, restore](#install-apply-update-delete-restore)
- [Import a zip](#import-a-zip)
- [Export your look](#export-your-look)
- [Where files go](#where-files-go)
- [How the community catalog works](#how-the-community-catalog-works)
- [Submitting a theme](#submitting-a-theme)
- [Requirements and failure modes](#requirements-and-failure-modes)

## Opening the store

**Settings > Infinity Suite > Themes > Theme store.** See [Infinity Suite](settings/infinity-suite.md#themes).

## Browsing

The store page has a search field, a refresh button, an import button and three groups:

| Group | Contents |
|---|---|
| Community | Themes of the approved catalog. A featured theme sits at the top as a large card. |
| Installed | Themes you downloaded from the catalog. |
| On this device | Packs you added from a `.zip` file. |

Search matches names and authors ("Try another word, or an author's name."). The catalog is fetched when you open or refresh the page, not in the background. If the server cannot be reached the page shows the last saved list with a notice ("You're offline", "Showing the last saved list"). If there is none it says "Failed to load themes" with a Retry button.

## The theme page

Click a theme. The page shows its previews, its author, version and size, its tags, and **What it changes**: a list per area (Wallpaper, Colors, Fonts, Status bar, Desktop clock, Lock screen, Quick settings, App icons, Settings app, Transparency, Dock, Windows, Appearance). Before the pack is downloaded the page says "Download the theme to see exactly what it changes". Nothing is applied until you press **Apply**.

## Install, apply, update, delete, restore

| Button | What it does |
|---|---|
| Download | Downloads the pack, checks its size and `sha256` against the catalog and validates it, then installs it. |
| Apply | Applies the theme: writes the look-related options to `config.json` and runs `scripts/colors/switchwall.sh` for the wallpaper and colours. The button then reads "Applied". |
| Update to vX.Y | Shown when the catalog has a higher version of an installed theme. |
| Delete | Removes the theme's files from this device after a confirmation. Your current look stays as it is. |
| Restore previous look | Puts back the options, wallpaper and colour mode saved before the first store theme was applied. |

Applying a second theme keeps the first snapshot, so **Restore previous look** always returns to the look from before the store. A theme that is not valid cannot be applied ("This theme cannot be applied"). If something goes wrong the page shows an error with Retry.

## Import a zip

Use the import button of the store page, or **Your themes > Import a theme pack ("Add a .zip theme from a file")**. A file chooser (`kdialog`) opens. The pack is validated and installed under **On this device**. It is not applied until you apply it.

## Export your look

**Your themes > Export current look ("Save your colors, wallpaper and styles as a shareable .zip").** A dialog asks for a **Theme name** and **Author**, then a file chooser (`kdialog`) asks where to save. The pack contains the whitelisted options of your `config.json`, your wallpaper (with its animated pack when animated wallpaper is on), the colour scheme and accent, and a preview. The colour mode (dark or light) is the one currently active. Export is done by `scripts/themes/theme-pack.py make`.

## Where files go

| What | Where |
|---|---|
| Installed packs | `~/.local/share/infinityx/themes/<id>/` |
| Catalog copy and downloads | `~/.cache/quickshell/theme-store/` |
| The snapshot used by **Restore previous look** | `~/.local/state/quickshell/user/theme-store/state.json` |

(Folders follow `XDG_DATA_HOME`, `XDG_CACHE_HOME` and `XDG_STATE_HOME` when you set them.)

## How the community catalog works

- The catalog is one `index.json` in the repository [Project-InfinityX-Desktop-Themes](https://github.com/Necta14/Project-InfinityX-Desktop-Themes). The shell fetches it with `curl` (10 s timeout) from `https://raw.githubusercontent.com/Necta14/Project-InfinityX-Desktop-Themes/main/index.json`.
- Set `themeStore.catalogUrl` in [`config.json`](configuration.md#theme-store-themestore) to use another catalog, including a `file://` address while you test your own.
- A theme is "approved" when it is listed in that file. The file changes only through reviewed pull requests.
- Every download is checked against the `sha256` and `id` of its catalog entry, and the pack is validated again before anything is unpacked. A pack can only contain pictures and look-related options: no commands, no services, no paths outside the pack.

The pack format, the whitelist of options and the validator are in [theme packs](theme-packs.md).

## Submitting a theme

1. Make the look in the shell, then export it (above) or write `theme.json` by hand. Unzip it into `themes/<your-id>/` in a clone of the catalog repository.
2. Add one to three preview pictures and list them in `theme.json`.
3. Run `python3 tools/theme-pack.py check themes/<your-id>` until it says `ok`, then `python3 tools/build-index.py`.
4. Open a pull request. One theme per pull request. Raise `version` to update a theme.
5. Use only pictures you made or that are licensed for redistribution, and state the licence in `theme.json`.

The repository's README has the review checklist. The format is described in [theme packs](theme-packs.md).

## Requirements and failure modes

| Tool | Used for | If missing |
|---|---|---|
| `curl` | Fetching the catalog and downloads | "Failed to load themes". |
| `python3` | The pack tool | Install, apply, import and export fail with an error. |
| `kdialog` | File choosers for import and export | The import and export buttons cannot open a chooser. |
| The colour scripts of the shell | Applying a wallpaper and colours | The options are written but the colours do not update. See [troubleshooting](troubleshooting.md#colours-do-not-update). |

No step asks for administrator rights.
