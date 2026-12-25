# The raft, its rental and what stands in the river

Blender models and lights them; the game shows 32px pixel art, one art pixel to
a game pixel, in the game's own colors. How a model becomes pixels is the
props' studio (`../props/`: its README has the setup and the rules). `view.py`
sets that studio up for things lying on the water: how flat the ground is drawn
(`RaftBody.FLAT`), the sun, the light off the river, a shadow in it.

| File | What |
| --- | --- |
| `rafts.py` | the raft at 32 headings, the one waiting on the sand, the stack |
| `stand.py` | the rental's canopy and counter (two pictures, with Wade between them), paddles, the slate, the landing's board, a towel |
| `river.py` | the fallen trees, gravel bars and bridge piers in `data/raft/river.json`, each to its own length and width |
| `crew.py` | whoever sits in a raft and the swimmer, as layers (`crew_kit/`, `swim_kit/`) that `FigurePainter32.paint_posed` dresses in anyone's look |

    python tools/blender/raft/bake.py                  # everything, about 2 minutes on 4 cores
    python tools/blender/raft/bake.py raft park_log    # by name (raft: the 32 headings)
    python tools/blender/raft/bake.py --out DIR        # somewhere else, to look at first
    python3 tools/normals/normals.py FILE...           # those that have light maps
    python3 tools/raft/card_art.py                     # the River Card shows these too
    godot --headless --path . --import

The people need the setup in `../people/README.md` instead of the props':

    python tools/blender/raft/crew.py                      # everything, about 5 minutes
    python tools/blender/raft/crew.py crew/top_plaid       # by name; --out DIR works too
    godot --headless --path . --import
    godot --headless --path . -s res://tools/raft/crew_sheets.gd   # those who aren't you
    godot --headless --path . --import

- **A new stroke, or an arm that misses the paddle?** The joints and the paddle
  are in `data/raft/crew_poses.json`, for the bake and for `RaftCrew` alike.
- **People sit by the raft's measure.** `STRAIGHT`, `TURN`, `FAT` and `TALL`
  go with `RaftSprite.TUBE_OUT` and `TUBE_UP`, and with the hull `RaftBody`
  bumps by. `raft_front` is the near tube again, drawn over the feet of whoever
  sits on the far one.
- **Moved or resized something in `river.json`?** Bake it again by its id.
  `river/river_art.json` says where its "at" falls in the picture.
- **A pier is two pictures,** its nose upstream and its `_tail` downstream. The
  middle is under the bridge, and the deck there is painted in the ground.
- **The number on the slate** is chalked on by the game (`RaftStand.CHALK_AT`).
