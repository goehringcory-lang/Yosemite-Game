# Climbing v2 (switched off)

Climbing v2 is a full rebuild of climbing: per-action pace (the wall waits for you), an auto-picked next hand you aim at holds with a ghost-pose preview, one body button for the hips, pump and gas with food as fuel, rope pulled up an arm-length at a time to clip, cams offered and read by their lobes, nuts that need a constriction, soft real falls, cruxes as sequence puzzles, and a hi-res full-body climber with a living camera. No timing bars, no arrow minigames, no hand close-ups.

**Status:** **switched off.** It was the default from 2026-12-18 to 2026-12-22; then the project owner asked for the original climbing back, so every route, boulder problem and rescue climb plays on the screen described in [CLIMBING.md](CLIMBING.md). The code, data and tests stay here and keep working. With it on, `ClimbScreenV2` opens with a postcard route card (`show_bookends = true` from `ClimbStart`), closes top-outs with a summit vista, and teaches the verbs through the `climb_read` `Lessons` entry. Its two keys of its own (Swap hand, Shake out) show on the Controls page only while it is on (`Settings.page_bindings`).

## The switch

`ClimbV2.enabled_for(route_id)` (`scripts/climb/v2/climb_v2.gd`) is true when any of these says so:

- `ClimbV2.force = true/false` from code (tests use this; `null` means ask the others),
- environment `VALLEY_CLIMB_V2=1` (every route), `VALLEY_CLIMB_V2=0` (turn off), or `VALLEY_CLIMB_V2=swan_slab,nutcracker` (those routes),
- project setting `valley/climb_v2` (the same values; not set in `project.godot`, so v2 is off).

Boulder problems have no rope or gear: a fall lands on the crash pad (`boulder/boulder_ground.gd` draws it and the spotter), Space gets you up for another go with a little less in your arms, five tries end the session, and standing on top finishes it with no belay. A rescue call's climb (`ClimbStart.climb` with `top_out` false) is the same climb, but you stay at the foot to lower them.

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
- **New input actions** (rebindable, listed on the Controls page): `climb_swap` (Z/LB), `climb_rope` (R/RB), `climb_rack` (T/Back), `climb_rest` (V/Y). Phases write their hints with the default keys; the screen and the crux card pass them through `Settings.key_text`, so a rebound key shows.

## The camera

`LookCamera` (`look/look_camera.gd`, numbers in `look_tuning.gd`) has one place to look per phase and gets there on a critically damped spring, so a new target mid-glide never jerks it. `look.gd` feeds it; nothing else moves the world node.

- **Climbing:** close, with more rock above you than below, leaning toward the aimed hold. A good rest pulls back once to show the height.
- **Look up:** hold the camera key (F), or the right stick pressed in, to pull back and look up the pitch; the aim keys scan while it is held. It costs no time or pump.
- **Falls:** the view hangs back, chases the *drawn* climber (`ClimberMotion.hip`), and settles on you and the piece that held. `fall_catch_delay` must match the peel and freefall in `ClimberMotion.start_fall`.
- **Belay:** the anchor first, then back to show the pitch below you.
- **Cuts:** `LookDissolve` fades the last frame out over a new pitch and the summit.
- **Summit:** `ClimbSummitView` (`scripts/climb/art/climb_summit_view.gd`, shared with the climbing screen in play) shows the baked `topout_<route>` picture and stands you on rock from its distance channel. A route with no baked picture keeps the drawn silhouette.
- **Camera moves off** (`reduce_motion`): no pan, lean, pull-back, shake or settle. Looking by hand still works.
- **Phase order in a fall:** the session's pose is already the settled one when `phase_changed` says `fall`. Showing it before `show_fall` skips the drop, and never showing it sends the climber back up when the drop ends, so the screen shows it just after `show_fall`.

`tools/shots/climb_v2_camera_film.tscn` films each of these and writes the view frame by frame to a CSV.

## Playing a real route

What a climb adds around the systems (all in `ClimbDirector` unless noted):

- **The partner's loan** (`gear/partner_rack.gd`, `PartnerRack`): at the base the partner lends one each of the sizes the route's cracks take that you don't own (at most 5; `director.lent`). Only when the rack comes from the game, never a test's. Your own rack still decides how closely you can sew a pitch up.
- **Horns:** with nothing nearer to clip, the rope verb drops a sling over a horn in reach (`can_sling`, `sling_horn`; the chip reads "Sling horn"). The piece is kind `sling`.
- **Fear counts only what you could use:** a crack only where a cam or nut still on the harness sits well (`TradGear.rack_fits`), a bolt, pin or horn only while there's a draw or sling for it.
- **Ripped gear slides down the rope** and is back on the harness at once.
- **The partner** is the route's own (`ClimbProfiles` "belayer"): their name and face on the speech pill, their own words in `falls/partner_voices.gd` (shared lines fill in what they have none for; always one draw from the falls stream, so who belays never changes a climb), and a figure at the belay (`art/partner.gd`, a child of `ClimberArt`) that pays out rope, is lifted by a catch, climbs up to each belay and cheers at the top. Stills: `tools/shots/climb_v2_partner_shot.tscn`.
- **Music** (`scripts/world/climb_music.gd`, owned by `Sound`): four loops that play in step, each with a volume that follows `ClimbLookLive.climb_mood()` (exposure, fear, how near the end). Build them with `MUSIC_ONLY=music_climb`. A screen with no `climb_mood` (the old boulders, the ski runs) stays silent.
- **Back to rock:** after a fall into space the partner lowers you to the nearest hold, so there is always a move to make.
- **Wet rock by hold:** slopers, smears and poor feet get slick; jugs barely change (`FallsTuning.WET_KIND`).
- **Weather follows the hour** when the modifiers came from the game (`_refresh_weather`): rock dries, storms build.
- **Endings** (`V2Result.reason`): `top`, `retreat`, `spent` (out of gas on the rope with no food), `night` (the 2 AM curfew), `lightning` (a high-country storm, after a warning), `no_meal`. The partner says why and the result card repeats it.
- **Nights** (the `bivy` phase): at a belay whose plan marks a `bivy`, on a route with nights left, you eat the smallest real meal (30+ energy, a warming one first on a cold hanging night), sleep and wake at 6:30. `V2Result.nights` and `nights_spent` record it and `ClimbStart` turns each into a new day. No real meal ends the climb (`no_meal`), as in v1.
- **Nearly empty:** when gas drops to 12% of the cap the partner says so once (`_warn_if_empty`): eat if there is food, else hang and rest or go down. It can come again after a refill past 35%.
- **Feet that read as climbing** (`ClimbBody._feet_tangle`, `BodyTuning.FEET_*`): the second foot never joins the first up at the hips unless they are a stem's width apart, and the feet never cross past each other; it takes its next best hold or smears. Heel hooks, toe hooks, roof holds and walls of 30 degrees or more are exempt. `ClimberPainter.tucked` paints an arm whose hand is in front of the chest or face under the torso (we look from behind).
- **The screen** (`screen/climb_screen_v2.gd`): a pitch card at the base of each pitch (name, beta, what the partner lent), a night card, and a result card with the medal, the reason a climb ended, and "First send!", "New medal!", "New best time!", "Fewest falls yet!" against the record as it stood (`record_calls`, the calls v1 makes).

## What is drawn over the climb

Every overlay takes its colours, text sizes and boxes from `ClimbInk` (`scripts/climb/v2/screen/climb_ink.gd`): cream cards with dark ink, as in the menus. Where things go, so the middle of the wall stays clear:

- **Top left:** route, pitch, time and a bar for how far up the pitch you are. A crux's name goes under it.
- **Bottom left:** `ClimbVitals`, pump and energy, each with a word as well as a colour. Stripes show what the aimed move would add to the pump. The partner's words sit above it.
- **Bottom right:** the rope card (how far you'd fall now, and onto what), with the actions you can take now above it. One is lit when it would help.
- **Bottom middle:** the keys, in the player's own bindings or gamepad buttons.

A hold's ring says the same with its shape as with its colour, so colour is never the only sign: whole and white is solid, four parts and amber is strained or insecure, eight parts and orange is breaking, crossed and red won't go. `tools/shots/climb_v2_hud_shot.tscn` saves the HUD's slow-to-reach states (`HUD_ROUTE`, `HUD_HOUR`, `HUD_PAD`, `VALLEY_TEXT_SIZE`).

## How to extend it safely

1. Change only the folder that owns the behaviour. Cross-system changes go through the contract: additive only, and bump `ClimbV2.CONTRACT_VERSION` (currently 3: the `bivy` phase, `night_spent`, `ClimbSession.start_minutes`, `V2Result.reason` and `nights`, `director.lent`).
2. A system changes state only through its own fields or a director intent (`commit`, `spend`, `take_fall`, `rest`, `eat`, `use_hand`, `return_hand`, `hang_at`, `count_aid`, `go`, `next_pitch`). Previews must stay pure.
3. Keep tuning numbers in the system's `*_tuning.gd`, not inline.
4. No wall-clock time in rules, and everything must run headless.
5. Add a route: edit its JSON in `data/climb/v2/routes/`, then run `tests/climb_v2_wall_test` (`WallCheck` proves every pitch is climbable, with a bot up every route).

## What is left to check by hand

With the updated balance (`FallsTuning.PUMP_GAIN` 1.6, `WET` 0.10, `WET_FEET` 0.10; `EffortTuning.WET_MULT` 0.25, `ACTIONS.fall` `[0.025, 0.008, 2]`, `DEEP_SHARE` 0.22, `LOW_GAS_REST` 0.75, `LOW_GAS_FLOOR` 0.08), every roped route tops out in `climb_v2_routes_test` and `climb_v2_big_routes_test` (12 of 13 on try 1, `steck_salathe` on try 3), and `SWEEP_WET=0.55` topped out 6 of 6 tested routes (`cathedral_peak`, `firefall_slab`, `glacier_point_apron`, `higher_cathedral_spire`, `nutcracker`, `swan_slab`). `ClimbScreenV2` now includes the pre-climb route card, summit vista, and `climb_v2` `Lessons` entry, and its four actions are on the Controls page.

- **Sound, feel and gamepad play** still benefit from a human playtest pass (a bot does not hear or feel anything).
- **Retreating voluntarily** and **damp rock on the steepest walls** (Astroman, Separate Reality, Steck-Salathé) can continue to be tuned from real player sessions.

## Known gotchas

- `var x := a if c else null` fails type inference in GDScript: type the variable.
- The director's `_close()` breaks session/system/phase reference cycles at the end of a climb: keep it.
- A climb shot needs a route with 2 or more pitches or the screen frees itself before the picture.
- Avoid two scripts that `const`-preload each other: it fails to parse. Load one lazily instead.
- No saving mid-climb: the climb is modal and the clock is paused.
- `climb_screen_test` (v1) can fail when another Godot process is running. The v2 tests are headless and fast.

## Tests that guard it

One per system plus integration: `climb_v2_test` (switch, registry, golden event order), `climb_v2_wall_test`, `climb_v2_body_test`, `climb_v2_effort_test`, `climb_v2_fear_test`, `climb_v2_rope_test`, `climb_v2_gear_test`, `climb_v2_falls_test`, `climb_v2_cruxes_test`, `climb_v2_art_test`, `climb_v2_look_test`, `climb_v2_controls_test`, `climb_v2_character_test` (each route's own rock: friction, loose holds, snow bridges, the hollow flake), and `climb_v2_integration_test` (all ten real systems together). On the game's own kit: `climb_v2_routes_test` and `climb_v2_big_routes_test` (the careful bot leads every roped route; the loan, ripped gear, back to rock, nights) `climb_v2_pose_test` (no tangled feet on real routes, the tucked arm, the nearly-empty warning) `climb_v2_partner_test` (each route's partner, their lines and figure, and the music's layers) `climb_v2_hud_test` (inks read on the paper, hints become key buttons, nothing on the HUD overlaps at any Text size) and `climb_v2_polish_test` (hints in the player's keys, the result card's record calls, the ghost and fall tag put away, the game font on the cards, the partner's words, and `ClimbStart`'s handoff of a v2 send: record, medal, a night as a new day, arrival at the top). Bots: `tests/climb_v2_bot.gd`, `climb_v2_body_bot.gd`, `climb_v2_leader_bot.gd` (the careful one; `kit_up` packs what the game makes you bring). Tools: `tools/climb/v2_sweep.tscn` (headless: every route, how each run went; `SWEEP_ROUTES`, `SWEEP_SEEDS`, `SWEEP_WET`, `SWEEP_EASY`, `SWEEP_TRACE`), `tools/climb/v2_pose_audit.tscn` (headless: counts tangled feet and folded arms on every route; `AUDIT_ROUTES`, `AUDIT_STEPS`, `AUDIT_PRINT`), `tools/shots/climb_v2_play.tscn` (xvfb: plays a route on the real screen and saves a still of each kind of moment, or films it), `tools/shots/climb_v2_shot.tscn`.

## Related

[CLIMBING.md](CLIMBING.md), [CLIMBING_MINIGAME.md](CLIMBING_MINIGAME.md), [TOOLS_AND_TESTS.md](TOOLS_AND_TESTS.md).
