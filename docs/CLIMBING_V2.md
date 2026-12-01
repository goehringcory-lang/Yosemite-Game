# Climbing v2 (built, switched off)

Climbing v2 is a full rebuild of climbing: per-action pace (the wall waits for you), an auto-picked next hand you aim at holds with a ghost-pose preview, one body button for the hips, pump and gas with food as fuel, rope pulled up an arm-length at a time to clip, cams offered and read by their lobes, nuts that need a constriction, soft real falls, cruxes as sequence puzzles, and a hi-res full-body climber with a living camera. No timing bars, no arrow minigames, no hand close-ups.

**Status:** built and tested, but **off by default**. Players still get the screen described in [CLIMBING.md](CLIMBING.md). The project owner chose (2026-12-01) to polish v1 first, so do not assume v2 is what players see. `ClimbStart` already hands v2 results to `Achievements`, `Perks` and `QuestLog` the same way v1 does, so the switch is a flip, not a port.

## The switch

`ClimbV2.enabled_for(route_id)` (`scripts/climb/v2/climb_v2.gd`) is true when any of these says so:

- `ClimbV2.force = true/false` from code (tests use this; `null` means ask the others),
- environment `VALLEY_CLIMB_V2=1` (every route) or `VALLEY_CLIMB_V2=swan_slab,nutcracker` (those routes),
- project setting `valley/climb_v2` (same values; not set in `project.godot` today).

`ClimbStart.uses_v2` is also false for boulders and rescues, which always stay on v1.

## Read first

`scripts/climb/v2/CONTRACTS.md` is the real reference: who owns which system, which system writes which session field, the move pipeline, phases and verbs, units, the event bus, snapshots and the result. Each system also has its own page:

| System | Folder | Page | Interface (`contracts/`) |
|--------|--------|------|---------------------------|
| Wall and routes | `wall/` | `wall/README.md` | `WallSource` |
| Controls and body | `body/` | (code comments) | `BodySystem` |
| Pump, gas, food, fear | `effort/` | `effort/EFFORT.md` | `EffortSystem` |
| Rope and clipping | `rope/` | (code comments) | `RopeSystem` |
| Trad gear | `gear/` | `gear/GEAR.md` | `GearSystem` |
| Falls and partner | `falls/` | `falls/FALLS.md` | `FallSystem` |
| Cruxes and big-wall specials | `cruxes/` | `cruxes/CRUXES.md` | `CruxSystem` |
| Climber art | `art/` | (code comments) | `ClimberView` |
| Look, camera, sound | `look/` | (code comments) | `ClimbLook` |
| Director, registry, screen | `core/`, `screen/`, `contracts/` | `CONTRACTS.md` | all |

## How it fits together

- **Plug-in by path.** `ClimbSystems` (`core/climb_systems.gd`) loads `scripts/climb/v2/<folder>/<folder>.gd` if it exists, else the permanent stub in `contracts/stubs/`. Real scripts extend the interface class. Tests call `ClimbSystems.pin_stubs_except([&"rope"])` so one system is tested alone.
- **Director** (`core/climb_director.gd`): the move pipeline is `body.preview -> cruxes.constrain -> effort.price -> falls.risk` (pure, no random draws), then `commit`. Phases are `read, climb, clip, place, fall, special, belay, result`. Random numbers only come from `session.rng_for(<system id>)`, so the same seed climbs the same way.
- **Screen:** `scenes/climb/climb_screen_v2.tscn`, `screen/climb_screen_v2.gd`.
- **Units:** metres, y up from the lower belay, `ClimbV2.PX_PER_M` = 60. Crack widths are floats on the Camalot scale.
- **Data:** every route's pitches are in `data/climb/v2/routes/<id>.json` (the old `ClimbProfiles` converted by `tools/climb_v2/convert_routes.tscn`; `tools/climb_v2/topo.py` draws a topo). `data/climb/v2/fixture_pitch.json` is the frozen test fixture: never edit it.
- **New input actions** (rebindable): `climb_swap` (Z/LB), `climb_rope` (R/RB), `climb_rack` (T/d-pad down), `climb_rest` (V/d-pad up).

## How to extend it safely

1. Change only the folder that owns the behaviour. Cross-system changes go through the contract: additive only, and bump `ClimbV2.CONTRACT_VERSION` (currently 2).
2. A system changes state only through its own fields or a director intent (`commit`, `spend`, `take_fall`, `rest`, `eat`, `use_hand`, `return_hand`, `hang_at`, `count_aid`, `go`, `next_pitch`). Previews must stay pure.
3. Keep tuning numbers in the system's `*_tuning.gd`, not inline.
4. No wall-clock time in rules, and everything must run headless.
5. Add a route: edit its JSON in `data/climb/v2/routes/`, then run `tests/climb_v2_wall_test` (`WallCheck` proves every pitch is climbable, with a bot up every route).

## Known gotchas

- `var x := a if c else null` fails type inference in GDScript: type the variable.
- The director's `_close()` breaks session/system/phase reference cycles at the end of a climb: keep it.
- A climb shot needs a route with 2 or more pitches or the screen frees itself before the picture.
- Avoid two scripts that `const`-preload each other: it fails to parse. Load one lazily instead.
- No saving mid-climb: the climb is modal and the clock is paused.
- `climb_screen_test` (v1) can fail when another Godot process is running. The v2 tests are headless and fast.

## Tests that guard it

One per system plus integration: `climb_v2_test` (switch, registry, golden event order), `climb_v2_wall_test`, `climb_v2_body_test`, `climb_v2_effort_test`, `climb_v2_fear_test`, `climb_v2_rope_test`, `climb_v2_gear_test`, `climb_v2_falls_test`, `climb_v2_cruxes_test`, `climb_v2_art_test`, `climb_v2_look_test`, `climb_v2_controls_test`, and `climb_v2_integration_test` (all ten real systems together). Bots: `tests/climb_v2_bot.gd`, `climb_v2_body_bot.gd`. Pictures: `tools/shots/climb_v2_shot.tscn` (xvfb).

## Related

[CLIMBING.md](CLIMBING.md), [CLIMBING_MINIGAME.md](CLIMBING_MINIGAME.md), [TOOLS_AND_TESTS.md](TOOLS_AND_TESTS.md).
