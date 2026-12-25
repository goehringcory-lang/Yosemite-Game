# Rafting the Merced

In summer you can rent a raft on the beach at Curry Village, float through the real Valley maps with someone along, pull over where there's sand, swim, and come out at Sentinel Beach, where a shuttle runs back. The river is the one painted on the grounds; nothing about it is a separate screen.

## What it does

**Renting** (`RaftStand`, `Rafting.rent`). Wade Linden's counter stands on the Merced north of the Camp Curry parking lot from Summer 1 to 28. Rafts go from 10 AM to 3 PM once the morning's river is under seven feet on the gage (from Summer 3), not in lightning or a hard rain, and never with one person: Opal Teale is always going down, and Greg, Jennie Curry (one heart each) and John Muir (two) come when asked. The first float is free. After that a raft costs a good part of a lunch (`FEE`, any food, through `Barter`), until your River Card is full. The slate by the counter has the day's level, and the rental is on the park map in summer and on your calendar once you've read its board, talked to Wade or read the Yosemite Guide.

**Floating** (`RaftRide`, `RaftBody`). The keys paddle the way you push, holding Run digs in, and the river does the rest. Let go and your raftmate keeps you to the channel. The water parts round rocks and bridge piers and takes you with it, runs straight through a fallen tree, and leaves gravel bars standing as it drops, so early June is quick with no bars showing (about 60 px a second) and late August is slow with five of them (33). The raft bumps, spins, squeezes through and slides up; it never tips, and nothing is lost. Without a stop it's about a minute and a half to Sentinel Beach in June and two minutes by the end of August, which is two to three hours on the game's clock, as on the real river. With beaches, a swim and the views it's as long as you like.

**Pulling over.** Near sand, Use pulls over. You hop out where there's room to stand, the raft waits with your raftmate in it, and the area is yours to walk: forage, talk, climb, eat. Go too far from it (2,600 px), or leave it past 8 PM, and the crew takes it down for you.

**Swimming** (`SwimRide`). A towel lies by a beached raft, laid where the fewest plants stand over it, and while you're ashore the trees and plants that would still hide it or the raft go faint (`RaftView`). From it you can swim within 250 px of the raft, duck under while your breath lasts (hold Run; the world above goes dull), and bring up something somebody lost, which glints on the bottom off the first three beaches you stop at. Rory pays for each in dried apples.

**What goes by.** Three other rafts (a family, two friends, an old couple), one of which has lost a hat for you to fish out and return (`RiverCompany`); mergansers with ducklings, a heron that stays put only for a raft that drifts, a kingfisher that flies on ahead, trout in the pools, a deer down for a drink, and now and then a bear having a swim (`RiverLife`). They go in the field log like any other animal. Half Dome, Yosemite Falls (or its dry wall in August) and Sentinel Rock can be looked up at from the water, painted from the real terrain at the raft's own spot (`RaftSights`). Your raftmate talks about the places as they come (`RiverTalk`).

**Coming out** (`RaftLanding`, `Rafting.finish`). Within 170 px of Sentinel Beach Rory Bell's rope has you, so the landing can't be missed. The **River Card** (`RiverCard`) has twelve things to do and see, punched one after another as it's shown; a full one gets the crew's cap (`raft_crew_cap`) and free rafts. A float with Greg, Jennie or Muir is worth a quarter of a heart, once a day (`FLOAT_POINTS`). The shuttle to Curry Village runs until 6 PM, or you can stay.

It's saved as you go: on the river, on a beach, or in the middle of a swim (you wake up on the sand).

## How the river works

Every place on the river is in the Valley's one frame (`ValleyAtlas`: an area's px plus `ValleyAtlas.pos(region_id)`), so the raft doesn't care where one area ends and the next begins. World crosses you over the seam as it does on foot.

| Piece | Where it comes from |
|-------|---------------------|
| The painted banks, the current, sand and width | `data/raft/river_chart.png`, read by `RiverChart`, written by `tools/raft/river_chart.py` from the painted grounds |
| Rocks, logs, piers, bars, named beaches, sights, places to talk about | `data/raft/river.json`, read by `River` |
| How high it runs | `River.gage()`, from `Seasons.snowmelt()`. `River.high()` is the same, 0 to 1 |
| The way down | `River.lane(x)`, the middle of the widest open water. Rafts nobody is steering keep to it |
| What people say | `data/raft/talk.json`, read by `RiverTalk` |

## Key files

| File | Role |
|------|------|
| `scripts/raft/rafting.gd` (autoload `Rafting`) | The trip: where the raft is, who came, the River Card, saving. Everything else asks it. |
| `scripts/player/player_ride.gd` (`PlayerRide`), `Player.start_ride` / `end_ride` | Something the player rides instead of walking. Shared with the bikes. `Player.ride` is null on foot. |
| `raft_ride.gd`, `raft_body.gd`, `raft_sprite.gd`, `raft_crew.gd` | You in the raft; how any raft moves; how it's drawn at 32 headings; the people in it. |
| `river.gd`, `river_chart.gd`, `river_dressing.gd`, `river_snag.gd` | The river, and what it puts in each Valley area (through `StoryContent.attach`). |
| `raft_stand.gd`, `raft_landing.gd`, `raft_hand.gd` | The two ends, and Wade and Rory. |
| `river_company.gd`, `river_life.gd`, `raft_wake.gd` | The other rafts, the animals, the white water. |
| `swim_ride.gd`, `swim_sheet.gd`, `beach_towel.gd`, `beached_raft.gd`, `river_glint.gd`, `mate_ashore.gd` | Ashore and in the water. |
| `raft_hud.gd`, `river_card.gd`, `ride_choice.gd` | The river strip and talk bubbles, the card, what Use does. |
| `river_layers.gd`, `raft_view.gd` | Trees and bridge decks drawn over you, fading where they'd hide you. |

## How to extend it safely

- **Repainted a ground the river runs through?** Run `python3 tools/raft/river_chart.py look.png`, check the picture, import, and run `river_test`. A chart that's out of date floats the raft over grass.
- **Something new in the river:** add it to `river.json`'s `snags` and bake its picture (`tools/blender/raft/bake.py ID` models a log, bar or pier to its size), or use a rock the area already has. `river_test` floats a raft down at three levels, kept to the channel the way your raftmate keeps it while you rest, and fails if it hangs up.
- **A new line:** add it to `talk.json` under the raftmate and the kind. A list is picked from, never the same line twice running. Keep to [WRITING.md](WRITING.md): no line may run past 180 characters, and `river_test` counts them.
- **Someone new to bring:** add them to `Rafting.MATES` and to `talk.json`, and paint their sheet with `tools/raft/crew_sheets.gd`. While they're out with you `NPC.is_here` keeps them from their own place.
- **A new hole in the River Card:** `RiverCard.SPOTS` and a picture in `tools/raft/card_art.py`, then `Rafting.stamp(id)` where it's earned. The page is laid out for twelve.
- **Another thing to ride:** extend `PlayerRide`. `World` ends any ride before a trip, a sleep or a load.

Art: [tools/blender/raft](../tools/blender/raft/README.md) models the raft, the stand, the landing, what stands in the river, and the paddling and swimming figures. `tools/raft/` dresses the people in the rafts (`crew_sheets.gd`), and paints what swims and floats (`river_life_art.py`) and the River Card (`card_art.py`). The three views are baked by `tools/vistas/bake.py raft`. The sounds are in `tools/audio/build_sounds.gd`.

## Known gotchas

- The painted bank is a few pixels off the terrain cells, which is why there's a chart. Never test for water under a raft with the terrain.
- The bridge decks are painted flat in the ground. `RiverLayers` lays a copy over you, and you draw at z -2 (raft) under z -1 (deck) while one is near.
- The area south of the river is drawn under the one you're in, so its bank trees are lifted while you're on the water.
- Crossing a seam runs `RaftRide._ready` again: anything made there needs a check.
- Tests that hurry (`Engine.time_scale`) need more physics ticks to match, or the raft goes through things: see `raft_trip_test`.
- `River.pinned_gage` sets the level for tests and pictures. Put it back to -1.

## Tests that guard it

`river_test` (the chart, the level through the summer, floats at three levels, the lane, lines and lengths) and `raft_trip_test` (a whole trip by keys: renting, save and load afloat, a beach, a swim and a dive, seams, the landing and shuttle, paying, closed days, a raft left behind, the stand put away in fall). `lessons_test` covers the two lesson cards, `map_markers_test` the badge and `calendar_test` the dates.

`tools/shots/raft_film.tscn` plays any part of a trip by keys and saves stills or a film (its header has the options).

## What's real, and what isn't

Checked in December 2026.

- Rental rafts leave Curry Village and most people come out at Sentinel Beach, about three miles down; two to four to a raft, life jackets, first launch at 10 AM, last shuttle at 6 PM ([concessioner](https://www.travelyosemite.com/things-to-do/rafting), [NPS](https://www.nps.gov/yose/planyourvisit/water.htm)). Rentals usually run in June and July. The game keeps them going through August, on slow water.
- The river from Stoneman Bridge to El Capitan Bridge is open to boats only while the gage at Pohono Bridge is below seven feet at 8 AM, and people are asked to get in and out on sand or gravel to save the banks ([NPS](https://www.nps.gov/yose/planyourvisit/boating.htm)).
- Trees across the water are the real danger, because the river runs through them ([NPS](https://www.nps.gov/yose/blogs/floating-the-merced-a-tale-of-three-sars.htm)). Here they only stop you.
- John Muir did take a boat down the Merced, in 1877 ([University of the Pacific](https://www.pacific.edu/university-libraries/find/holt-atherton-special-collections/john-muir-personal-life-chronology)).
- Wade, Rory, Opal and the rafters are invented. So are the River Card, and Jennie Curry and John Muir in a rubber raft.

## Related

[LESSONS.md](LESSONS.md), [OPEN_WORLD.md](OPEN_WORLD.md), [ART32.md](ART32.md), [WRITING.md](WRITING.md), [TOOLS_AND_TESTS.md](TOOLS_AND_TESTS.md).
