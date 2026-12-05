# Translating the shell

The shell is written in English. Every text a user can see goes through `Translation.tr("...")`,
and the English text itself is the key. There is no separate string id: change the English
wording and you change the key, which drops the existing translations of that string, so only
reword a source string when it is really wrong.

## How it works

- `services/Translation.qml` loads `translations/<code>.json` (for example `ro_RO.json`) for the
  active language. A second folder, `~/.config/infinityx/translations/`, is read too; it holds
  translations the user generated locally (the welcome app can generate one with an AI model).
- `Translation.tr(key)` returns the translation of `key`. If the key is missing from the file,
  or the value is empty, it returns the key, which is the English text. So a language file can
  be partial and nothing breaks.
- A value that ends in `/*keep*/` is shown without that suffix. Use it only for keys the
  extractor cannot see (text assembled at runtime); the cleaner tool never deletes such keys.
- Values with `%1`, `%2`, ... are filled in by `.arg()` in the code:
  `Translation.tr("Resets %1").arg(time)`. Keep every placeholder in the translation; you may
  move them around to fit the grammar of your language.
- The language is `Config.options.language.ui` (Settings, Languages, Interface Language). `"auto"`
  follows the system locale (`Qt.locale().name`, for example `de_DE`).

## Rules for source strings

- English only, natural wording, sentence case for sentences, no trailing spaces.
- Never build a sentence from pieces: `Translation.tr("Unknown command: %1").arg(name)`, not
  `Translation.tr("Unknown command: ") + name`. Word order differs between languages.
- Plurals are not handled; write wording that works for any number (`%1 apps`).
- Do not wrap icon names, config keys, file paths, shell commands, product names, or debug logs.
- In plain `.js` files (no access to the `Translation` service) a model can mark its labels with a
  local `const Translation = { tr: text => text }` and let the QML translate at display time,
  see `modules/ii/startMenu/StartMenuModel.js`. The extractor only finds literal strings.
- Text shown by external programs (a kdialog filter, a terminal prompt) is translated in QML and
  handed over as an argument, never spliced into a shell string.

## Files

| File | Role |
| --- | --- |
| `translations/en_US.json` | Canonical list: every key mapped to itself, sorted. Generated, do not edit by hand. |
| `translations/<code>.json` | One flat JSON object per language, `"English text": "translation"`. |
| `translations/tools/` | Extractor, updater and cleaner (see below). |

A key whose value equals the key (the English text) is **not translated yet**. This is what the
tools write for new keys. Replace the value with the translation; if a word is really the same in
your language, leaving it identical is fine.

## Tools

Run from the repository root; they need only Python 3.

    # list what the code asks for, with the first file that uses each key (helps with context)
    python3 translations/tools/translation-manager.py --extract-only \
        --export-keys /tmp/keys.json --export-context /tmp/context.json

    # add missing keys to a language (value = English) and drop keys no longer in the code
    python3 translations/tools/translation-manager.py -l ro_RO -y

    # status of every language, or the cleaner / sync helpers
    translations/tools/manage-translations.sh status

The extractor reads every `*.qml` and `*.js` file, decodes escapes (`\n`, `\"`, `\uXXXX`) and
reports the calls it skipped because the argument is not a single literal. After changing
source strings, regenerate the canonical list by running the extractor and rewriting
`translations/en_US.json`, and regenerate the settings search index:

    python3 scripts/settings/gen-search-index.py

## Adding a language

1. Pick the locale code (`fr_FR`, `pt_BR`, ...).
2. Create the file: `python3 translations/tools/translation-manager.py -l fr_FR -y`
   (every key starts as its English text).
3. Translate the values. Keep placeholders (`%1`), line breaks (`\n`) and markup (`<tt>`) intact.
4. Select it in Settings, Languages (the list is built from the files in `translations/`).

## Testing a language without touching your desktop

Use a throwaway copy of the config so the test cannot change your real settings:

    cp -r ~/.config/infinityx /tmp/i18n-test/
    # in /tmp/i18n-test/infinityx/config.json set  "language": { "ui": "ro_RO" }
    XDG_CONFIG_HOME=/tmp/i18n-test qs -p settings.qml

To capture it headlessly, run the same command inside `cage -s` with `WLR_BACKENDS=headless
WLR_RENDERER=pixman` and take the screenshot with `grim`. The log shows
`[Translation] Language changed to ro_RO` when the file was picked up; a missing file is only a
warning and the English text is shown.
