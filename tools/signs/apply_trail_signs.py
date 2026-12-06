#!/usr/bin/env python3
"""Points each sign in data/park/trail_signs.json at its baked rust-steel
picture (tools/signs/bake_trail_signs.gd), with the post's foot on the node,
and takes out the other sign nodes listed under "merge" and "remove" so one
sign stands at each spot. Safe to run again, and run it again after an area is
rebuilt by its builder (which still draws the old signs).

    python3 tools/signs/apply_trail_signs.py
"""
import json
import os
import re
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DATA = os.path.join(ROOT, "data/park/trail_signs.json")
ART = "res://assets/sprites/trail_signs/"


def scene_path(scene):
    if "/" in scene:
        return os.path.join(ROOT, "scenes", scene + ".tscn")
    return os.path.join(ROOT, "scenes/regions", scene + ".tscn")


def png_size(path):
    with open(path, "rb") as f:
        head = f.read(24)
    return struct.unpack(">II", head[16:24])


def uid_of(res_path):
    imp = os.path.join(ROOT, res_path[len("res://"):] + ".import")
    if not os.path.exists(imp):
        return ""
    m = re.search(r'^uid="([^"]+)"', open(imp).read(), re.M)
    return m.group(1) if m else ""


def split(text):
    """The file as [header, block, block, ...]: each block starts with '['."""
    return re.split(r"\n(?=\[)", text)


def node_path(block):
    head = block.split("\n", 1)[0]
    name = re.search(r'name="([^"]+)"', head).group(1)
    parent = re.search(r'parent="([^"]*)"', head)
    if not parent:
        return "."
    return name if parent.group(1) == "." else parent.group(1) + "/" + name


def find_node(blocks, name):
    """The path of the one node called [name] (not the root)."""
    found = [node_path(b) for b in blocks if b.startswith("[node ") and re.search(r'^\[node name="%s"' % re.escape(name), b) and "parent=" in b.split("\n", 1)[0]]
    if len(found) != 1:
        return None
    return found[0]


## Per scene file, resource ids this run stopped using (only these are tidied).
LOOSE = {}


def remove_node(blocks, path, loose):
    keep = []
    for b in blocks:
        if b.startswith("[node ") and "parent=" in b.split("\n", 1)[0]:
            p = node_path(b)
            if p == path or p.startswith(path + "/"):
                loose.update(re.findall(r'(?:Ext|Sub)Resource\("([^"]+)"\)', b))
                continue
        keep.append(b)
    return keep


def tidy(blocks, loose):
    """Drops the resources in [loose] that nothing uses any more."""
    body = "\n".join(blocks)
    out = []
    for b in blocks:
        m = re.match(r'\[(ext_resource|sub_resource) [^\]]* id="([^"]+)"', b)
        if m and m.group(2) in loose:
            kind = "ExtResource" if m.group(1) == "ext_resource" else "SubResource"
            if '%s("%s")' % (kind, m.group(2)) not in body:
                continue
        out.append(b)
    return out


def add_ext(blocks, res_path):
    for b in blocks:
        m = re.match(r'\[ext_resource [^\]]*path="%s" id="([^"]+)"' % re.escape(res_path), b)
        if m:
            return m.group(1)
    ids = [re.search(r' id="([^"]+)"', b).group(1) for b in blocks if b.startswith("[ext_resource ")]
    n = 1
    while "ts%d" % n in ids:
        n += 1
    new_id = "ts%d" % n
    uid = uid_of(res_path)
    line = '[ext_resource type="Texture2D"%s path="%s" id="%s"]' % (' uid="%s"' % uid if uid else "", res_path, new_id)
    last = max([i for i, b in enumerate(blocks) if b.startswith("[ext_resource ")] or [0])
    # an ext_resource block is one line; keep the blank line after the last
    if blocks[last].startswith("[ext_resource "):
        rest = blocks[last][len(blocks[last].split("\n", 1)[0]):]
        blocks[last] = blocks[last].split("\n", 1)[0]
        blocks.insert(last + 1, line + rest)
    else:
        blocks.insert(1, line + "\n")
    return new_id


def apply(sign, files):
    scene = sign["scene"]
    path = scene_path(scene)
    if path not in files:
        files[path] = split(open(path).read())
    blocks = files[path]
    node = find_node(blocks, sign["node"])
    if node is None:
        print("  ! %s: no single node %s" % (scene, sign["node"]))
        return False
    for other in sign.get("merge", []):
        gone = find_node(blocks, other)
        if gone:
            blocks = remove_node(blocks, gone, LOOSE.setdefault(path, set()))
    art = "%s%s__%s.png" % (ART, scene.replace("/", "_"), sign["node"])
    w, h = png_size(os.path.join(ROOT, art[len("res://"):]))
    ext = add_ext(blocks, art)
    sprite = node + "/Sprite"
    done = False
    for i, b in enumerate(blocks):
        if b.startswith("[node ") and "parent=" in b.split("\n", 1)[0] and node_path(b) == sprite:
            LOOSE.setdefault(path, set()).update(re.findall(r'texture = ExtResource\("([^"]+)"\)', b))
            b = re.sub(r'texture = ExtResource\("[^"]+"\)', 'texture = ExtResource("%s")' % ext, b)
            offset = "offset = Vector2(0, %s)" % (("%g" % (-h / 2.0)))
            if re.search(r"\noffset = Vector2\([^)]*\)", b):
                b = re.sub(r"\noffset = Vector2\([^)]*\)", "\n" + offset, b)
            else:
                b = re.sub(r'(\ntexture = ExtResource\("[^"]+"\))', r"\1\n" + offset, b)
            blocks[i] = b
            done = True
    if not done:
        print("  ! %s: %s has no Sprite" % (scene, node))
    files[path] = blocks
    for other_scene, other in sign.get("remove", []):
        op = scene_path(other_scene)
        if op not in files:
            files[op] = split(open(op).read())
        gone = find_node(files[op], other)
        if gone:
            files[op] = remove_node(files[op], gone, LOOSE.setdefault(op, set()))
    return done


def main():
    data = json.load(open(DATA))
    files = {}
    ok = 0
    for sign in data["signs"]:
        ok += 1 if apply(sign, files) else 0
    for path, blocks in files.items():
        blocks = tidy(blocks, LOOSE.get(path, set()))
        text = "\n".join(blocks)
        if text != open(path).read():
            open(path, "w").write(text)
    print("%d of %d signs applied in %d scenes" % (ok, len(data["signs"]), len(files)))
    return 0 if ok == len(data["signs"]) else 1


if __name__ == "__main__":
    sys.exit(main())
