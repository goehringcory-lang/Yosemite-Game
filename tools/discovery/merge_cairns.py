#!/usr/bin/env python3
"""Writes the cairn lines tools/discovery/cairn_lines.tscn printed into
data/park/finds.json and rock_notes.json, as whole numbers, leaving the rest
of each file as it was.

    python3 tools/discovery/merge_cairns.py /tmp/cairns.txt
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def main():
    lines = {}
    for line in Path(sys.argv[1]).read_text().splitlines():
        if line.startswith("CAIRNS "):
            parts = line.split()
            lines[parts[1]] = [[int(v) for v in p.split(",")] for p in parts[2:]]
    for name, key in (("finds.json", "finds"), ("rock_notes.json", "notes")):
        path = ROOT / "data" / "park" / name
        data = json.loads(path.read_text())
        for entry in data[key]:
            if entry["id"] in lines and lines[entry["id"]]:
                entry["cairns"] = lines[entry["id"]]
        path.write_text(json.dumps(data, indent="\t", ensure_ascii=False) + "\n")
    print("\n".join("%s: %d cairns" % (k, len(v)) for k, v in lines.items()))


if __name__ == "__main__":
    main()
