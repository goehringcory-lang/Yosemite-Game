# Look test: three candidate art styles

> **Update:** Stages 1 (OKLCh palette via `tools/art32/vivid.py`, keeping water/lake/asphalt/concrete/wood/trail and road paint invariant so shaders and `RoadClear` stay intact) and 2 (quiet ground inside `tools/art32/ground32/finish.py`, without Stage 3 plant changes) are now **landed** in the repo. The plant half of stage 3 (trees, shrubs, flowers, grasses, every season; `kit.CLEAN` in `tools/art32/trees32/`) has landed too. The props half of stage 3 is landed too: `tools/art32/buildings32/` draws the buildings, tents, name boards and yard pieces from scratch on the art grid (run `paint.py`, then `tools/normals/normals.py` on what it lists), and `tools/art32/calm_props.py` settles the dither in the props listed in `calm_props.txt`. The insides of the buildings follow the same rules since the indoor pass (`tools/hubs/ahwahnee32/kit.py`: flat planes, no dither, light in even thirds of a step). Stage 4 (people) landed too, in a second design (see below). Stage 5 (HUD, dialogue box, menus, Journal, shop, backpack and maps in cream paper and honey oak: `UiInk`, `tools/ui/ui_art.gd`) has **landed** too.

The same frame drawn four ways, so we can pick a direction for a whole-game art pass. The candidates are built into `tools/look_test/out/` (not committed) and laid over the game's own pictures in memory, for one screenshot run only.

![Leidig Meadow: current, A, B, C](look_test_leidig.png)

Full-size frames: [current](look_test_leidig_current.png), [A](look_test_leidig_A.png), [B](look_test_leidig_B.png), [C](look_test_leidig_C.png).

## What each candidate changes

| | What changes | What it fixes |
|---|---|---|
| **A: palette only** | One colour rule in OKLCh is applied to every picture (`tools/look_test/vivid.py`). Olive and khaki move toward spring green. Ramps are hue-shifted: shadows go cool, lights go warm. Colour goes up most in the middle tones. Water is clearer but stays snowmelt green-blue, not lagoon cyan. Every ground colour is eased back where needed, so the ground shader still classes it as the same grass, water or flower, and seasons, wind and the river behave as before. | Problem 2 (the dark, olive palette). The speckle gets brighter, so it is *more* noticeable. |
| **B: A + quiet ground** | The painted grounds are repainted at the art-pixel grain (`quiet_ground.py`). Each kind of ground becomes two soft tones instead of speckle. Tufts, pebbles and small wildflower clumps are stamped in clusters with plain ground between them. Lips, rims, cast shadows, road paint and lot stripes are kept. A crisp lit lip runs along turf over bare ground. Tall meadow plants (grass, lupine, corn lily) are de-dithered and stand about a quarter lower. | Problem 1 (noisy ground), and a calmer ground behind people. |
| **C: B + people, props, HUD** | The player and three visitors are redrawn natively at 32px on the same 32×48 frame (`people32.py`). They have 2.5-head proportions (head 16×14), a face with a blink and a talking mouth, three-tone hue-shifted ramps, a full `#2a1c26` outline and a soft contact shadow. The player wears the creator's existing **Poppy** shirt, a red that nothing in the park's greens and blues uses. Trees, rocks and logs lose their dither speckle (`harmonize.py`). The HUD clock, panels and energy slot become a cream card with a honey-oak rim and dark text (`hud.py`). | Problems 3 and 4: one pixel size for people, and a player you find at a glance. |

![Character sheet: current and redrawn, 1x and 6x](look_test_cast.png)

![Palette: current and A](look_test_palette.png)

C is the only candidate tested beyond Leidig Meadow. Below it is shown against the current game in Tuolumne Meadows and Yosemite Village, by day and at dusk:

![Tuolumne Meadows](look_test_tuolumne.png)
![Yosemite Village](look_test_village.png)

## Recommendation: C, landed in stages

A on its own makes the meadow greener but also makes the speckle louder. B is the real fix for the ground, and it costs nothing in drawing: it is all generator work. Only C fixes the two complaints about people: the pixel sizes don't match, and the player gets lost in the meadow. C also holds up in the high country and the Village, by day and at dusk. Lamps, sky and night tint are untouched, so dusk still reads.

Weak spots in C as it stands:

- The people are a first native pass. Only walking, blink, talk and breathe are drawn; the acted poses reuse the standing frame.
- The frame is still 32×48. A figure taller than about 44 px needs `CharacterSheet.FRAME` changed, along with every offset and hitbox that uses it.
- The HUD is only partly converted. The clock card and the energy slot are cream. The compass bar and the place banner are drawn in code and keep the dark style for now.
- The frame mixes two styles on purpose. Only the four redrawn people are new. Everyone else is still in the old style: the patrol ranger walking the trail by the river in the Leidig frame, the deer and the rest of the cast. That mix is the main risk of a slow rollout, so the people in stage 4 should land together, not one at a time.
- The new palette has only been tried on these three scenes, by day and at dusk. It hasn't been tried at night, in snow or in the other life zones.
- Some prop scales look off now that the ground is calmer: the squirrel, the mushrooms and the log's pale rim. These are not part of any candidate.

## What rolling it out would take

| Stage | What | Who does it | Rough size |
|---|---|---|---|
| 1. Palette | Make `vivid.py`'s rule the palette. Rerun `palette.py` (the swatches), `ground32/ramps.py`, the water's colours in the ground shader (`water_art_color`), `walls32/ramps.py`, the trees32 and props32 finishes, `facades32.py --all`, the icons, `snap_colors.py` on the code colours, and the people through `PersonPass`/`Palette32`. | Generators, automatic | 1–2 days of reruns and eyeballing |
| 2. Quiet ground | Put `quiet_ground.py`'s steps into `ground32/finish.py`, then repaint all 68 grounds and their normals. Tuolumne and Tenaya need `tuolumne_ground.gd` adjusted by hand. | Generators, mostly automatic | 1–2 days, plus a look at every area |
| 3. Plants, trees and props | The de-dither and shortening passes run in `trees32`, `plants32` (131 plant pictures) and `props32`. Then refit any plant whose height changes (`fit_resized.py`). | Generators | About 1 day |
| 4. People | Teach `FigurePainter`/`PersonPass` (`tools/npcgen`) to draw native 32px figures in `people32.py`'s style. That covers the roughly **100 cast and visitor sheets**, **62 camp-life and trail people**, and the **character creator's parts** (12 parts in `PlayerLook.PARTS`, 27 wardrobe pieces), all drawn as code, not by hand. The acted columns (sit, wave, chop, stir, coil, haul) need new poses. The **99 portraits** can stay or follow later. | New drawing code plus review | The biggest stage: about 1–2 weeks |
| 5. HUD | Restyle the theme and panel pictures, and the panels drawn in code (`hud.gd`'s energy slot, compass, place card, `MenuInput.card_style`). Consider a pixel font at integer scale. | Hand work in UI code | 2–3 days |

**Tests and checks that would need new baselines or rules:** `ground_art_test` (the ground ramps), `icon_set_test` (the 46 palette colours), `player_look_test` (the default look matches `player.png` pixel for pixel), `wardrobe_test`, `closet_test`, `climb_v2_art_test` (palette colours), `cast_test` (art exists), and `facades32.json`'s checksums. The renderer compare stays as it is: it compares renderers, not stored pictures. The lighting workflow's before-and-after pictures would all change, as intended.

**Stage 4, second design (landed):** `scripts/player/figure_painter32.gd` replaces `people32.py`'s figures and paints everyone in the game: the cast, visitors, trail and camp people, and the player with every creator option and wardrobe piece. It draws all 26 painted columns (acted poses included) and keeps the sheet layout. The portraits are painted from the same ramps. A new player starts in the red Poppy shirt; the old green is still in the list as Sage. To compare two sets of sheets in the park, point `PEOPLE_DIR` on `tools/shots/people_shot.tscn` at a folder laid out like the project (`<dir>/assets/sprites/npcs/...`).

**Order to land it:** 1 → 2 → 3 in one PR each, so the renderer compare and the lighting pictures can be checked area by area. Then 4 behind the same switch as this test, until every sheet is redrawn. Then 5.

## Reproducing it

```bash
python3 tools/look_test/build.py A      # also B and C (C builds on B, which builds on A)
# one frame (needs a window); LOOK=current|A|B|C, SHOT_SCENE=leidig|tuolumne|village, SHOT_HOUR=10.5
LOOK=C SHOT_SCENE=leidig SHOT_DIR=/tmp/look xvfb-run -a -s "-screen 0 1920x1080x24" \
    godot --path . res://tools/look_test/look_shot.tscn
python3 tools/look_test/compose.py /tmp/look docs     # the comparison pictures
```

`look_shot.gd` swaps textures with `RenderingServer.texture_replace` for that run only. (The river's colours were a shader's own when the test was made, and were swapped too; the water is all one drawing now, in the ground shader.) With `LOOK` unset it takes the game as it is.
