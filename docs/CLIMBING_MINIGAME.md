# Climbing minigame

Status: shipped. Every route in the guidebook has its own climb, set in the real place, and the gear you earn in the story changes how you climb. The browser study in [climbing-prototype.html](climbing-prototype.html) is kept as the original interaction sketch; the Godot screen is the real thing.

## Experience

A climb is a short sequence of decisions: read the wall, choose a line, decide where to shake out and where to protect, then reach the ledge with enough stamina for the next pitch. On the harder routes the cheapest hold in reach is often the wrong one: a string of crimps pumps you until every move costs double, and gear placed off a crimp costs five times what it does from a jug. Nothing is timed against you, apart from short, forgiving skill checks: four quick ones at cruxes, and four longer ones with rules of their own (the King Swing, a layback, nailing a piton on an aid move, hauling the bag on a big wall). The satisfaction is in feeling a new piece of gear change the line: cams open up a crack, quickdraws clip the old pitons on the Spire, a belay device softens a fall, ascenders jug the Nose's fixed lines, aiders get you past the Great Roof, and an ice axe stops a slide on the glacier.

## Play loop

1. **Route card.** A postcard of the view, the pitches (a `*` for each crux point), the gear you need and have, the food you carry and what's worth bringing, night meals for routes with nights, and the day's weather on the wall (wet rock until when, wind, heat, the storm and the lightning). `E` or `Space` starts, `Esc` backs out without spending time. A day climb that would still be going at 2 AM can't be started, and the card says so.
2. **Pitch banner.** Each pitch announces its name and a line of beta ("Chalk up before the bulge").
3. **Read.** Every hold is a jug (drawn big), an edge, or a crimp (small). Rings mark the holds within reach with what each move costs now (shoes, chalk, pump, chimney rhythm, weather and slush included). Jugs, crimps, rests and cruxes are labelled.
4. **Move.** Up, up-left, up-right. A move costs stamina and six game minutes. Run out and you fall. Each move is a reach (see "Reach and grab" below): hold the arrow, let go to grab.
5. **Pump.** Crimps (+3), edges on pitches above grade 2 (+1) and cruxes (+1) pump your forearms; a jug takes 1 off. Each point of pump (0 to 6, the meter beside the stamina bar) adds 1 to every move and takes 0.02 off the crux meter's green. `E` on a jug (or a stance) shakes out: pump -5, 3 minutes, once a hold. A stance, a belay, a fall and a perfect crux all ease it.
6. **Protect.** `Space` clips a bolt (or an old piton) with a quickdraw, or places a cam in a crack. It costs 1 stamina from a jug or a stance, 2 from an edge, and 5 (and a point of pump) off a crimp. The hold beside every bolt and piton is never a crimp. The rope runs through every piece; runouts of four moves or more end the climb safely. Every pitch's guaranteed line has a crack or a fixed piece at least every three moves, so there's always a safe way up.
7. **Crux.** A hard move asks for a short skill check. Perfect gives stamina back and takes 2 off the pump. Miss it and you're spent: it costs stamina, and you eat from the pack (`E`) before you can try again. With nothing to eat (or only the meals the nights need) you fall.
8. **Belay.** At a ledge you recover 10 stamina (16 with a belay device), can eat (`E`, not at full stamina, smaller foods first, never the real meals a night still needs), and the next pitch starts. Rope and gear are recovered by your partner.
9. **Nights.** On a wall, a night needs a real meal (30+ energy; the smallest is eaten); the night scene plays, and you wake rested at 6:30 the next morning. Each night is a new day on the calendar (fresh food keeps spoiling), and a night falls where the route's profile says (`bivy`), not at a fixed time.
10. **Top out or retreat.** The result card shows time, falls, style (onsight, hard-won, aided), how the cruxes went and a fact about the route. Retreating keeps your gear; the tick only comes with the top. The caller records the tick once and applies the elapsed time once.

## Reach and grab

Moves used to be a press of an arrow. Now each move is a small physical act, built on what the most popular climbing games share (research in PR "Make climbing a real skill game"): hold-to-grip commitment (The Climb, Jusant), a hand per side and an alternating rhythm (Jusant, New Heights), hold quality that changes how a grab feels (New Heights, The Climb), and tremble as the pump cue (Cairn).

- **Reach.** Hold Left, Up or Right: Left reaches with the left hand, Right with the right, Up brings the low hand up to match. A ring closes on the hold as the hand goes (`ClimbReach`, drawn by `ClimbHud.reach`). Let go as it meets the hold.
- **Technique.** `ClimbState.technique_at(r, c)` names the hand the hold asks for. A **jug** takes a tap. An **edge** wants a little care. A **crimp** is tight and quick. A **hand jam** (a crack hold on a crack, flake, chimney or roof pitch) has a sweet spot where the hand sets. A **sloper** (an edge on a slab or dike) only takes a late, deliberate hand. Ledges and kicked steps on snow aren't reached for. An art "shape" tag on a hold refines it (`*_jam` is a jam, `palm` a sloper).
- **Grab.** In the sweet spot it's *precise*: the move costs 1 less (never under 1), and a precise jam is a rest (a point of pump off). In the pale band it's *good*: the old cost. Early or late it's *sloppy*: 1 more and a point of pump, and the move still happens. Hang on far past the hold and the hand slaps on by itself.
- **Sequence.** Alternating hands is *clean*: the bands are 15 % wider. The same hand twice is a *bump*: 20 % narrower, the hand shakes, and the preview draws that hold's ring broken. Pump narrows the bands 4 % a point and shakes the ring.
- **On the wall.** A crux is played with the climber's own body, not on a card: your hand feels along the rock for the hold (your foot for the dish, on a slab), jams go up a crack one print at a time, a swing is drawn on the wall you're swinging across (`ClimbCruxStage`). Placing gear, nailing and hauling keep their cards.
- **Throws.** Hold `Shift` and an arrow to crouch for the good hold two rows up, and let go in the green to leap. It skips a row and costs 2 more stamina and a point of pump. Miss and your feet come off (`ThrowCheck`).
- **Hang on.** The first time you come off on a pitch, one hand stays on. Press the three arrows shown (two feet, then the hand) before it opens and you're back on with 16 stamina (`SaveCheck`). It isn't a fall, so a Silver or Gold medal is still on.
- **The wall is alive.** Once or twice a pitch something happens (`WallMoments`): stones fall down your column, a gust pulls at you, swifts pour out of a crack, a treefrog or a fence lizard sits on a hold you wanted. Cracked holds that dribble grit come off if you stay on them. Hold `Down` to tuck in from stones and wind. Moving a column over from the stones takes a point off the pump, and so does leaving an animal its hold.
- **Flow.** Clean moves in a row (not sloppy, not a bump) count up (`ClimbMinigame.move_flow`). Every 5 eases a point of pump with a chime, and from 5 on the next crux's green is 0.02 wider (`ClimbState.flow_window`). A sloppy grab, a bump or a fall ends it.
- **Teaching.** The first-minute hint says "Hold to reach, let go to grab". The first sloppy grab of a climb says why: too early, too late, or the same hand twice.
- **Assists.** *Climbing moves* (Settings): Reach, Tap twice (tap to reach, tap again to grab) or Simple (an arrow moves straight onto the hold, every grab good). Activity timing widens the bands (`Settings.room`) and slows the hand (`Settings.pace`).
- **Result card.** "Moves: 18 precise, 4 sloppy of 40, 9 clean in a row". Medals are unchanged.
- **Economy.** Bots and tests grab "good", so their numbers are as before. `test_reach_grabs` plays every route with a fair player (a fifth precise, a fifth sloppy), who tops out about as often as the planning bot, and an all-sloppy one, who still tops the beginner routes. `CLIMB_STATS=1` prints both.
- **For the poses.** `ClimbMinigame.reach_hand()`, `reach_progress()` and `last_grab` say which hand is out, how far, and how the last grab landed.
- Shot: `SHOT_SPECIAL=reach SHOT_TECHNIQUE=crimp SHOT_REACH=0.9` in tools/shots/climb_shot.gd.

## Medals, records and flow

- **Medals.** Each route keeps the best medal you've earned on it (`Achievements.sends[id].medal`, `Achievements.medal_for(state)`): Bronze for any send, Silver for no falls and no aid, Gold for that and no missed crux (a boulder problem: a flash with every crux perfect). Jugging fixed lines (`jug_moves`) doesn't count against a medal. A worse send never takes one away; saves from before medals load as Bronze.
- **Records.** The route card shows your medal, sends, best wall time and the next medal's ask, once you've sent the route. The result card adds the medal and calls out "First send!", "New medal!", "New best time!" and "Fewest falls yet!", comparing against the record as it stood when the climb began (`ClimbMinigame._record_before`). Wall time is game minutes, so it rewards fewer rests and fiddles, not hurrying.
- **Crux feedback.** The result stamps over the climber and pops in. Perfect: a 0.08 s hit-stop, sparks, the chime. Good: a softer, lower chime. A miss: a scrape, a jolt, grit, and the stamp shakes.
- **Flow.** `ClimbMinigame.flow` counts perfect cruxes in a row (a good, a miss or a fall ends it); each rings a little higher, the stamp shows "Flow xN" from 2, the belayer has a `flow` line at 3, and the result card gives `best_flow`. It is all on the screen; the rules in `ClimbState` don't change, so the bots' tuning is the same.

## Reading the wall

The line up every pitch shows on the wall, so you read the rock rather than a list of numbers (`scripts/climb/art/climb_topo.gd`, from the pitch's guaranteed line, `ClimbState.line`):

- **The topo sketch.** As a pitch starts, a guidebook topo draws itself up the wall in chalky ink: a wobbly dashed line from you to the anchor, an X and the topo's name at each crux point, and the belay's (or the summit's) ring. It fades after a few seconds. On the first pitch of a route the view also looks up the line on its own (`SCOUT_TIMES`), and climbing on stops it.
- **Hold Down to read the line.** Anywhere on a pitch, holding Down eases the view up to the anchor with the sketch on; let go and it comes back to you. The hint bar offers it for the first seconds of each pitch.
- **Chalk.** The next four holds of the line carry chalk, fading with distance, as on a popular route. Valley routes are well chalked, high-country routes hardly, snow not at all, and a boulder problem is caked on every hold (`ClimbTopo.chalkiness`; a profile's `chalk` overrides it). A crux hold is left bare. The line is the guaranteed way, not the only one: every other hold still works.

## Height and the top

- **Exposure.** `ClimbMinigame.exposure()` runs from 0 on the ground to 1 at 1,500 ft (`EXPOSED_FT`). The wind rises with it and the valley's birds and crickets fall away below you (`Sound.bed_targets`), and high up the air moving up the face carries specks of dust and seed past you.
- **Height marks.** At a belay, the altimeter calls out each 500 ft passed ("1,000 ft up").
- **The rope** bounces as it catches a fall and settles (`_twang`).
- **Topping out.** After the cheer, the wall drops away and the view opens from the real top (`ClimbSummitView`, the baked `topout_<route>` picture): on you and your partner first, arms up on its rock, then up and across to the country, under "You topped out", the route and its height (and nights on the wall). It finds rock for you to stand on near the best framing of the route's landmark; where there is none, the shot starts on you and leaves you for the view. With **Camera moves** off it opens on the finished framing. Any key brings the result card once the view has opened (`SUMMIT_SKIP`); it comes up on its own after `SUMMIT_HOLD`. A boulder problem goes straight to its result card.
- **The route card** joins its pitch list with a topo spine, bottom to top.

Shots: `SHOT_SPECIAL=read`, `chalk` and `summit` in `tools/shots/climb_shot.gd`.

## Gear and what it does

| Gear | When you get it | In the climb |
|---|---|---|
| Climbing shoes | Marty's kit | -1 stamina on every move (not on ice); wider crux windows |
| Chalk bag | Marty's kit | Once a pitch: next 2 moves -3; wider crux windows while chalked |
| Harness, rope | Marty's kit; Leonard | Lead climbing; top-rope practice on Swan Slab |
| Quickdraws | Marty's kit, then Eichorn, Robbins... | Clip bolts, and fixed pitons on cam routes |
| Cams, nuts | Leonard onward; booty on the wall | Place in cracks of their width: pick the size, then seat it while your grip lasts (PlaceCheck). Solid, good and over-cammed pieces hold; a marginal one rips out of a fall from more than a move above it. The rack refills each pitch. See README, "Placing gear" |
| Belay device | Robbins (Nutcracker) | Soft catches (+10 stamina after a fall), restful belays (+6), rappel retreat |
| Aiders | Harding | Pull through a hard move on a wall pitch (costs the free ascent). On the screen you nail a piton first (see below): a perfect pin takes 8 minutes, a seated one 12, an over-driven one 16, and one that pops costs 3 stamina and 6 minutes and you try again. Each pin takes a piece off the rack, as a cam did |
| Ascenders | Johnson (Astroman) | Jug fixed ropes: 3 stamina, 8 minutes, you can't fall |
| Haul bag, portaledge | Harding, Johnson | The bag swings below you, and at every belay but the top you haul it (see below): 6 minutes clean, 10 fair, 15 and 4 stamina sloppy. A hanging night in a portaledge is a full night |
| Ice axe, crampons | Muir | Snow and ice moves cost less; the axe stops a slide (self-arrest) |

## Pitch styles

| Style | Rules | Where |
|---|---|---|
| slab | Friction; bolts every 2 moves on bolted routes | Firefall Slab, Swan Slab, the Apron's friction |
| crack, flake | Cracks take cams; flakes are long cracks | The Grack, Nutcracker, Spire, Astroman, Nose |
| chimney | A narrow slot: alternate sides (-1 stamina) or lose the rhythm (+2); big back-and-foot cracks | Steck-Salathé, Harding Slot, Rotten Chimney |
| roof | The picture runs sideways under a ceiling, cams all along the crack, the lip is the crux | Separate Reality, the Great Roof |
| dike | Stay on the dike (cheap); off it it's blank; bolts are 3 moves apart | Snake Dike |
| knobs | Big holds everywhere, a few cracks | Cathedral Peak |
| snow, ice | Kicked steps and chipped holds; crevasses with snow bridges; slush after noon (it doesn't stack with the afternoon storm); no chalk; a fall slides 2 to 3 moves | Lyell Glacier |

## Weather on the wall

`WallWeather.today(route_id)` turns the day's weather (`Weather.today()`, and yesterday's from `Weather.on_day`) into one Dictionary of conditions, which the screen gives `ClimbState.conditions`. Tests and bots climb in `WallWeather.CALM` (dry, still, the old 2:30 PM storm on high-country routes, no lightning), so the tuning above doesn't move with the calendar.

| Weather | When | In the climb |
|---|---|---|
| Rain | A rainy day (or snow, melting down the face) | Rain all day: the storm's +1 a move (`STORM_PENALTY`), and wet rock |
| Wet rock | Rain, a storm, or the morning after rain until the face has had 2.5 hours of sun (`sun` in the profile; a face that never sees it is dry at 3 PM; between 9:30 AM and 4 PM) | Crux green 0.04 narrower (`WET_WINDOW`); slab, dike and knob moves +1 (`WET_FRICTION`, not on top of the storm's); the wall drawn dark with water streaks, and drips |
| Wind | 30 % of spring and fall days, 15 % in summer, 45 % in winter | From pitch 3 of routes with 4 or more pitches, and on every high-country pitch: crux green 0.03 narrower (`WIND_WINDOW`), the marker gusts (same speed on average), the climber and rope sway |
| Heat | Summer, noon to 4 PM, while the face is in the sun | +1 a move (`HEAT_PENALTY`); a warm glare and heat rising off the rock |
| High-country storm | 75 % of summer afternoons, 35 % in spring, 25 % in fall, at 1:30 to 3:30 PM on the half hour | From the storm hour: rain, +1 a move, wet rock, thunder and a warning. An hour later (`LIGHTNING_AFTER`) the lightning sends you down: the climb ends as a retreat, wherever you are |

The route card lists the forecast (`WallWeather.forecast`) beside the pitches, the sign at the foot of a route adds it to the line it reads out, and the guidebook's tick list opens with the day's conditions in the Valley and the high country.

## The 32px finish

Everything on the climbing screen is painted one pixel to one pixel of the 960 x 540 view, the grain of the world outside (`docs/ART32.md`). Layout stays on the 480 x 270 menu grid: a full-size picture becomes a texture that reports half its size (`MiniArt.texture`), and half a unit (`MiniArt.PX`) is one screen pixel.

- **The wall:** `ClimbWall` paints each pitch (and `paint_roof` the roofs) in tone numbers, a byte a pixel, and turns them into colours at the end. The tones are the granite's own ramp (`ClimbRock.colors(...).ramp`, `RAMP_STEPS` of them), plus the same ramp stained peach, plus lichen, moss, chalk and bolts. The rock itself is modelled and lit in Blender for every pitch and kept as tone pictures (`assets/climb/blender/`, see `tools/blender/README.md`); a pitch without one falls back to the painted faces in `FACES`. A new mark on the rock is a `shift` (so many tones lighter or darker) or a `put`.
- **The view:** the real country beside each climb, painted by `python3 tools/vistas/bake.py wall` from the terrain (`assets/vistas/wall_<route>/`) and lit live for the hour, the season and the weather. `WALLS` in `bake.py` says where each is seen from, which way it looks (`to`, the bearing at column 710 of the screen) and where the level line stands on the screen at the foot and at the top (`level`; move it down to see more of what towers over you). `_update_country` looks out from as high as you are: `VistaPicture.set_lower` drops the eye below the height the picture was painted from, and the shader finds what is in sight from there (`row_seen`), so near walls sink faster than far ones. That search is slow work, so the view draws in its own 960 x 540 viewport, 15 times a second at rest and with every frame that moves it. `ClimbVista` paints the park's own trees round the foot of the climb in front of it, and the whole view for a route that has no picture.
- **A night on the wall** (`ClimbNight`) hangs on the pitch you stopped at, over the real view under the moon. The campfires burn on the real Valley floor (`VistaPicture.lights_on`).
- **The ground and the top:** `ClimbGround` stands the park's sprites (trees, plants, tents, boulders, tourists on Glacier Point) at the foot of each route and on its summit. `GROUNDS` and `TOPS` list them, "name x y".
- **People and gear:** `ClimberHD`, `ClimbPartner` and `ClimbGearArt`, in the colours of the people outside (`PersonPass.RAMPS`).
- **Panels and gauges:** `ClimbUI` and `ClimbHud`, on `MiniArt`'s cream paper and oak (`UiInk` for words on paper, `ClimbUI.CREAM` for words over the rock).

On High graphics the sun moves the stone up and down its ramp (`lit_luma.gdshader`) and the headlamp lights it after dark. `tools/shots/climb_wall_sheet.tscn` saves walls by themselves (`SCENES=1` with the ground and top).

## Boulder problems

`RouteData.boulder` makes a route a boulder problem. Midnight Lightning (V8, Columbia Boulder, Camp 4) is the only one so far.

- **No rope.** There are no cams or quickdraws and nothing to protect with. The spotter (Chongo) stands under you with their hands up, over two crash pads.
- **Real holds.** The pitch spec's `problem` lists every row's holds (grip and cost) lowest first, so the wall is the same every visit. `crux_points` names each hard move with its own kind, extra cost, narrower green (`narrow`) and mash taps (`need`). Midnight Lightning goes polished start, sidepull, **the lightning bolt** (timing), the ledge (the one jug, so shake out here), **the swing** to a fingertip hold (timing, 0.03 narrower), a move to the lip, and **the mantel** (mash, 13 taps).
- **Falls.** Miss a crux and you come off, with no eating to try again. Running out of stamina does the same. You land on the pad and start again from the ground, `BOULDER_FATIGUE` (8) short of full for each fall so far, and 6 more after a fall off the top two moves. After `BOULDER_TRIES` (5) tries the session is over. You can eat on the pad, and chalk up there once a try.
- **Tuning.** A careful climber who shakes out on the ledge reaches the top with 7 stamina to spare (perfect cruxes give some back). The greedy bot takes the cheap jug out right, never shakes out and comes off the mantel every try. `test_boulder` checks both, along with the rules above.
- **Style.** *Flash* on the first try, otherwise *Sent on try N*.

## Crux checks

| Kind | How | Where |
|---|---|---|
| timing | A marker sweeps a bar; `Space` in the green (center is perfect). The green is wider with shoes, chalk, and on a top rope | Firefall Slab's bulge, Swan Slab's polished wave, Separate Reality's lip, Astroman's Boulder Problem... |
| mash | Tap Up quickly | Nutcracker's mantel |
| rhythm | Alternate Left and Right to the beat | The Narrows, Harding Slot, the King Swing, the Pendulum |
| dyno | Hold `Space` (or Up) to sink onto the move; a fill rises (0.7 of the timing marker's speed) and only goes up. Let go in the green (center is perfect); hold to the end and you peel off. You have the mash check's time to start | Astroman's chicken wing dyno, in the flare below the Harding Slot |
| swing | Lowered out on the rope, you're a pendulum. Hold Left or Right to run: with the swing it grows, against it it brakes. `Space` (or `E`, or Up) grabs the crack off to the right: in the green it holds, at the top of the swing dead on it's perfect. Grab too soon and you miss; keep running and you slam into the corner past the crack. A dot on the arc shows how far the swing will carry you | The King Swing on the Nose, the Pendulum on Royal Arches |
| layback | Hold `Space` (or `E`) to pull on the flake; the tension rises while you hold and falls when you let go. Tap Up to step your feet: a step holds with the tension in the green and eases it a little, and the green creeps up as the flake steepens. Step with too little and you barn-door off; hold it above the green and a strain bar fills until you pump off. Six steps; get there with little strain for a perfect | Every crux point on a flake pitch (the Nose's Texas and Boot Flakes and Pancake Flake), Nutcracker's Hand-Crack Corner, Astroman's Enduro Corner |

**Two more that aren't cruxes.** They're played the same way on the screen, but don't count as cruxes on the result card or for Steady Breath:

| Check | How | When |
|---|---|---|
| Nail a pin | The hammer swings on the top bar; `Space` strikes, harder the higher it is. Each blow drives the pin and it rings higher as it seats. Up (or `E`) steps onto it: in the green it holds (its middle is perfect), past the green it's over-driven, short of it it pops | Every aid move (Shift + an arrow on the Great Roof and the Changing Corners) |
| Haul the bag | Hold `Space` (or `E`) to pull a stroke, let go so the ratchet holds while your arms reset. Holding on at the end of a stroke only strains you. When it snags under a flake (once, or twice on a grade 5 pitch), alternate Left and Right to wiggle it free; pulling against a snag is wasted strength. Clean is under 7 seconds with little strain; it can't fail, and after 20 seconds your partner helps | At every belay on a big wall with a haul bag, before the next pitch (and before the night) |

The rules of these four are in `scripts/climb/checks/` (`ClimbCheck` and one class each), drawn by `scripts/climb/art/climb_check_hud.gd`. `ClimbState.make_check()` builds the one a pending check needs. Both assists apply: Relaxed and Gentle timing widen their greens and slow them down (a slowed swing's clock runs slower too, so it never leaves you less time), and Hold to tap wiggles a snagged bag while you hold Left or Right, and steps up a layback while you hold Up with the tension in the green.

**How many.** A pitch's authored crux always counts. On top of it a grade 3 pitch has at least 1 crux point, a grade 4 pitch 2 and a grade 5 pitch 3 (`ClimbProfiles.CRUXES_BY_DIFF`), spread out and kept off the stances and fixed ropes. The added ones are timing checks named for the pitch's style (laybacks on a flake, or where a pitch's `crux_default` says so), and add only 2 to their holds, so they test timing more than stamina. Swan Slab and Firefall Slab have 1 crux; the Nose has 20.

**How fast.** The timing marker's speed is `0.85 + 0.12 x pitch grade + 0.06 x the route's hardest grade` bar lengths a second (`ClimbState.crux_speed`), from about 1.0 on Swan Slab to 1.7 on the Nose. It's capped so the marker never crosses the green in less than 0.1 seconds. The green is `0.30 - 0.025 x grade`, wider with shoes, chalk and a top rope, and narrower by 0.02 for each point of pump: arrive fresh. Rhythm and mash checks lose 0.2 seconds a grade.

**A miss.** Outside the green (or waiting out nine sweeps) costs `3 + 2 x grade` stamina and leaves you spent on the move. `E` eats the next food in the pack and brings the meter back, with the green 0.03 wider and the marker 10% slower for each miss so far (up to 4). The route card's food advice includes a spare snack for every 4 crux points.

Bots and tests resolve cruxes as an average move, aid as a cam and 12 minutes, and the haul as 10 minutes; the screen sets `ClimbState.interactive`, and then all four wait in `ClimbState.pending` for the screen.

## Economy

With `base = 2 + grade` (grade is the pitch's 1-5 difficulty), a jug costs `base - 2 + 0..1` (at least 2), an edge `base - 1 + 0..1` and a crimp `base + 1 + 0..1`, before shoes, chalk and pump. How many of each depends on the style (`ClimbState.GRIPS`: knobs are mostly jugs, slabs and roofs have more crimps). A pitch is 7 to 12 moves. Stamina is 100; belays give +10; a wall night restores it all. So short early routes cost nothing to eat for, and the long ones (Steck-Salathé, Astroman, the Nose) need real provisions: `food` in each route's profile is what a careful climber needs, and the route card says so.

`tests/climb_test.tscn` plays every route with two bots and exactly that food. The careful one (`tests/climb_bot.gd`) reads the whole pitch and plans the cheapest safe line, with its shake-outs and placements, and eats at the belay for the pitch ahead; it must top out 85 % of the time. The greedy one takes the cheapest hold in reach, places gear whenever it can, chalks straight away and never shakes out. It must still top out 85 % of the first slabs (grade 2 or under), but on the routes with grade 4 pitches it must top out at least 15 points less often than the careful one (about 75 % against 97 % now). `CLIMB_STATS=1` prints both rates for each route.

## Real places

`scripts/climb/climb_profiles.gd` holds each route's place, the rock, the skyline you see (Half Dome, El Capitan, the Three Brothers, Bridalveil, Sentinel Rock, Glacier Point, the Cockscomb, Mount Lyell...), the ground at its foot, its summit, its belayer, descent, facts for the result card, and the real names of its pitches where known (the Grack, Bathtub, Wilson Overhang, the Narrows, Boulder Problem, Enduro Corner, Harding Slot, Sickle Ledge, El Cap Tower, King Swing, Great Roof, Changing Corners...). Where a guidebook disagrees or I could not verify, the text stays general.

## Verification

- `tests/climb_test.tscn`: every route has a profile and authored pitches, every pitch has a line (and one you can protect all the way), a careful bot tops every route and a greedy one does clearly worse on the hard ones, pump and shaking out, each piece of gear does its job, cruxes (the spent rule, crux points and meter speed by grade), weather, wall weather (wet rock, wind, heat, the storm's warning and the lightning, the forecast), nights.
- `tests/climb_checks_test.tscn`: the swing, the piton, the haul and the layback played by scripted players (a careful one gets up each, every way of getting it wrong goes wrong the way it says), the aid move and the haul waiting on them in `ClimbState`, and the routes asking for them where they should.
- `tests/climb_screen_test.tscn` (needs a window): plays every route on the real screen, through crux checks (the four longer ones by their own keys too), nights and the result card, and draws a stormy, windy day (the lightning ending the climb) and a hot, drying one.
- Screenshots: see the README.

## Not done yet

Rappel and descent scenes (the profiles record each descent), save-in-the-middle, and tribal review of anything on these routes that touches Native places (none of the current text does).

## Showpiece look pass (2026-12-05)

- **The valley falls away.** The ridges sink 14/32/58 units over the view height (`ClimbLandscape.CLIMB_SINKS`) and the floor with the nearest of them; the trees you start among are a "foreground" layer that sinks out of sight a few hundred feet up (the route card's picture and the summit skip it).
- **Rock:** belay ledges are broken shelves that wander and stop short of the edge; the wall's right edge is a stepped arete, lit by the morning sun and shaded after noon.
- **Light on the climber:** `ClimberHD.rim_light` puts a rim on the sun's side (cream by day, warm at golden hour, moon-blue at night, with a moonlit cast); the cast shadow is thrown away from the sun (`_sun_on_you`). Dawn (6:00) is blue to peach, not a starry night.
- Tool: `tools/shots/climb_shot.tscn` photographs a route's screen at a pitch, hour and season (SHOT_ROUTE/PITCH/HOURS/SEASON); `tools/shots/climb_vista.tscn` saves the painted view, for routes without a real one, at several heights and hours (VISTA_ROUTES/HOURS).
