#!/usr/bin/env python3
"""
Builds modules/settings/searchIndex.json for the Settings app search bar.

The settings pages are loaded lazily, so they cannot register their rows at runtime.
This script scans modules/settings/*.qml for `title:` / `text:` properties whose value is a
`Translation.tr("...")` literal and records them with their page and section.
Re-run it after changing the settings pages:  python3 scripts/settings/gen-search-index.py
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PAGES_DIR = ROOT / "modules" / "settings"
SETTINGS_QML = ROOT / "settings.qml"
OUT = PAGES_DIR / "searchIndex.json"

TR = r'Translation\.tr\("((?:[^"\\]|\\.)*)"\)'
PROP_RE = re.compile(r'^\s*(title|text|buttonText)\s*:\s*' + TR + r'\s*$')
OPEN_RE = re.compile(r'^\s*([A-Z][A-Za-z0-9_.]*)\s*\{')
SKIP_COMPONENTS = {"StyledToolTip", "PopupToolTip", "NoticeBox", "StyledText"}


def page_order():
    """Page component paths in the order of the `pages` array in settings.qml."""
    text = SETTINGS_QML.read_text(encoding="utf-8")
    return re.findall(r'component:\s*"(modules/settings/[A-Za-z]+\.qml)"', text)


def scan(path: Path):
    entries = []
    stack = []
    section = ""
    for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        code = line.split("//", 1)[0]
        m_open = OPEN_RE.match(code)
        prop = PROP_RE.match(code)
        if prop and stack:
            owner = stack[-1]
            label = bytes(prop.group(2), "utf-8").decode("unicode_escape")
            if owner == "ContentSection" and prop.group(1) == "title":
                section = label
                entries.append({"label": label, "section": "", "kind": "section"})
            elif owner not in SKIP_COMPONENTS and not any(s in SKIP_COMPONENTS for s in stack):
                entries.append({"label": label, "section": section, "kind": "item"})
        # Brace tracking (one component per line is the codebase style)
        opens = code.count("{")
        closes = code.count("}")
        if m_open:
            stack.append(m_open.group(1))
            opens -= 1
        for _ in range(opens):
            stack.append("{")
        for _ in range(closes):
            if stack:
                popped = stack.pop()
                if popped == "ContentSection":
                    section = ""
    return entries


def main():
    order = page_order()
    index = []
    for page_idx, rel in enumerate(order):
        path = ROOT / rel
        if path.name == "KitGallery.qml":  # the style guide is not a settings page
            continue
        if not path.exists():
            print(f"warning: missing page {rel}", file=sys.stderr)
            continue
        seen = set()
        for e in scan(path):
            key = (e["label"], e["section"])
            if key in seen or not e["label"].strip():
                continue
            seen.add(key)
            index.append({"page": page_idx, **e})
    OUT.write_text(json.dumps(index, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"{len(index)} entries -> {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
