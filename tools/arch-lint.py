#!/usr/bin/env python3
"""Architecture lint for the shell tree.

Usage: arch-lint.py [shell-dir]      (default: ./shell)

Enforces the rules in docs/ARCHITECTURE.md so the structure cannot drift:
layering, file size, windows only in host, colours and font sizes only in
tokens, singleton headers, balanced brackets, and surface registration.
"""
import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "shell")
MAX_LINES = 400
ALLOWED = {
    "core": {"core"},
    "components": {"core", "components"},
    "services": {"core", "services"},
    "bar": {"core", "components", "services", "bar"},
    "host": {"core", "components", "services", "bar", "host"},
    "surfaces": {"core", "components", "services", "host"},
    "standalone": {"core", "components", "services", "host", "standalone"},
}
WINDOW_LAYERS = {"host", "standalone"}
WINDOWS = re.compile(r"\b(PanelWindow|FloatingWindow|PopupWindow|WlSessionLock)\b")
errors = []


def err(path, msg):
    errors.append(f"{path.relative_to(root)}: {msg}")


def strip_comments(text, keep_strings=True):
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if c == '"':
            j = i + 1
            while j < n and text[j] != '"':
                j += 2 if text[j] == "\\" else 1
            out.append(text[i:j + 1] if keep_strings else '""')
            i = j + 1
        elif text.startswith("//", i):
            while i < n and text[i] != "\n":
                i += 1
        elif text.startswith("/*", i):
            j = text.find("*/", i + 2)
            i = n if j < 0 else j + 2
        else:
            out.append(c)
            i += 1
    return "".join(out)


dirs = {p.name for p in root.iterdir() if p.is_dir()}
for path in sorted(root.rglob("*.qml")):
    rel = path.relative_to(root)
    layer = rel.parts[0] if len(rel.parts) > 1 else "root"
    raw = path.read_text(encoding="utf-8")
    code = strip_comments(raw)

    if len(raw.splitlines()) > MAX_LINES:
        err(path, f"{len(raw.splitlines())} lines (max {MAX_LINES}); split it")

    for m in re.finditer(r"^\s*import\s+(.+)$", code, re.M):
        target = m.group(1).strip()
        if target.startswith('"'):
            err(path, "relative import; use import qs.<folder>")
        elif target.startswith("qs."):
            dep = target[3:].split(".")[0]
            if dep not in dirs:
                err(path, f"import {target}: no such folder")
            elif layer in ALLOWED and dep not in ALLOWED[layer]:
                err(path, f"layer '{layer}' may not import '{dep}'")

    if layer not in WINDOW_LAYERS and layer != "root" and WINDOWS.search(code):
        err(path, "window types belong in host/ (or standalone/)")

    if layer != "core":
        if re.search(r'"#[0-9a-fA-F]{3,8}"|Qt\.rgba\(', code):
            err(path, "raw colour; add a token to core/Tokens.qml")
    if layer not in ("core", "components"):
        if re.search(r"pixelSize:\s*\d", code):
            err(path, "literal font size; use a Tokens.fs* value")

    if "pragma Singleton" in raw:
        head = raw.split("pragma Singleton")[0]
        if "{" in head:
            err(path, "curly brace above 'pragma Singleton' (Quickshell would not see the singleton)")

    flat = strip_comments(raw, keep_strings=False)
    for a, b in ("{}", "()", "[]"):
        if flat.count(a) != flat.count(b):
            err(path, f"unbalanced {a}{b}: {flat.count(a)} vs {flat.count(b)}")

    if layer == "surfaces" and path.name.endswith("Surface.qml"):
        if not re.search(r"^Surface\s*\{", code, re.M):
            err(path, "a surface must be rooted at Surface")

# surface registration: SurfaceState.available <-> surfaces/<name>/<Name>Surface.qml
state = root / "services" / "SurfaceState.qml"
if state.exists():
    m = re.search(r"available:\s*\[(.*?)\]", state.read_text(encoding="utf-8"), re.S)
    listed = set(re.findall(r'"([^"]+)"', m.group(1))) if m else set()
    found = set()
    sdir = root / "surfaces"
    if sdir.exists():
        for d in sdir.iterdir():
            if d.is_dir():
                if (d / f"{d.name.capitalize()}Surface.qml").exists():
                    found.add(d.name)
                else:
                    errors.append(f"surfaces/{d.name}: missing {d.name.capitalize()}Surface.qml")
    for name in sorted(listed - found):
        errors.append(f"SurfaceState.available lists '{name}' but surfaces/{name}/ has no surface")
    for name in sorted(found - listed):
        errors.append(f"surfaces/{name} exists but is not in SurfaceState.available")

count = len(list(root.rglob("*.qml")))
if errors:
    print("\n".join(errors))
    print(f"\n{len(errors)} problem(s) in {count} files")
    sys.exit(1)
print(f"ok: {count} files")
