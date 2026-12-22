# The icon set

Every backpack, shop, journal and toast icon (items, food, fish, gear, cams,
clothes, keepsakes, cooked dishes) is drawn natively: one art pixel is one
game pixel, one closed `2c1b1a` rim, light from the upper left, only palette
colours. `tests/icon_set_test` checks every icon against those rules.

- `native/painter.py` paints a list of shapes at any size. `native/specs/*.py`
  holds one short function per icon (`kit.py` has the shared shapes).
- `icon_set.py` writes each one at 32x32 over the game's PNG, and at 16x16
  into `assets/sprites/items_small.png` for things lying in the world and the
  small rows on cards and toasts (`ItemArt.small`).
- `targets.json` lists every picture: its key, the PNG (and frame in a sheet)
  it lives in, and what uses it.
- `icon_dump.tscn` dumps every icon the game shows (with `ICON_DIR`), and
  `icon_audit.py` turns a dump into a contact sheet plus numbers.

## Adding an icon

1. Give the item a PNG (any placeholder 32x32) and add its row to `targets.json`.
2. Write a function named for its key in `native/specs/`.
3. `python3 tools/icons/icon_set.py --only <key> --preview /tmp/p.png`, look,
   then run it without `--preview`, reimport, and run `tests/icon_set_test`.

The older generators (`tools/ui/*_icons.gd`, `tools/npcgen/*_icons.gd`,
`tools/discovery/*_icons.py`, `tools/high_sierra/*_icons.gd`) still write old
pictures; after running one, run `icon_set.py` again.
