# Contributing

Thank you for helping. This is an unofficial community project and it is early, so small, focused changes are easiest to review.

## Before you start

- Read the [development guide](docs/development.md): repository layout, how the shell is built, headless testing.
- Open an issue first for anything large (a new panel, a new Settings area, a change of behaviour). A short description of what you want and why saves rework.
- Bug reports: follow [Reporting a bug](docs/troubleshooting.md#reporting-a-bug).

## Language

**English source.** Code, comments, source strings, commit messages, issues and documentation are in English. User-visible strings go through `Translation.tr("...")` and are translated in `translations/` (official languages: English, Romanian, German, Spanish, Russian; see [docs/translating.md](docs/translating.md)).

## Proposing a change

1. Fork the repository and create a branch from the main branch, one topic per branch.
2. Make the change. Keep it small and in the style of the code around it.
3. Test it (see below).
4. Update the documentation that describes what you changed: the page in `docs/settings/`, the [configuration reference](docs/configuration.md) when you add, remove or rename an option, and the [tour](docs/tour.md) when you add a panel, an IPC target or a global shortcut.
5. Open a pull request that says what changed and why, and how you tested it. Add a screenshot for a visible change, after checking it shows nothing private.

## Code style

- Options live in `modules/common/Config.qml` with a default and a short comment. Read them as `Config.options.a.b`.
- Colours come from `Appearance.colors.*` or `Appearance.m3colors.*`, never fixed values.
- Settings pages are built from the [Settings UI kit](docs/settings-ui-kit.md).
- External programs run through `Process` with argument arrays, never shell strings built from user data. Check that the tool exists and degrade gracefully when it does not.
- Anything that needs administrator rights runs only after an explicit click and a confirmation, through `pkexec` or a visible terminal.
- Keep internal ids as they are (the `ii` family name, the `illogical-impulse` keyring attribute, the `infinityx` config name).
- Comments are short and say why. No dead code and no TODO lists.
- Never commit secrets: API keys, tokens, `.env` files, certificates. Never add personal paths, names or pictures to the code, the documentation or screenshots.

## Commit messages

- English, imperative mood: "Add battery bar option", not "Added" or "Adds".
- A short first line (about 70 characters), a blank line, then a body that says what changed and why.
- One logical change per commit.
- Do not add trailers or credits for tools that helped you write the change. The commit is yours.

## Testing expected

- The shell must still load: run `qs -c infinityx log` after your change and check that your files produce no `ERROR`, `TypeError` or `ReferenceError`.
- For Settings pages, take a headless screenshot of every page you touched and look at it (see [headless testing](docs/development.md#headless-testing-and-screenshots)). Check clipped text, overlaps and contrast in the dark and light mode.
- A feature that needs a tool must keep working when the tool is missing, by disabling itself and saying why. Say in the pull request how you checked.
- Memory is limited on many laptops. Do not poll when nothing is shown, and say if your change adds a background process.

## Licence of contributions

The project is licensed GPL-3.0, like the project it is forked from ([end-4/dots-hyprland](https://github.com/end-4/dots-hyprland)). By opening a pull request you agree that your contribution is licensed under the same GPL-3.0 licence. Only submit code, pictures and text that you wrote or that are licensed so that they can be included under GPL-3.0. Do not copy code from projects with an incompatible licence.

## Themes

A theme for the store is not a change to this repository: submit it to the [theme catalog](https://github.com/Necta14/Project-InfinityX-Desktop-Themes). See [theme store](docs/theme-store.md#submitting-a-theme).
