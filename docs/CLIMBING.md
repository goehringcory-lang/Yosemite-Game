# Climbing (the screen players get today)

This is the original climbing screen ("v1"), and it is what players climb on: every route, boulder problem and rescue. The rebuild in [CLIMBING_V2.md](CLIMBING_V2.md) was the default from 2026-12-18 to 2026-12-22 and is switched off again (the project owner liked this one better). For the player-facing description of the play loop (route card, reading holds, pump, protecting, cruxes, nights, flow) read [CLIMBING_MINIGAME.md](CLIMBING_MINIGAME.md); this page is the developer map.

Climbing is the heart of the game: the guidebook's tick list is the main story line, and the rack you curate (from quests, climbs and "booty" found on walls) drives what you can climb.

## What it does

- Every route in the guidebook has its own climb, set in the real place, with its own pitches, rock, skyline and weather.
- A climb is a grid of holds (`ClimbState.COLUMNS` wide). Each move costs stamina and six game minutes. Pump, flow and technique change the cost. You protect with quickdraws on bolts and old pitons, or cams and nuts in cracks; running out of stamina is a fall to your last piece.
- Cruxes ask for a short skill check. Four are quick ones (`timing`, `rhythm`, `mash`, `dyno`), four are longer ones with their own rules (`swing`, `layback`, nailing a piton, hauling a bag). They are played on the wall with the climber's own body (`ClimbCruxStage`), not in a panel over it; only placing gear, nailing and hauling keep a panel.
- **Throws:** Shift + an arrow, held, crouches for the good hold two rows up; let go in the green to leap (`ThrowCheck`, `ClimbState.start_throw`). It skips a row, costs more, and a miss takes your feet off. Never past a crux, a roof or a ledge.
- **Saves:** the first time you come off on a pitch, one hand stays on: three arrows (two feet, then the hand) put you back (`SaveCheck`, `ClimbState.peel`). Not over the pads and not on snow.
- **The wall is alive:** one or two moments a pitch (`WallMoments`): stones, a gust, swifts, a frog or lizard on a hold, and holds that come loose. Everything that can hurt warns first, and Down (tuck in) answers it. With Climbing moves on Simple they never cost anything.
- Throws, saves and moments only happen on the screen (`ClimbState.live`), so a bot that plays the rules alone sees the same balance as before.
- Assist options (`Settings.timing`, `Settings.climb_moves`, runout fear) soften timing, change how moves are made, and scale how scared a leader gets. See [SAVES_AND_SETTINGS.md](SAVES_AND_SETTINGS.md).

## Key files

| File | Role |
|------|------|
| `scripts/climb/climb_start.gd` (`ClimbStart`) | The sign and rope coil at the foot of a route. Checks gear and food, runs the climb, records the tick (`QuestLog.record_climb`), applies elapsed time once, hands the result to `Achievements` and `Perks`, and unlocks a destination hub. Chooses v1 or v2 (`uses_v2`). |
| `scenes/climb/climb_minigame.tscn`, `scripts/climb/climb_minigame.gd` (`ClimbMinigame`) | The screen: draws the wall, turns input into moves. |
| `scripts/climb/climb_state.gd` (`ClimbState`) | **The rules, with no drawing or input**, so tests and bots play a climb directly. |
| `scripts/climb/route_data.gd` (`RouteData`), `data/routes/*.tres` | One resource per route: grade, pitches, required gear, nights, protection, destination, guidebook chapter, partner quest. About 14 routes. |
| `scripts/climb/climb_profiles.gd` (`ClimbProfiles`) | What each route looks and plays like: place, rock, skyline (`view`), sun hours, and every pitch's spec (style, cracks, bolts, pins, crux kind, rests, beta). The header lists every key. |
| `scripts/climb/climb_rack.gd` (`ClimbRack`) | Crack widths on the Camalot scale (0 to 7), and which cams and nuts fit. |
| `scripts/climb/climb_reach.gd` (`ClimbReach`) | One move: hold to reach, let go to grab; technique per hold (jug, edge, crimp, jam, sloper), precise/good/sloppy grabs, alternating hands. |
| `scripts/climb/checks/*.gd` | The longer skill checks (`ClimbCheck` base, `SwingCheck`, `LaybackCheck`, `NailCheck`, `HaulCheck`) and the gear checks (`PlaceCheck`, `ClipCheck`, `BootyCheck`). `SaveCheck` and `ThrowCheck` are the save and the throw. `ClimbState.make_check` builds the pending one. |
| `scripts/climb/wall_moments.gd` (`WallMoments`), `scripts/climb/art/climb_moments_art.gd` | What the wall does while you climb: planned per pitch, no drawing or input; the art draws it. |
| `scripts/climb/art/climb_crux_stage.gd` (`ClimbCruxStage`) | A crux on the wall: where the body goes, the pose, the drawing and the key hint for each kind. Add a new crux kind here. |
| `scripts/climb/wall_booty.gd` (autoload `WallBooty`), `data/climb/wall_booty.json` | Stuck gear found on walls, once per game. Ids are saved: never change one. |
| `scripts/climb/wall_weather.gd` (`WallWeather`) | Wet rock, wind, heat and storms on the wall from the day's weather and the route's sun hours. |
| `scripts/climb/art/*.gd` | All painting: rock, sky, landscape, props, hands, HUD, light, night, hi-res climber. Facts about each route live in `ClimbProfiles`, not in the painters. |
| `scripts/climb/art/climb_summit_view.gd` (`ClimbSummitView`) | The view from the top of a route: its baked picture, the camera's move over it, and where the two of you stand on its rock. |
| `scripts/climb/rescue_lower.gd` | The rescue lowering minigame (its own screen, painted at full size with `MiniArt`). |
| `scripts/story/gear.gd` (autoload `Gear`), `scripts/story/gear_data.gd`, `data/gear/*.tres` | What you carry, the gear bag (`BAG_ROOM`), sizes, trade values. |
| `scripts/story/achievements.gd` | Medals, records, summits, flow streaks. |

## How to extend it safely

**Add a route**
1. Make `data/routes/<id>.tres` (`RouteData`), with the guidebook chapter and order.
2. Add the route's profile in `ClimbProfiles` (pitches, place, rock, view, food, sun).
3. Place a `ClimbStart` with that route in a story overlay (`scenes/story/content/<region>.tscn`), somewhere the player can walk to (`climb_access_test` checks).
4. If gear gates it, check the gear curve (`cast_test`) so every climb is reachable in story order.
5. Run `climb_test`, `climb_screen_test` (needs a window, xvfb), `climb_access_test`, `cast_test`.
6. For a v2 version of the same route, see [CLIMBING_V2.md](CLIMBING_V2.md): v2 has its own route JSON.

**Add a crux kind or pitch style:** extend `ClimbProfiles` keys first, then `ClimbState` rules, then the painter. Keep the rules in `ClimbState` so bots and tests still work without drawing.

**Add gear:** a `GearData` resource in `data/gear/`, a trade value (`GearData.trade_value`), an entry in `Gear.BULK` (bag room), and a width range for cams/nuts. See [ECONOMY.md](ECONOMY.md).

## Known gotchas

- The caller (`ClimbStart`) records the tick once and applies elapsed time once. Do not do either inside the screen.
- A route's `food` value is checked by tests: a careful climber must be able to top out with it.
- `climb_screen_test` plays every route frame by frame on the real screen and needs a display (`xvfb-run`). Run it alone: it can fail when another Godot process loads the machine (the King Swing check is timing based).
- Hands and feet are checked against every hold (`climber_hands_test`), so a new hold shape needs art for it.
- `ClimbStart.uses_v2` picks the screen. With nothing set (no `VALLEY_CLIMB_V2`, no `valley/climb_v2` project setting) it is always this one.
- The v1 screen gets regular feel polish (moves, falls and sends have weight since PR #302). To watch motion frame by frame, use `tools/shots/climb_film.tscn` with Godot's movie writer (needs a window; see its header for `FILM_*` variables). Check open PRs before restructuring the screen.

- To watch real play, `tools/shots/climb_play_film.tscn` films `ClimbLiveBot` (keys only, a bit late and a bit off); `tools/shots/climb_live_shot.tscn` photographs every crux and wall moment.

## Tests that guard it

`climb_test` (every route's pitches are authored, rules), `climb_live_test` (saves, throws, wall moments, two routes by keys alone), `climb_checks_test`, `climb_screen_test` (real screen, xvfb), `climb_access_test`, `climber_hands_test`, `gear_placement_test`, `gear_tent_test`, `gear_bag_test`, `climber_trades_test`, `achievements_test`, `assist_test`, `rescue_test`. `tests/climb_bot.gd` is the scripted climber the tests share.

## Related

[CLIMBING_MINIGAME.md](CLIMBING_MINIGAME.md), [CLIMBING_V2.md](CLIMBING_V2.md), [HOMESTEAD.md](HOMESTEAD.md) (the rack at camp), [QUESTS.md](QUESTS.md) (the tick list), [ECONOMY.md](ECONOMY.md) (selling spare gear).
