#!/usr/bin/env python3
"""Keeps a rebuilt scene's node unique ids the same as before, where the same
node (by its path) is still there, so a rebuild's diff shows only what
changed. New nodes keep the ids Godot gave them.

    python3 tools/hubs/keep_unique_ids.py OLD.tscn NEW.tscn   # rewrites NEW
"""
import re
import sys

NODE = re.compile(r'^\[node name="([^"]+)"(?: type="[^"]*")?(?: parent="([^"]*)")?.*?unique_id=(\d+)')


def ids(text: str) -> dict:
    out = {}
    for line in text.splitlines():
        m = NODE.match(line)
        if m:
            name, parent, uid = m.groups()
            path = name if parent is None else (name if parent == "." else parent + "/" + name)
            if parent is None:
                path = "."
            out[path] = uid
    return out


def main() -> None:
    old_text = open(sys.argv[1]).read()
    new_text = open(sys.argv[2]).read()
    old = ids(old_text)
    used = set(old.values())
    lines = []
    for line in new_text.splitlines(keepends=True):
        m = NODE.match(line)
        if m:
            name, parent, uid = m.groups()
            path = "." if parent is None else (name if parent == "." else parent + "/" + name)
            keep = old.get(path)
            if keep and keep != uid:
                line = line.replace(f"unique_id={uid}", f"unique_id={keep}", 1)
            elif not keep and uid in used:
                pass
        lines.append(line)
    open(sys.argv[2], "w").write("".join(lines))


if __name__ == "__main__":
    main()
