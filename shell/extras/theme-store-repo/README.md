# Project InfinityX Desktop Themes

The catalog behind the **Theme store** of the Project InfinityX Desktop shell (Settings, Infinity Suite,
Themes, Theme store). A theme is a small `.zip` pack that changes the look of the shell: wallpaper,
colour mode and scheme, clock style, bar shape, icon shape and similar look-only options.
The format is described in the shell's `docs/theme-packs.md`.

Only the themes listed in [`index.json`](index.json) show up in the store's **Community** section.
`index.json` changes only through reviewed pull requests, which is what makes a theme *approved*.

> **Unofficial project.** Project InfinityX Desktop is a community project. It is not affiliated with,
> endorsed by, or maintained by the Project Infinity X ROM team.

## Layout

```
themes/<id>/          the pack, unzipped (this is what is reviewed): theme.json, pictures, previews/
packs/<id>.zip        generated from themes/<id>/ (deterministic: same files, same bytes)
index.json            generated catalog: ids, versions, preview URLs, download URLs, sha256, size
tools/theme-pack.py   the shell's validator and index builder (copy of scripts/themes/theme-pack.py)
tools/build-index.py  rebuilds packs/ and index.json
```

The shell fetches `index.json` from
`https://raw.githubusercontent.com/Necta14/Project-InfinityX-Desktop-Themes/main/index.json`
(changeable with `themeStore.catalogUrl` in its config), checks every download against the
`sha256` listed there and validates the pack again before installing.

## Submit a theme

1. Make the look you want in the shell, then export it (**Theme store, Export current look**) or write
   `theme.json` by hand. Unzip the pack into `themes/<your-id>/` (the id is lowercase letters, digits
   and dashes; the folder name must equal `id` in `theme.json`).
2. Add 1 to 3 preview pictures in `previews/` and list them in `theme.json`.
3. Run `python3 tools/theme-pack.py check themes/<your-id>` until it says `ok`.
4. Run `python3 tools/build-index.py`, which writes `packs/<your-id>.zip` and updates `index.json`.
5. Open a pull request with the three changes (`themes/`, `packs/`, `index.json`). One theme per pull request.
   To update a theme, raise its `version`.

The CI check (`.github/workflows/validate.yml`) runs `check` on every pack and fails when `packs/` or
`index.json` are not what the build produces.

## Review checklist (what makes a theme approved)

- [ ] `check` passes; the pack only changes look-related options (the validator enforces the whitelist:
      no commands, services, behaviour or paths outside the pack).
- [ ] The theme does what its description says, applied on a clean config: nothing unreadable
      (contrast of text on the chosen colours), no broken layout in the bar, lock screen or Settings.
- [ ] Previews are real pictures of the theme, not of something else.
- [ ] Name, description and tags are accurate and not misleading; no advertising, no external links.
- [ ] The author is the real author, or the pack states where it comes from and that the licence allows it.
- [ ] Every wallpaper and picture is allowed (see below) and `license` in `theme.json` says which licence.
- [ ] Sizes are reasonable (a pack under 5 MB, previews under 1 MB each).
- [ ] No picture is NSFW or hateful; nothing impersonates a person or a company.
- [ ] A maintainer applied it once on a real shell and used **Restore previous look** to go back.

## Licence of wallpapers and pictures

Every picture in a pack must be yours or be licensed so that it can be redistributed and modified:
CC0, CC BY, CC BY-SA, public domain, GPL-compatible or the licence of the shell's own assets. Put the
SPDX identifier in `license` (for example `CC BY 4.0`) and name the original author in `author` or
`description` when the work is not yours. Pictures with unclear licences, "free for personal use" only,
screenshots of games or films, and stock photos you do not hold a licence for are rejected.
The samples here are made from the shell's own wallpaper (GPL-3.0-or-later).

## Samples

| Theme | Look |
|---|---|
| `dusk-contours` | dark, animated stock shapes, cookie clock, floating bar |
| `daybreak` | light, warm, tall-stack clock, squircle icons, inline lock clock |
| `quiet-mono` | greyscale, monochrome scheme, outline clock, square quick tiles, plain bar |
