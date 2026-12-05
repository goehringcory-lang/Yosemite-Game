# The icon set

Every backpack, shop, journal and toast icon (items, food, fish, gear, cams,
clothes, keepsakes, cooked dishes) is drawn to one set of rules, agreed with
Fable on 2026-12-05 and written at the top of `icon_set.py`: a 16x16 master
taken to 32x32 by Scale2x, one closed `2a1b14` rim, light from the upper
left, the drawing inside the middle 28x28, only the 46 palette colours.
`tests/icon_set_test` checks every icon in the game against those rules.

- `icon_set.py` writes the set. Each icon is either a hand-drawn master in
  `masters/*.py` (cams and nuts, climbing gear, small things like flies and
  pitons, papers and cards, soft goods, wearables) or the finish pass over
  the picture shipped at `SOURCE_REV` (forage, foods, dishes, story goods,
  hats...). Both read fixed sources, so reruns give the same pixels.
- `targets.json` lists every picture: its key, the PNG (and 32x32 frame in a
  sheet) it lives in, and what uses it. `"stand": true` puts it on the bottom.
- `icon_dump.tscn` dumps every icon the game shows (with `ICON_DIR`), and
  `icon_audit.py` turns a dump into a contact sheet plus numbers.

## Adding an icon

1. Draw it with its usual generator (or by hand) so the game has the file.
2. Dump the icons and add the new picture's row to `targets.json`
   (key, cat, name, src, region, size, uses).
3. Either draw a master for its key in `masters/` (no rim, inside 12x12,
   palette names like `granite3`), or commit the new picture first and move
   `SOURCE_REV` to that commit so the finish pass can read it.
4. `python3 tools/icons/icon_set.py --only <key> --preview /tmp/p.png`, look,
   then run it without `--preview`, reimport, and run `tests/icon_set_test`.

The older generators (`tools/ui/*_icons.gd`, `tools/npcgen/*_icons.gd`,
`tools/discovery/*_icons.py`, `tools/high_sierra/*_icons.gd`) still write the
pre-set pictures; after running one, run `icon_set.py` again.
