#!/usr/bin/env python3
"""Compara els textos de l'app (extrets pel compilador) amb les traduccions.
Ús: swift build -Xswiftc -emit-localized-strings -Xswiftc -emit-localized-strings-path -Xswiftc <dir>
    python3 scripts/check-localizations.py <dir>"""
import glob, json, os, re, sys

IGNORE = {"%lld", "·", "%@: %@", "%lld×%lld", "⌘%lld", "Clipo"}
root = os.path.join(os.path.dirname(__file__), "..", "Resources")
keys = set()
for f in glob.glob(os.path.join(sys.argv[1], "*.stringsdata")):
    for entries in json.load(open(f)).get("tables", {}).values():
        keys |= {e["key"] for e in entries}
keys -= IGNORE

def parse(path):
    txt = open(path, encoding="utf-8").read()
    return dict(re.findall(r'^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)";', txt, re.M))

ok = True
for lang in ("en", "es"):
    have = {k.replace('\\"', '"') for k in parse(os.path.join(root, f"{lang}.lproj", "Localizable.strings"))}
    missing, extra = keys - have, have - keys
    for k in sorted(missing): print(f"[{lang}] falta: {k}"); ok = False
    for k in sorted(extra): print(f"[{lang}] sobra: {k}")
print("✓ Traduccions completes" if ok else "✗ Falten traduccions")
sys.exit(0 if ok else 1)
