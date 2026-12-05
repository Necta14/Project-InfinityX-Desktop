# Theme packs and the theme store

A **theme pack** is a small `.zip` that changes the look of the shell: wallpaper, colour mode and
scheme, and a fixed list of look-related options (clock style, bar shape, icon shape, fonts...).
Packs are found, downloaded and applied in **Settings → Infinity Suite → Themes → Theme store**.

- **Community** lists the approved themes of the store catalog (a JSON file on GitHub).
- **Installed** are the themes you downloaded from it; **On this device** are packs you added
  from a `.zip` file (**Import**).
- Open a theme to see its previews and exactly what it changes, then **Download**, **Apply**,
  **Update**, **Delete**. Applying remembers the previous look: **Restore previous look** goes back.
- **Export current look** writes your own look as a pack you can share.

Installing a pack changes nothing by itself; only **Apply** (a click) does. Installed packs live in
`~/.local/share/infinityx/themes/<id>/`.

## The tool

Everything is done by `scripts/themes/theme-pack.py` (Python standard library only), so it can also be
used from a terminal and in a repository's CI:

```
theme-pack.py make --config ~/.config/infinityx/config.json -o my-look.zip --name "My Look" --author "Me" --mode dark
theme-pack.py check my-look.zip              # validate a pack or a folder, say what is wrong
theme-pack.py install my-look.zip            # [--dest D] [--sha256 H] [--expect-id ID]; prints the theme as JSON
theme-pack.py list                           # installed themes, as JSON
theme-pack.py plan my-look                   # the validated changes, as JSON (what the shell applies)
theme-pack.py remove my-look
theme-pack.py index packs-folder -o index.json --base-url https://.../main   # builds the store catalog
```

Exit status: 0 ok, 2 invalid pack (or checksum mismatch), 64 wrong usage.
`make` writes the whitelisted options of the config file, the wallpaper (with its animated pack when
the animated wallpaper is on), the colour scheme and accent, and a preview picture. Choose
`--mode dark|light` yourself: the config file does not know the current mode.

## The pack format (version 1)

A `.zip` with these files at its root (or all inside one folder):

```
theme.json                 required
wallpaper.png              optional: the wallpaper (.png, .jpg, .jpeg or .webp)
animated/                  optional: an animated wallpaper pack (see animated-wallpapers.md)
  manifest.json            "still" must name a picture in this same folder (no "../")
  still.png  layers-a.png  layers-b.png
previews/preview.png       pictures shown in the store (any folder, at most 3 levels deep)
```

`theme.json`:

```json
{
  "format": 1,
  "id": "dusk-contours",
  "name": "Dusk Contours",
  "author": "Project InfinityX",
  "version": "1.0",
  "description": "The stock shapes in dark purple, drifting slowly.",
  "license": "GPL-3.0-or-later",
  "tags": ["dark", "animated"],
  "category": "animated",
  "previews": ["previews/wallpaper.png"],
  "apply": {
    "animated": "animated",
    "colors": { "mode": "dark", "scheme": "scheme-tonal-spot", "accent": "#7a5cff" },
    "settings": { "bar.cornerStyle": 1, "background.widgets.clock.style": "cookie" }
  }
}
```

| Field | Meaning |
|---|---|
| `format` | Always `1`. |
| `id` | Lowercase letters, digits and dashes, at most 48. Installing a pack with an installed id replaces it. |
| `name`, `author` | 1 to 60 characters, required. |
| `version` | Like `1.0` or `2.3.1`. A higher version in the catalog shows "Update". |
| `description`, `license` | Optional text (400 / 40 characters). State the licence if you share the pack. |
| `tags` | Up to 8 short lowercase words. |
| `category` | Optional: `dark`, `light`, `colorful`, `minimal`, `animated`. Derived when left out. |
| `previews` | Up to 6 pictures inside the pack. |
| `apply.wallpaper` | A picture inside the pack. |
| `apply.animated` | A folder inside the pack holding an animated wallpaper pack. It wins over `wallpaper` and turns the animation on; without it the animation is turned off. |
| `apply.colors.mode` | `dark`, `light` or `keep` (default). |
| `apply.colors.scheme` | `auto`, one of the scheme types (`scheme-tonal-spot`, `scheme-expressive`, `scheme-fruit-salad`, `scheme-monochrome`...) or `keep` (default). |
| `apply.colors.accent` | Optional `#rrggbb`; otherwise the colours come from the wallpaper. |
| `apply.settings` | `{ "<config path>": value }`, only the options of the whitelist below. |

### What `settings` may contain

Only look-related options, each with a checked type and range. Anything else makes the pack invalid:
commands, services, behaviour, paths outside the pack.

| Area | Options |
|---|---|
| Appearance | `appearance.extraBackgroundTint`, `fakeScreenRounding` (0-2), `transparency.*` (enable, automatic, two 0-1 values), `themedIcons.enable`, `themedIcons.shape` (circle, squircle) |
| Fonts | `appearance.fonts.main`, `numbers`, `title`, `iconNerd`, `monospace`, `reading`, `expressive` (a font name) |
| Settings app | `appearance.settingsBadges`, `settingsRowIcons`, `settingsStyle.greetings`, `header`, `headerBlur`, `iconStyle` (0-6), `iconCorner` (0-1), `iconRandomColors`, `motion` |
| Status bar | `bar.showActiveWindow`, `bottom`, `cornerStyle` (0-2), `floatStyleShadow`, `borderless`, `topLeftIcon`, `showBackground`, `verbose`, `vertical`, `workspaces.monochromeIcons`, `showAppIcons`, `alwaysShowNumbers`, `shown` (1-20), `utilButtons.show*`, `tray.monochromeIcons` |
| Desktop clock | `background.widgets.clock.style`, `styleLocked`, `cookie.*` (sides, dial/hand/date styles, marks...), `digital.*` (including its font), `custom.color`, `twoTone`, `size` |
| Animated wallpaper | `background.animatedLayers.speed`, `amount` |
| Lock screen | `lock.centerClock`, `showLockedText`, `blur.enable`, `radius`, `extraZoom`, `clock.layout`, `color`, `twoTone`, `size`, `weight`, `position`, `showDate`, `widgets.weather`, `battery`, `media`, `agenda`, `materialShapeChars` |
| Quick settings | `sidebar.quickToggles.style`, `android.columns`, `maxRowsPerPage`, `tileColumns`, `tileShape`; `sidebar.quickPanel.background.enable`, `fullPanel`, `headerHeight`, `dim`, `imagePath` |
| Dock, windows | `dock.enable`, `monochromeIcons`, `height`; `windows.showTitlebar`, `centerTitle` |

`sidebar.quickPanel.background.imagePath` is the only option that names a file: write it as
`"@pack/<picture inside the pack>"`; the shell turns it into the installed path.
Not allowed, on purpose: `apps.*` (commands), `background.wallpaperPath` (use `apply.wallpaper`),
`appearance.palette.*` (use `apply.colors`), `appearance.wallpaperTheming.*`, the settings avatar and
name, anything that starts a program, reads the network or changes behaviour.

## Validation

`check` and `install` (and `plan`, again, at apply time) enforce:

- Only `theme.json` and the animated pack's `manifest.json` may be JSON; every other file is a real
  PNG, JPEG or WebP (the file's header is checked, not just its name), 16 to 8192 px per side.
- File names are letters, digits, `.`, `_`, `-`; no `..`, no absolute paths, no backslashes, no
  duplicates, no links, no encrypted entries, at most 3 folder levels.
- At most 200 files, 16 MB per picture, 64 MB unpacked; sizes are measured while reading, not trusted.
- `apply.*` fields are checked one by one: unknown fields, unknown options, wrong types and values
  out of range are errors.
- Installing from the store also checks the file against the catalog's `sha256` and that the pack's
  `id` is the one the catalog listed, before anything is unpacked.

## The store catalog

The shell fetches `index.json` from the community catalog
(`https://raw.githubusercontent.com/Necta14/Project-InfinityX-Desktop-Themes/main/index.json`, or the
address in `Config.options.themeStore.catalogUrl` when that is not empty) with `curl`
(10 s timeout), only when the store page is opened or refreshed. The last good copy is kept in
`~/.cache/quickshell/theme-store/catalog.json` and shown, with a notice, when the server cannot be
reached. Downloads go to `~/.cache/quickshell/theme-store/downloads/`.

```json
{
  "format": 1,
  "updated": "2026-12-05",
  "themes": [
    {
      "id": "dusk-contours", "name": "Dusk Contours", "author": "Project InfinityX",
      "version": "1.0", "description": "...", "tags": ["dark"], "category": "animated",
      "previews": ["https://.../themes/dusk-contours/previews/wallpaper.png"],
      "download": "https://.../packs/dusk-contours.zip", "sha256": "<hex>", "size": 327208
    }
  ]
}
```

"Approved community themes" are the themes listed there: the catalog repository only changes through
reviewed pull requests (see `extras/theme-store-repo/README.md`, the skeleton of that repository).
Set `themeStore.catalogUrl` in `config.json` to use another catalog, for example a `file://` one while
testing.

## How applying works

1. The page asks the tool for the `plan` of the installed theme (re-validated).
2. It saves the current values of exactly the keys about to change, plus the wallpaper and colour
   mode, in `~/.local/state/quickshell/user/theme-store/state.json`. A second theme applied later keeps
   the first snapshot, so **Restore previous look** returns to the look from before the store.
3. It writes the options to the config, then runs `scripts/colors/switchwall.sh` the way the wallpaper
   selector does (`--mode`, `--image`; the accent is set after, because choosing a wallpaper clears it).
4. **Restore previous look** writes the saved values back and runs the same script for the old wallpaper.
