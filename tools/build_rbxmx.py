"""Packs the scripts listed in default.project.json into WhatAmIScripts.rbxmx (git-ignored), for Studio's
Explorer > Insert from File... when the place has no Rojo connection. Run: python tools/build_rbxmx.py"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ref = 0


def item(cls, name, source=None):
    global ref
    ref += 1
    props = f'<string name="Name">{name}</string>'
    if source is not None:
        props += f'<ProtectedString name="Source"><![CDATA[{source.replace("]]>", "]]]]><![CDATA[>")}]]></ProtectedString>'
    return f'<Item class="{cls}" referent="RBX{ref}"><Properties>{props}</Properties>', "</Item>"


def script(path, name):
    n = path.name
    cls = "Script" if n.endswith(".server.luau") else "LocalScript" if n.endswith(".client.luau") else "ModuleScript"
    head, tail = item(cls, name, path.read_text(encoding="utf-8"))
    return head + tail


def folder(path, name):
    head, tail = item("Folder", name)
    kids = "".join(node_for(p, p.name.split(".")[0]) for p in sorted(path.iterdir()) if p.is_dir() or p.suffix == ".luau")
    return head + kids + tail


def node_for(path, name):
    return folder(path, name) if path.is_dir() else script(path, name)


def tree(node, name):
    if "$path" in node:
        return node_for(ROOT / node["$path"], name)
    head, tail = item(node.get("$className", "Folder"), name)
    return head + "".join(tree(v, k) for k, v in node.items() if not k.startswith("$")) + tail


project = json.loads((ROOT / "default.project.json").read_text(encoding="utf-8"))
head, tail = item("Folder", "WhatAmIScripts")
body = "".join(tree(v, k) for k, v in project["tree"].items() if not k.startswith("$"))
out = ROOT / "WhatAmIScripts.rbxmx"
out.write_text(f'<roblox version="4">{head}{body}{tail}</roblox>', encoding="utf-8")
print(out.name, ref, "items")
