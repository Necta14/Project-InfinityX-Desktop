# Wallpaper & style

**Settings > Wallpaper & style** is the quick path to the look of the desktop. It shows the lock screen and the desktop side by side and links to the pages that change them. The options themselves live on other pages; this page lists where.

## Contents

- [The main page](#the-main-page)
- [Wallpapers](#wallpapers)
- [Preview](#preview)
- [Colors](#colors)
- [Shell quick options](#shell-quick-options)

## The main page

Two previews at the top (Lock screen, Desktop). Click one to open its clock style page. Then:

| Row | Opens | Summary shows |
|---|---|---|
| Wallpaper | [Wallpapers](#wallpapers) | File name of the current wallpaper, or None |
| Colors | [Colors](#colors) | "From your wallpaper" or "Basic color" |
| Clock | [Desktop clock style](infinity-suite.md#clock-styles) | Current desktop clock style |
| Animated wallpaper | [Background > Animated wallpaper](infinity-suite.md#desktop-clock--widgets-background) | On or Off |
| Desktop widgets | [Desktop clock & widgets](infinity-suite.md#desktop-clock--widgets-background) | Clock and other widgets on the wallpaper |
| Lock screen: Clock | [Lock screen clock style](infinity-suite.md#clock-styles) | Current lock screen clock style |
| Lock screen: Widgets | [Lockscreen](infinity-suite.md#lock-screen) | Widgets shown under the clock, or None |
| Lock screen: Weather effects | Lockscreen | Off, Follows the weather, Rain, Snow, Fog, Clear, Storm |
| Lock screen: Depth effect | Lockscreen | On or Off |
| More lock screen settings | Lockscreen | Appearance, behavior and security |
| Themes | [Themes](infinity-suite.md#themes) | Theme store, Settings style, fonts |
| Shell quick options | [Shell quick options](#shell-quick-options) | Bar position, bar style, screen corners |

## Wallpapers

**Settings > Wallpaper & style > Wallpaper.** A grid of pictures.

| Element | What it does |
|---|---|
| Categories | Pick the source: **My photos** (three folder choices: `~/Pictures/Wallpapers`, `~/Pictures` and `~/Downloads`), **On this device** (a folder you choose with `kdialog`), **Project InfinityX** (pictures that ship with the shell) or **Animated** (animated wallpaper packs). |
| A picture | Opens the [Preview](#preview). |
| Add or make an animated pack | Opens [Background > Animated wallpaper](../animated-wallpapers.md). |

If the folder is empty the page says "No pictures here". `kdialog` is needed only for choosing another folder.

## Preview

Shows the picture large, with a **Desktop** and **Lock screen** toggle that draws the clock over it. The info button shows the file name, resolution and size (it reads them with `identify` from ImageMagick). **Set wallpaper** applies it with `scripts/colors/switchwall.sh` and returns. The colours of the shell are generated from the picture. The picture is used on the desktop and on the lock screen.

The path is stored in `background.wallpaperPath` (default empty). A video file (`.mp4`, `.webm`, `.mkv`) is allowed as a wallpaper; its thumbnail is stored in `background.thumbnailPath`.

## Colors

**Settings > Wallpaper & style > Colors**, also the **Colors** tile of the Infinity Suite hub.

![The Colors page](../images/settings-colors.png)

| Row | What it does | Default | Key |
|---|---|---|---|
| Wallpaper colors / Basic colors (tabs) | Choose colours made from your wallpaper, or a basic fixed colour. | wallpaper colors | `appearance.palette.accentColor` (empty = from wallpaper) |
| Your wallpaper colors: style row | Scheme type: Auto, Soft, Neutral, Bright, Bold, Monochrome, Fruit salad, Rainbow, Content, Fidelity. | Auto | `appearance.palette.type` (`auto`, `scheme-tonal-spot`, ...) |
| Dark theme | Dark surfaces for the shell and for apps that follow its colours. | follows the current mode | none |
| Transparency | See-through panels and windows of the shell. | off | `appearance.transparency.enable` |
| Color the shell and apps | Use the chosen colours in the shell and GTK apps. | on | `appearance.wallpaperTheming.enableAppsAndShell` |
| Color Qt apps | Also colour KDE and Qt apps. | on | `appearance.wallpaperTheming.enableQtApps` |
| Color the terminal | Terminal colours follow the chosen colours. | on | `appearance.wallpaperTheming.enableTerminal` |

Choosing a scheme or a colour runs `scripts/colors/switchwall.sh`. Qt app colouring needs `kde-material-you-colors`; terminal colouring writes terminal colour files from `scripts/colors/terminal/`. Without those tools the matching option has no visible effect.

## Shell quick options

**Settings > Wallpaper & style > Shell quick options.** A compact page with the options people change most.

| Row | What it does | Default | Key |
|---|---|---|---|
| Dark / Light | Colour mode buttons. | | none |
| Random: Konachan | Downloads a random anime wallpaper from Konachan to `~/Pictures/Wallpapers`. Hidden when `policies.weeb` is 0. | | `policies.weeb` |
| Random: osu! seasonal | Downloads a random osu! seasonal background. Same rule. | | `policies.weeb` |
| Choose file | Picks a wallpaper file. | | none |
| Color scheme | Auto, Content, Expressive, Fidelity, Fruit Salad, Monochrome, Neutral, Rainbow, Tonal Spot. | Auto | `appearance.palette.type` |
| Transparency | See-through panels. | off | `appearance.transparency.enable` |
| Bar position | Top, Left, Bottom, Right. | Top | `bar.bottom`, `bar.vertical` |
| Bar style | Hug, Float, Rect. | Hug | `bar.cornerStyle` |
| Screen round corner | No, Yes, When not fullscreen. | When not fullscreen | `appearance.fakeScreenRounding` (0, 1, 2) |
| Config file | Copies the path of `config.json` or opens it. | | none |

The random-wallpaper rows download from the internet with `curl`. The scripts are in `scripts/colors/random/`.
