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
MAX_LINES = 400  # lines of code: comments and blank lines are not counted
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

# Types and namespaces that come from Qt or Quickshell. Anything else a file
# instantiates or calls into must be defined in this tree and reachable from the file.
BUILTINS = set("""
Array Behavior Binding Flow GridView Bluetooth Canvas ClippingRectangle Column ColorAnimation ColumnLayout Component
Connections Date DesktopEntries DropArea Easing FileView Flickable Font Gradient GradientStop GridLayout
HoverHandler Hyprland HyprlandFocusGrab IconImage Image IpcHandler Item JSON Keys Layout ListModel
ListView Loader Math MouseArea MultiEffect NumberAnimation Number Object PanelWindow ParallelAnimation
PathAngleArc PathArc PathCubic PathLine PathMove PathPolyline PathQuad LinearGradient PauseAnimation ScriptModel ShaderEffectSource ScreencopyView PathSvg Scale PolkitAgent PamContext WlSessionLock WlSessionLockSurface Pipewire Process PropertyAnimation
PwNodePeakMonitor PwObjectTracker Qt QtObject Quickshell Rectangle Region Repeater Rotation Row RowLayout Scope
SequentialAnimation RadialGradient Shape ShapePath ShellRoot Singleton StdioCollector String SystemClock SystemTray
DragHandler TapHandler Transition Text TextEdit TextInput TextMetrics Timer Translate UPower UPowerDeviceState Variants WheelHandler
WlrLayershell Mpris Grid QsMenuAnchor RotationAnimator Socket SplitParser
""".split())


def err(path, msg):
    errors.append(f"{path.relative_to(root)}: {msg}")


def looks_like_regex(out):
    """A slash starts a regex literal when the code before it expects a value."""
    prev = "".join(out).rstrip()
    return prev == "" or prev[-1] in "=(,:[!&|?{};" or prev.endswith("return")


def strip_comments(text, keep_strings=True):
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if c in '"`':
            j = i + 1
            while j < n and text[j] != c:
                j += 2 if text[j] == "\\" else 1
            out.append(text[i:j + 1] if keep_strings else '""')
            i = j + 1
        elif c == "/" and not text.startswith(("//", "/*"), i) and looks_like_regex(out):
            j = i + 1
            in_class = False
            while j < n and (in_class or text[j] != "/") and text[j] != "\n":
                if text[j] == "\\":
                    j += 1
                elif text[j] == "[":
                    in_class = True
                elif text[j] == "]":
                    in_class = False
                j += 1
            out.append(text[i:j + 1] if keep_strings else "//")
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

    sloc = len([ln for ln in code.splitlines() if ln.strip()])
    if sloc > MAX_LINES:
        err(path, f"{sloc} lines of code (max {MAX_LINES}); split it")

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

# every type a file uses must exist in the tree and be reachable (same folder or imported)
where = {}
inline = {}
for path in root.rglob("*.qml"):
    where.setdefault(path.stem, set()).add(str(path.parent.relative_to(root)))
    for m in re.finditer(r"^\s*component\s+([A-Z]\w*)", path.read_text(encoding="utf-8"), re.M):
        inline.setdefault(path, set()).add(m.group(1))
for path in sorted(root.rglob("*.qml")):
    code = strip_comments(path.read_text(encoding="utf-8"), keep_strings=False)
    here = str(path.parent.relative_to(root))
    reach = {here} | {m.group(1).strip()[3:].replace(".", "/") for m in re.finditer(r"^\s*import\s+(qs\.\S+)", code, re.M)}
    names = set(re.findall(r"(?:^|[\s:(,\[])([A-Z][A-Za-z0-9_]*)\s*\{", code, re.M))
    names |= set(re.findall(r"(?<![\w.])([A-Z][A-Za-z0-9_]*)\.[a-z]\w*", code))
    for name in sorted(names):
        if name in BUILTINS or name in inline.get(path, ()):
            continue
        if name not in where:
            err(path, f"unknown type {name}: not in this tree and not a known Qt/Quickshell type")
        elif not (where[name] & reach):
            err(path, f"{name} lives in {sorted(where[name])[0]}/ but this file does not import it")
        elif here in where[name] and "/" in here and not (where[name] - {here}) & reach:
            err(path, f"{name} is a sibling file in the nested folder {here}/; Quickshell does not resolve those. Use an inline component, or move it up a level")

# a member used on a singleton (Name.member) must be declared in that singleton
members = {}
for path in root.rglob("*.qml"):
    text = path.read_text(encoding="utf-8")
    if "pragma Singleton" not in text:
        continue
    flat = strip_comments(text, keep_strings=False)
    found = set(re.findall(r"\bproperty\s+(?:alias\s+)?[\w.<>]+\s+(\w+)", flat))
    found |= set(re.findall(r"\bfunction\s+(\w+)\s*\(", flat))
    found |= set(re.findall(r"\bsignal\s+(\w+)", flat))
    found |= set(re.findall(r"\bid:\s*(\w+)", flat))
    members[path.stem] = (found | {"objectName"}, path)
for path in sorted(root.rglob("*.qml")):
    flat = strip_comments(path.read_text(encoding="utf-8"), keep_strings=False)
    for name, (found, owner) in members.items():
        if path == owner:
            continue
        for member in sorted(set(re.findall(r"(?<![\w.])%s\.(\w+)" % name, flat))):
            if member not in found:
                err(path, f"{name}.{member} is not declared in {owner.relative_to(root)}")

# names that break an Item (found the hard way): a property or id that shadows something the
# engine already gives every item or every Loader
ITEM_BUILTINS = set("""
left right top bottom horizontalCenter verticalCenter baseline
x y z width height implicitWidth implicitHeight visible enabled opacity scale rotation clip
focus activeFocus state data children parent resources transform
""".split())
for path in sorted(root.rglob("*.qml")):
    flat = strip_comments(path.read_text(encoding="utf-8"), keep_strings=False)
    for m in re.finditer(r"\bproperty\s+(?:alias\s+)?[\w.<>]+\s+(\w+)", flat):
        if m.group(1) in ITEM_BUILTINS:
            err(path, f"property '{m.group(1)}' shadows a built-in property of every Item; pick another name (e.g. timeLeft, not left)")
    if re.search(r"^\s*id:\s*item\s*$", flat, re.M):
        err(path, "id 'item' clashes with Loader.item inside a Component a Loader creates (the picture then reads undefined); use another id such as 'stat'")
    # a Loader owns its implicit size (it takes it from what it loads): assigning one is an error
    # and the whole file then fails to load
    for m in re.finditer(r"(?<![\w.])Loader\s*\{", flat):
        depth, i = 1, m.end()
        top = []
        while i < len(flat) and depth:
            ch = flat[i]
            depth += (ch == "{") - (ch == "}")
            if depth == 1 and ch not in "{}":
                top.append(ch)
            i += 1
        if re.search(r"\bimplicit(Width|Height)\s*:", "".join(top)):
            err(path, "a Loader must not set implicitWidth/implicitHeight; wrap it in an Item and set them there")

# a property, function or signal declared twice in the same file is a load error
# ("Duplicate property name") that nothing else catches
for path in sorted(root.rglob("*.qml")):
    flat = strip_comments(path.read_text(encoding="utf-8"), keep_strings=False)
    depth = 0
    seen = {}
    for lineno, line in enumerate(flat.splitlines(), 1):
        if depth == 1:
            m = (re.match(r"\s*(?:readonly\s+|required\s+|default\s+)*property\s+(?:alias\s+)?[\w.<>]+\s+(\w+)", line)
                 or re.match(r"\s*function\s+(\w+)", line) or re.match(r"\s*signal\s+(\w+)", line))
            if m:
                if m.group(1) in seen:
                    err(path, f"'{m.group(1)}' is declared twice (line {seen[m.group(1)]} and line {lineno}); QML refuses to load the file")
                seen[m.group(1)] = lineno
        depth += line.count("{") - line.count("}")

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
