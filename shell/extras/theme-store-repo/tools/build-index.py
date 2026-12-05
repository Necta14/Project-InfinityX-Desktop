#!/usr/bin/env python3
"""Rebuilds packs/*.zip and index.json from themes/ (run from anywhere).

  tools/build-index.py [--base-url URL]

The default base URL is this repository's raw GitHub address; the shell fetches index.json
from there. Zips are deterministic, so running this twice changes nothing.
"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
BASE = "https://raw.githubusercontent.com/Necta14/Project-InfinityX-Desktop-Themes/main"
base = BASE
if "--base-url" in sys.argv:
    base = sys.argv[sys.argv.index("--base-url") + 1]
sys.exit(subprocess.call([sys.executable, "-I", os.path.join(HERE, "theme-pack.py"), "index",
                          os.path.join(ROOT, "themes"), "-o", os.path.join(ROOT, "index.json"),
                          "--base-url", base, "--zips", os.path.join(ROOT, "packs")]))
