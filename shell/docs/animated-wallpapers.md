# Animated wallpaper packs

A wallpaper moves only when it comes from an **animated wallpaper pack**. Any other picture
stays still. A pack is a small `.zip` that holds the wallpaper as a normal picture plus the
same picture cut into *levels*; the shell redraws the levels from back to front and lets each
one drift slowly on its own, so the shapes slide past each other like contour lines on a map.
At rest the result is the original picture.

Packs are added in **Settings → Infinity Suite → Background → Animated wallpaper**:

- **Add a pack from a .zip file** installs a pack somebody made.
- **Make a pack from a picture** builds one from a flat picture you choose.
- Click a pack in the list to use it; the bin icon removes it.

Installed packs live in `~/.local/share/infinityx/animated-wallpapers/<id>/`.

## Which pictures work

The format is made for **flat, layered artwork**: a few solid tones (3 to 7), each shape
sitting on top of darker or lighter ones, like cut paper or a topographic map. Material You
style shape wallpapers are the typical case. Photos, gradients and textures do not work: there
are no clean levels to move.

## The quick way: let the tool cut the picture

From the settings page (**Make a pack from a picture**) or from a terminal:

```
~/.local/state/quickshell/.venv/bin/python ~/.config/quickshell/infinityx/scripts/images/animated-wallpaper.py \
    make my-wallpaper.png -o my-wallpaper.zip --name "My Wallpaper" --author "Me" --license "CC BY 4.0"
```

The tool finds the solid tones, orders them from back to front (the tone that owns the border
of the picture is the back), cuts one level per tone and fills in what each level hides under
the shapes above it. If the picture is not flat enough it says so and writes nothing.

Check any pack, yours or somebody else's, before sharing it:

```
... animated-wallpaper.py check my-wallpaper.zip
```

## The pack format (version 1)

A `.zip` with these files at its root (or all inside one folder):

```
manifest.json     required
still.png         required: the wallpaper as a normal picture (.png, .jpg or .webp)
layers-a.png      required: levels 1, 2, 3
layers-b.png      only for more than 4 tones: levels 4, 5, 6
preview.png       optional: thumbnail for the list (the still is used otherwise)
```

`manifest.json`:

```json
{
  "format": 1,
  "id": "my-wallpaper",
  "name": "My Wallpaper",
  "author": "Me",
  "license": "CC BY 4.0",
  "type": "layers",
  "still": "still.png",
  "layers": ["layers-a.png", "layers-b.png"],
  "colors": ["#171418", "#1d191e", "#231e25", "#322a34", "#3c323f", "#4b3d4f"],
  "motion": { "speed": 1.0, "amount": 1.0 }
}
```

| Field | Meaning |
|---|---|
| `format` | Always `1`. |
| `id` | Lowercase letters, digits and dashes, at most 48. Installing a pack with an id that is already installed replaces that pack. Left out, it is made from the name. |
| `name` | Shown in the list, 1 to 80 characters. |
| `author`, `license` | Optional text. State the licence if you share the pack. |
| `type` | Always `"layers"`. |
| `still` | The picture used as the wallpaper itself (colours, lock screen blur and thumbnails come from it). |
| `layers` | One or two PNG files. Each holds three levels, one per colour channel. |
| `colors` | 2 to 7 colours, **from back to front**. The first is the background; colour *n* paints level *n*. |
| `motion` | Optional. `speed` and `amount` (0.1 to 4) multiply the user's own speed and movement settings; use them when a picture looks best calmer or livelier. |

All file names are plain names (letters, digits, `.`, `_`, `-`); no folders, no `..`.
A pack may unpack to at most 96 MB.

### The level pictures

- A level is a black and white picture: **white where that level is, black elsewhere**.
- `layers-a.png` stores level 1 in the **red** channel, level 2 in **green**, level 3 in **blue**;
  `layers-b.png` stores levels 4, 5 and 6 the same way. Unused channels are black.
- The shell paints the background colour, then level 1 in its colour, then level 2 over it, and
  so on. A level therefore only needs to be right where no higher level covers it. Under the
  higher levels it should **carry on naturally** (extend the shape, do not cut it off at the
  edge of the shape above): when the levels drift apart, a strip of what was hidden shows.
- Do **not** reuse the outline of a higher shape as the edge of a lower level. If a shape on
  level 3 sits directly on the background, levels 1 and 2 should simply be black around it,
  or continue under it from wherever they are visible nearby. Otherwise a thin rim of the lower
  colour appears around the shape as soon as it moves.
- Both level pictures must have the same size and the same proportions as the still.
  1440 pixels high is plenty (the edges are redrawn crisp at any size); 64 to 8192 pixels
  per side is accepted. Soft, anti-aliased edges are fine; keep the areas pure black and white.

### Drawing a pack by hand

1. Draw the wallpaper as stacked flat shapes, one layer per tone, back to front.
2. Export the full picture as `still.png`.
3. For each layer above the background, export a mask: that layer and its hidden
   continuation in white, everything else black.
4. Put the masks into the channels: masks 1-3 into the red, green and blue channels of
   `layers-a.png`, masks 4-6 into `layers-b.png`. (In GIMP: *Colours → Components → Compose*;
   with ImageMagick: `magick mask1.png mask2.png mask3.png -combine layers-a.png`.)
5. Write `manifest.json` with the tones in the same order, zip the files and run `check`.

## Built-in packs

A pack can also sit next to a picture without copying it: a folder named
`<picture without extension>.animated/` with `manifest.json` and the level pictures, where
`still` is `"../<picture file name>"`. The default wallpaper is animated this way
(`assets/images/default_wallpaper.animated/`). The tool writes such a folder with
`make <picture> --sidecar`.
