# Climbing v2 (built, switched off)

Climbing v2 is a full rebuild of climbing: per-action pace (the wall waits for you), an auto-picked next hand you aim at holds with a ghost-pose preview, one body button for the hips, pump and gas with food as fuel, rope pulled up an arm-length at a time to clip, cams offered and read by their lobes, nuts that need a constriction, soft real falls, cruxes as sequence puzzles, and a hi-res full-body climber with a living camera. No timing bars, no arrow minigames, no hand close-ups.

**Status:** built and tested, but **off by default**. Players still get the screen described in [CLIMBING.md](CLIMBING.md). The project owner chose (2026-12-01) to polish v1 first, so do not assume v2 is what players see. `ClimbStart` already hands v2 results to `Achievements`, `Perks` and `QuestLog` the same way v1 does, so the switch is a flip, not a port.

Two playtest passes (2026-12-16 and 12-17) played the real routes on the kit the game gives you rather than the system tests' assists and double rack. They added the partner's loan, slung horns, nights, endings and the cards below. Read "What is not ready" before switching it on.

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
- **Director** (`core/climb_director.gd`): the move pipeline is `body.preview -> cruxes.constrain -> effort.price -> falls.risk` (pure, no random draws), then `commit`. Phases are `read, climb, clip, place, fall, special, belay, bivy, result`. Random numbers only come from `session.rng_for(<system id>)`, so the same seed climbs the same way.
- **Screen:** `scenes/climb/climb_screen_v2.tscn`, `screen/climb_screen_v2.gd`.
- **Units:** metres, y up from the lower belay, `ClimbV2.PX_PER_M` = 60. Crack widths are floats on the Camalot scale.
- **Data:** every route's pitches are in `data/climb/v2/routes/<id>.json` (the old `ClimbProfiles` converted by `tools/climb_v2/convert_routes.tscn`; `tools/climb_v2/topo.py` draws a topo). `data/climb/v2/fixture_pitch.json` is the frozen test fixture: never edit it.
- **New input actions** (rebindable): `climb_swap` (Z/LB), `climb_rope` (R/RB), `climb_rack` (T/d-pad down), `climb_rest` (V/d-pad up). Phases write their hints with the default keys; the screen and the crux card pass them through `Settings.key_text`, so a rebound key shows.

## Playing a real route

What a climb adds around the systems (all in `ClimbDirector` unless noted):

- **The partner's loan** (`gear/partner_rack.gd`, `PartnerRack`): at the base the partner lends one each of the sizes the route's cracks take that you don't own (at most 5; `director.lent`). Only when the rack comes from the game, never a test's. Your own rack still decides how closely you can sew a pitch up.
- **Horns:** with nothing nearer to clip, the rope verb drops a sling over a horn in reach (`can_sling`, `sling_horn`; the chip reads "Sling horn"). The piece is kind `sling`.
- **Fear counts only what you could use:** a crack only where a cam or nut still on the harness sits well (`TradGear.rack_fits`), a bolt, pin or horn only while there's a draw or sling for it.
- **Ripped gear slides down the rope** and is back on the harness at once.
- **Back to rock:** after a fall into space the partner lowers you to the nearest hold, so there is always a move to make.
- **Wet rock by hold:** slopers, smears and poor feet get slick; jugs barely change (`FallsTuning.WET_KIND`).
- **Weather follows the hour** when the modifiers came from the game (`_refresh_weather`): rock dries, storms build.
- **Endings** (`V2Result.reason`): `top`, `retreat`, `spent` (out of gas on the rope with no food), `night` (the 2 AM curfew), `lightning` (a high-country storm, after a warning), `no_meal`. The partner says why and the result card repeats it.
- **Nights** (the `bivy` phase): at a belay whose plan marks a `bivy`, on a route with nights left, you eat the smallest real meal (30+ energy, a warming one first on a cold hanging night), sleep and wake at 6:30. `V2Result.nights` and `nights_spent` record it and `ClimbStart` turns each into a new day. No real meal ends the climb (`no_meal`), as in v1.
- **The screen** (`screen/climb_screen_v2.gd`): a pitch card at the base of each pitch (name, beta, what the partner lent), a night card, and a result card with the medal, the reason a climb ended, and "First send!", "New medal!", "New best time!", "Fewest falls yet!" against the record as it stood (`record_calls`, the calls v1 makes).

## How to extend it safely

1. Change only the folder that owns the behaviour. Cross-system changes go through the contract: additive only, and bump `ClimbV2.CONTRACT_VERSION` (currently 3: the `bivy` phase, `night_spent`, `ClimbSession.start_minutes`, `V2Result.reason` and `nights`, `director.lent`).
2. A system changes state only through its own fields or a director intent (`commit`, `spend`, `take_fall`, `rest`, `eat`, `use_hand`, `return_hand`, `hang_at`, `count_aid`, `go`, `next_pitch`). Previews must stay pure.
3. Keep tuning numbers in the system's `*_tuning.gd`, not inline.
4. No wall-clock time in rules, and everything must run headless.
5. Add a route: edit its JSON in `data/climb/v2/routes/`, then run `tests/climb_v2_wall_test` (`WallCheck` proves every pitch is climbable, with a bot up every route).

## What is not ready

Measured 2026-12-17 with `tools/climb/v2_sweep.tscn` (the careful bot, required gear plus the loan, recommended food, a dry still day, no assists, two seeds a route): **18 of 26 runs topped out.** Swan Slab, Firefall Slab, Nutcracker, Cathedral Peak, Snake Dike, Royal Arches, Lyell Glacier and the Nose went both times. Astroman, Steck-Salathe and Higher Cathedral Spire failed both; the Apron and Separate Reality failed one of two. A failed run is a spiral: a crux costs a dozen falls, the food runs out, and the bot falls until the 2 AM curfew (it never chooses to retreat). `climb_v2_routes_test` passes because it uses one seed, and the assists on Astroman.

- **Balance on the harder routes** is not settled: one seed in three does not go for a bot that plays carefully. A person may do better or worse; nobody has played it by hand. With the assists on (`SWEEP_EASY=1`) all five of those routes top out with 0 to 2 falls, so the rock goes; it is the unassisted numbers that are tight.
- **Damp rock is brutal.** With the rock damp all day (`SWEEP_WET=0.55`, the morning after rain; in the game it dries as the day goes on) 4 of 13 routes topped out: Swan Slab, Firefall Slab, Nutcracker and the Lyell Glacier. Every route that leans on small holds or smears spiralled.
- **The bot can't always tell you which.** On a damp Cathedral Peak it stopped in the clip phase with no sling left for a carabiner out of reach (a player presses Esc and climbs higher; the hint now says so).
- **No route card or summit view.** v1 opens with the route card (gear, food, weather, your record) and ends on the summit vista. v2 goes from the sign's dialogue to pitch 1, and from the last anchor to the result card.
- **No first-time lesson and no Controls page entries** for the new verbs; the footer hint is the only teaching.
- **Sound, feel and gamepad play are unchecked.** A bot does not hear or feel anything.

## Known gotchas

- `var x := a if c else null` fails type inference in GDScript: type the variable.
- The director's `_close()` breaks session/system/phase reference cycles at the end of a climb: keep it.
- A climb shot needs a route with 2 or more pitches or the screen frees itself before the picture.
- Avoid two scripts that `const`-preload each other: it fails to parse. Load one lazily instead.
- No saving mid-climb: the climb is modal and the clock is paused.
- `climb_screen_test` (v1) can fail when another Godot process is running. The v2 tests are headless and fast.

## Tests that guard it

One per system plus integration: `climb_v2_test` (switch, registry, golden event order), `climb_v2_wall_test`, `climb_v2_body_test`, `climb_v2_effort_test`, `climb_v2_fear_test`, `climb_v2_rope_test`, `climb_v2_gear_test`, `climb_v2_falls_test`, `climb_v2_cruxes_test`, `climb_v2_art_test`, `climb_v2_look_test`, `climb_v2_controls_test`, and `climb_v2_integration_test` (all ten real systems together). On the game's own kit: `climb_v2_routes_test` and `climb_v2_big_routes_test` (the careful bot leads every roped route; the loan, ripped gear, back to rock, nights) and `climb_v2_polish_test` (hints in the player's keys, the result card's record calls, the ghost and fall tag put away, the game font on the cards, the partner's words, and `ClimbStart`'s handoff of a v2 send: record, medal, a night as a new day, arrival at the top). Bots: `tests/climb_v2_bot.gd`, `climb_v2_body_bot.gd`, `climb_v2_leader_bot.gd` (the careful one; `kit_up` packs what the game makes you bring). Tools: `tools/climb/v2_sweep.tscn` (headless: every route, how each run went; `SWEEP_ROUTES`, `SWEEP_SEEDS`, `SWEEP_WET`, `SWEEP_EASY`, `SWEEP_TRACE`), `tools/shots/climb_v2_play.tscn` (xvfb: plays a route on the real screen and saves a still of each kind of moment, or films it), `tools/shots/climb_v2_shot.tscn`.

## Related

[CLIMBING.md](CLIMBING.md), [CLIMBING_MINIGAME.md](CLIMBING_MINIGAME.md), [TOOLS_AND_TESTS.md](TOOLS_AND_TESTS.md).
