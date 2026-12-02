#!/usr/bin/env python3
"""Writes index.json, the list Ripcord's Store reads, from each extensions/<name>/ripcord.json.

With --check it writes nothing and fails when index.json isn't what it would write, so CI
catches a manifest changed without the index.
"""
import json
import pathlib
import re
import sys

# Ripcord reads entries of this format only; a change it can't read takes a new number.
FORMAT = 1
ROOT = pathlib.Path(__file__).resolve().parent.parent


def entry(manifest_path):
    folder = manifest_path.parent.name
    path = f"extensions/{folder}"
    manifest = json.loads(manifest_path.read_text())
    name = manifest["name"]
    if name != folder:
        sys.exit(f"{path}/ripcord.json names it {name!r}; the folder must have its name")
    if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", name):
        sys.exit(f"{name}: a name is lowercase letters, digits and hyphens")
    # Installed without it, a compiled extension has no executable: Ripcord fetches only what's named.
    if ("native" in manifest.get("permissions", [])) != ("binary" in manifest):
        sys.exit(f"{name}: `native` and `binary` go together")
    item = {
        "name": name,
        "title": manifest["title"],
        "description": manifest.get("description", ""),
        "version": manifest.get("version", ""),
        "author": manifest.get("author", ""),
        "path": path,
        "permissions": manifest.get("permissions", []),
        "commands": [
            {"title": command["title"], "description": command.get("description", "")}
            for command in manifest["commands"]
        ],
    }
    # The app it's for, when it's for one: Ripcord's onboarding offers it only with that app installed.
    if manifest.get("app"):
        item["app"] = manifest["app"]
    if manifest.get("icon"):
        item["icon"] = f"{path}/{manifest['icon']}"
    if manifest.get("categories"):
        item["categories"] = manifest["categories"]
    return item


def main():
    entries = [entry(path) for path in sorted(ROOT.glob("extensions/*/ripcord.json"))]
    text = json.dumps({"format": FORMAT, "extensions": entries}, indent=2, ensure_ascii=False)
    text += "\n"
    index = ROOT / "index.json"
    if "--check" in sys.argv[1:]:
        if not index.exists() or index.read_text() != text:
            sys.exit("index.json is out of date: run scripts/build-index.py")
        return
    index.write_text(text)


main()
