# Cast & Quest Chains

This is the full cast of people the player meets, where they live in the park, and the quest chains that trade stories, food, and materials for the climbing gear that opens the map. [STORY.md](../STORY.md) is the narrative frame, and [DESIGN.md](DESIGN.md) covers the mechanics.

![The cast, facing down](cast_lineup.png)

*Left to right, top to bottom. Row 1: Clark, Lamon, Tenaya, Tabuce, Degnan, Leonard, Eichorn, Robinson. Row 2: J. Curry, Anderson, Hodges, Adams, Telles, Lebrado, McCauley, Michael. Row 3: Robbins, Salathé, Harding, Johnson, Muir, Bethel, then the stagecoach visitors. Row 4: the other visitors.*

## Art

- Every person has an 864×192 walking sheet in `assets/sprites/npcs/<id>.png`, laid out like the player's: 32×48 frames, rows down / up / left / right, a column per pose (`CharacterSheet.Col`: stand, step A, step B, blink, run, crouch, arms up, reach, carry, talk, breathe, then the acted poses: sit, sit blink, wave A/B, chop up/down, stir A/B, coil A/B, haul and two haul steps).
- The sheets are made by `tools/npcgen/npcgen.gd` from the looks in `tools/npcgen/looks.gd` (hair, hat, clothes, era props). The bodies, clothes, heads and hats are modelled and lit in Blender (`tools/blender/people/README.md`) and kept as layers in `assets/sprites/player_kit/figure/`; `scripts/player/figure_painter32.gd` lays them together, colors them from the people palette (`PersonPass.RAMPS` in `scripts/player/person_pass.gd`), outlines them in their own dark ink and paints what's in the hands. The game runs the same code for the player's own look (`PlayerLook`). Portraits (`tools/npcgen/portraits.gd`) are baked one by one, each with a face of their own (`tools/blender/people/cast.py`), on the same ramps, so a face matches the person in the world. npcgen writes the finished sheets (breathing column included), so no `tools/art32` step is needed:
  ```bash
  godot --headless --path . -s res://tools/npcgen/npcgen.gd            # everyone
  godot --headless --path . -s res://tools/npcgen/npcgen.gd -- <id>    # one look
  git checkout assets/sprites/story_items.png   # npcgen redraws it at 16px (full run only)
  python3 tools/normals/normals.py <changed sheets>
  godot --headless --path . --import
  ```
  `tools/shots/people_shot.tscn` photographs a crowd of the cast with the player, for before/after comparisons.
  You can replace any PNG with hand-drawn art in the same layout.
- Looks follow each person's era and period photographs. Native people are drawn in the everyday clothes they wore in photos from their time, **never regalia**. Their looks have been through tribal review, like their dialogue.
- Story item icons are in `assets/sprites/story_items.png`, drawn by the same tool. The sequoia cone and the flour sack are hand-drawn in `assets/sprites/side_quest_items.png`.

## Placing people

NPCs go in a hub's story overlay (`scenes/story/content/<hub>.tscn`). Each NPC has:

| Property | What it does |
|---|---|
| `character` | A `CharacterData` from `data/characters/` |
| `spot` | A marker name in the hub (`camp_4`, `curry_village`, …). They follow the marker if the map is regenerated. |
| `offset` | Offset from the spot, so several people can share one |
| `wander_radius` | How far they stroll from where they start. 0 means they stay put. They stop and face you when you talk. |
| `only_on_step`, `away_on_step` | `"quest_id:step index"`: only here (or away) while that quest is on that step. The Ahwahnee's chef leaves his dining room and waits under the old oak this way. |

`tests/cast_test.tscn` checks that everyone stands on open ground.

## Those who pass away

Historical people pass away once the player has finished everything they ask, and leave a gravestone near their spot (see QUESTS.md, "When their stories are done"). `Memorials.SITES` lists the 27 of them, the five Native characters included (Cory, 2026-12-26), with where each stone stands. Living people and invented ones never do.

## The cast

✦ = Native characters. Their looks, dialogue and Register entries have been through tribal review with the associated tribes. New lines for them may be written without waiting on a review (Cory, 2026-12-16); see QUESTS.md for how.

| Person | Years | Where | Gives |
|---|---|---|---|
| **Galen Clark** | 1814–1910 | Lamon Homestead gate | The Register (start), The Last Page (ending), pilot bread and apricots (The Big Trees) |
| **James Lamon** | 1817–1875 | Lamon Homestead | Lamon apples, dried apples |
| **Tenaya** ✦ | d. 1853 | Tenaya Creek, near Mirror Lake | A Register entry |
| **Tabuce (Maggie Howard)** ✦ | | The black oaks | Chuckah and acorn recipes |
| **Bridget Degnan** | | Degnan's Bakery | Bread, sourdough starter, apple bread pudding recipe (winter) |
| **Dick Leonard** | 1908–1993 | Swan Slab, Camp 4 | Rope, 2 cams |
| **Jules Eichorn** | 1912–2000 | Curry Village, foot of the Apron trail | 2 cams, 2 quickdraws |
| **Bestor Robinson** | 1898–1987 | Curry Village, foot of the Apron trail | Cheddar, dried apples (Royal Arches) |
| **Jennie Curry** | 1861–1948 | Camp Curry | Lamon apples |
| **James McCauley** | | Glacier Point | Bread, a Firefall entry |
| **Enid Michael** | 1883–1966 | The Museum garden, then Sentinel Dome | the plant press, 4 cooking recipes |
| **Clare Marie Hodges** | 1890–1970 | Ranger station | 2 quickdraws, jerky (fall) |
| **Ansel Adams** | 1902–1984 | Best's Studio | The Box Brownie (a camera) and two lenses, 2 quickdraws |
| **George Anderson** | d. 1884 | Happy Isles | Anderson's eyebolt |
| **Royal Robbins** | 1935–2017 | The Ahwahnee | Belay device, 2 cams, 2 quickdraws |
| **Lucy Telles** ✦ | c. 1885–1955 | Yosemite Museum | Acorn cakes, a Register entry |
| **John Salathé** | 1899–1992 | Camp 4 | 2 cams (hard steel); a cam and his anvil (The Lost Arrow); a cam and his wall hammer (Five Days in the Chimney) |
| **Warren Harding** | 1924–2002 | El Capitan Meadow | Aiders, haul bag |
| **Beverly Johnson** | 1947–1994 | El Capitan Meadow | 2 ascenders, portaledge |
| **Maria Lebrado (Totuya)** ✦ | c. 1840–1931 | The meadow by the Ahwahnee | A Register entry |
| **John Muir** | 1838–1914 | Cathedral Lakes trailhead | Ice axe, crampons, pine nuts, dry crusts recipe |
| **Carrie Bethel** ✦ | 1898–1974 | Soda Springs | Pine nuts |
| **François Matthes** | 1874–1948 | The Geology Hut, Glacier Point | A survey map, cheddar and jerky; a range pole (An Inch a Day); his glacier chart and a Register page (The Little Ice Age) |
| **Nic Fiore** | c. 1920–2009 | Badger Pass, by the Eagle chair | Chocolate, a Register page (winter, after Marit gives you skis) |
| **Tie Sing** | d. 1918 | The Survey camp, Ostrander Lake (summer and early fall) | The plum pudding and camp apple pie recipes, a sourdough crock, a linen tablecloth, the Survey's stove (Tie Sing's kitchen) |

Tie Sing (the U.S. Geological Survey's camp cook) is the first Chinese American in the cast. He speaks plain standard English with no dialect, and his portrayal should be read by Chinese American community historians before release (see "Before release"). His look follows photographs of his era: a dark felt hat, a white shirt and dark vest, a cook's apron, and a loaf.

Dates marked blank are unconfirmed. Every character's `sources` field lists what to verify. Royal Robbins (2017) and Nic Fiore (2009) died recently, so confirm their portrayals with their families, following the living and recently deceased rule in STORY.md.

### Mountain Shop staff

Two invented people work at the Curry Village Mountain Shop. They're not historical figures and never appear in the Register, but unlike visitors they give quests (`staff = true`, listed in `QuestLog.STAFF`, in `data/characters/staff/`):

- **Marty Kessler** runs the counter (the shop's Vendor; quests reach him through the shop's `talk_target`, `mountain_shop`). He trades you the guidebook and fits you with your first kit.
- **Wren Alvarez** started at the shop this week, doesn't know anyone in the Valley, and waits at the foot of Firefall Slab with a rope, looking for a partner.

### Ahwahnee staff

- **Lucien Marchand**, the Ahwahnee's head chef (1930s), invented like the Mountain Shop's two (`data/characters/staff/ahwahnee_chef.tres`). He works in the dining room (`scenes/story/content/ahwahnee_dining_room.tscn`) and gives one side story, *The Chef's Larder*: wild strawberries and wild mint for a tart, and in return he takes you out to the old black oak at the edge of the Tea Lawn, pulls back the wild grape that hangs over its trunk, and shows you a face carved into the bark.
- **The carved oak** (`CarvedOak`, `scripts/objects/carved_oak.gd`; art by `tools/hubs/ahwahnee32/carved_tree.py`) is invented. The carving shows a face with long hair, no regalia, and the chef says plainly that he doesn't know who carved it or who it shows, and that the story belongs to the families whose valley this was first. Because it depicts a Native person, the carving, its description and the chef's lines about it were approved by Cory on 2026-12-16.

**Firefall Slab** is an invented route too: a stand-in for the many bolted friction climbs on the lower Glacier Point Apron, named for the Firefall that poured from the cliff above.

### Yosemite Conservancy

- **Dara Whitlow** (2020s, invented, `data/characters/staff/dara_whitlow.tres`), a Conservancy naturalist. She keeps the Valley Welcome Center by day (from 1 PM out front) and leads the night sky program after dark: 9 PM at the Welcome Center, the walk to the Valley School field in Ahwahnee Meadow, the telescopes until 11 (`AstronomyProgram`, `Stargazing`). She walks as a Traveler, not from a story overlay (`QuestTarget.COUNTER_PEOPLE` names her area for the map). Quests: *Look Up* (attend a program; red headlamp filter) and *Darker Than You Think* (five sky-quality readings; the green laser and a planisphere). Everyday talk, 3- and 5-heart scenes (a Fresno childhood with ten stars; lying on the infield after the group's gone), loves yerba buena tea and chocolate, a seat at the Guardian's supper and a line in the mirror scene. Voice: unhurried, turns numbers into time and distance, "please" on light etiquette, never "amazing". Sources: the Conservancy's Yosemite Valley Stargazing program (Welcome Center, 9 to 11 PM), NPS Night Skies and Yosemite's dark night sky pages.
- **Tina** (2020s, invented, `data/characters/staff/tina.tres`; the name and the look, a beautiful blonde woman, are Cory's), who runs the Conservancy's free Bike Share from its blue canopy at Curry Village (`scenes/story/content/curry_village.tscn`, marker `bike_share`; her day is in `routines.json`). No surname. Long blonde hair, the Bike Share's blue shirt, and always a snack within reach. Quests: *Borrowed Wheels* (a bike to the Village hub; signs you up, a riding cap) and *Strays* (three bikes ridden in; your own bike, comes round each year). Everyday talk, 3- and 5-heart scenes (her dad letting go of the seat at the first mailbox; the list she keeps of what the free bikes have done, for the people who gave them), a seat at the Guardian's supper and a line in the mirror scene. Voice: see [WRITING.md](WRITING.md).

### The Tuolumne winter rangers

Laura Pilewski and Rob Pilewski are **real people doing this job now**. They sign the park's Tuolumne Meadows winter updates (nps.gov/yose, December 16 and 23, 2026). Cory asked for the current rangers by name.

- **What they say** is about the work, and drawn from what the park has published: snow courses and how they are measured, the snow stake, avalanche care, animal tracks, the cabin. The lines are written for the game. They aren't quotations.
- **What they don't have:** hearts, gifts, heart scenes, a gravestone, or any private life made up for them. `tests/winter_huts_test` checks this.
- **How they look** isn't a likeness: a winter uniform and a plain face.
- **Before release:** ask them both. If either would rather not be named, change the `display_name`s, bios and cabin text and nothing else breaks.

| Who | Where | Quest |
|---|---|---|
| **Laura Pilewski** | The rangers' cabin at Tuolumne Meadows; out on a snow course from 9 to 4 (winter) | What the Snow Weighs (every winter) |
| **Rob Pilewski** | With Laura | Hut to Hut |

### Visitors

Visitors are everyday people from each era who wander the trails and roads: a stagecoach couple at Wawona (1880s), a railroad passenger at El Portal (1910s), a motorist (1920s), a CCC worker and an angler (1930s), a camper (1950s), a Camp 4 climber, a climber in the Mountain Shop, and a backpacker (1970s), a landscape painter (1900s) at Glacier Point, and around Curry Village a tourist (1930s), a Pavilion cook, a ranger-naturalist, and a shopper in the store (1950s).

The night sky program brings five present-day stargazers (`data/characters/visitors/stargazer_*.tres`): Robin Castellano and her daughter Lily, Desmond Price (an amateur astronomer with his own scope), Sam Okoye (on honeymoon) and Marjorie Hale (a retired teacher). They walk as Travelers with Dara Whitlow on program nights.

The raft rental on the Merced has a present-day crew of three (`data/characters/visitors/raft_*.tres`, looks in `tools/npcgen/looks.gd`), about while rafts are out in summer. **Wade Linden** rents them at Curry Village and has a reason for every rule, one flat sentence at a time. **Opal Teale** guides, drops asides and has never once been wet. **Rory Bell** throws the rope at Sentinel Beach and counts heads. Opal can always come down the river with you, and so can Greg, Jennie Curry and John Muir once they like you (`Rafting.MATES`; what they say on the way is in `data/raft/talk.json`). The people in the other rafts (a mother and her kid, two friends, an old couple) have their looks in `tools/raft/crew_sheets.gd`, and you only meet them on the water. See [RAFTING.md](RAFTING.md).

They're the **only** people in the game who aren't historical figures. So they:
- never give quests or appear in the Register (`visitor = true`),
- never stand in for a real person,
- are never Native. The game doesn't invent Native characters.

Talking to a visitor gets one random line.

## Places

| Place | Region · spot | Who's there |
|---|---|---|
| Lamon Homestead (your camp) | lamon_homestead · `gate`, `home` | Clark, Lamon (by your tent) |
| Camp 4 and Swan Slab | yosemite_village · `camp_4` | Leonard, Salathé, a Camp 4 climber; Swan Slab |
| Degnan's Bakery | yosemite_village · `degnans_bakery` | Bridget Degnan |
| Best's Studio | yosemite_village · `bests_studio` | Ansel Adams |
| Yosemite Museum | yosemite_village · `yosemite_museum` | Lucy Telles |
| Ranger station (Wilderness Center) | yosemite_village · `ranger_station` | Clare Hodges |
| Cook's Meadow | yosemite_village · `cooks_meadow` | a motorist |
| The black oaks | yosemite_valley | Tabuce |
| Camp Curry | curry_village · `registration_porch`, `apron_trailhead` | Jennie Curry, Jules Eichorn and Bestor Robinson (at the foot of the Apron trail), a camper, the Pavilion cook, a ranger-naturalist, a tourist; a shopper in the store and a climber in the Mountain Shop |
| El Capitan Meadow | yosemite_valley · `el_capitan_meadow` | Harding, Johnson; The Nose |
| Manure Pile Buttress | yosemite_valley, west of Camp 4 on the north side | Nutcracker |
| Sentinel Rock | yosemite_valley, up from the Four Mile trailhead | Steck-Salathé |
| Washington Column | yosemite_valley, east of the Royal Arches | Astroman |
| The west end | yosemite_valley, near Valley View | Separate Reality |
| Happy Isles | yosemite_valley · `happy_isles` | Anderson; Snake Dike |
| The Ahwahnee / Royal Arches | yosemite_valley · `the_ahwahnee` | Maria Lebrado; Royal Arches |
| The Ahwahnee grounds (walk north from the homestead: `ahwahnee_trail`, then `the_ahwahnee`) | the_ahwahnee · `front_door`, `rose_garden`, `tea_lawn`, `cascade`, `ahwahnee_meadow` | Royal Robbins and the Royal Arches start behind the hotel. The old carved oak stands at the west edge of the Tea Lawn. |
| The Ahwahnee Dining Room | ahwahnee_dining_room (through the lobby) | Lucien Marchand, the head chef, at the west end |
| The gap in the talus (the Guardian's cave) | the_ahwahnee · `cave_mouth`, then `guardian_cave` | Under the Royal Arches, east of the climb's start. Shut until Clark's last quest. Inside: the looking-glass, and at the end, everyone. |
| Mirror Lake | yosemite_valley · `mirror_lake` | Tenaya |
| Glacier Point Apron | yosemite_valley · `apron_base` | the Apron climb |
| Firefall Slab | curry_village · `apron_trailhead` | Wren Alvarez; the Firefall Slab climb. The lost rental shoes lie out front of the upper tent cabins. |
| Glacier Point | glacier_point | McCauley, Enid Michael (at Sentinel Dome, once the Apron is climbed; before that she's in the Museum's garden in Yosemite Village), a painter. Nobody in winter: McCauley is at Curry Village and Michael at the Museum |
| Ostrander Lake (the Survey camp) | ostrander_lake · `survey_kitchen`, `survey_fire`, `survey_tent` | Tie Sing (while the high camps are open), the Survey's kitchen and stove |
| Taft Point (the plane table) | taft_point · `plane_table` | François Matthes at his plane table, only while Tie Sing's lunch is on its way to him |
| Tuolumne Meadows | tuolumne_meadows | Muir, Carrie Bethel, a backpacker; Cathedral Peak, Lyell Glacier |
| Yosemite Point | yosemite_point · `YosemitePointSign` | The railing above the Lost Arrow (Salathé's *The Lost Arrow*) |
| The Maclure Glacier | donohue_pass · `MaclureSign` | Muir's stake line (Matthes's *An Inch a Day*; ice axe and crampons) |
| Dana Meadows, Upper Gaylor Lake, Mono Pass | tioga_pass · `DanaMeadowsSign`, gaylor_lakes · `UpperGaylorSign`, mono_pass · `MonoPassSign` | The old ice's work (Matthes's *The Little Ice Age*, in any order) |
| El Portal railyard | el_portal · `railroad` | The Model A axle and Degnan's sack of flour (pickups), a railroad passenger |
| Wawona Hotel | wawona · `wawona_hotel` | The stagecoach couple |
| Mariposa Grove | wawona · `grizzly_giant` | A sequoia cone at the foot of the Grizzly Giant (pickup, for Clark's *The Big Trees*) |

Yosemite Village is the hand-made hub you arrive at when you drive to the Valley. Its buildings, the Village Store clerk, and the Camp 4 traders come from `tools/hubs`. Rebuilding that hub never touches the story overlay, `scenes/story/content/yosemite_village.tscn`.

## Quest chains

### The main line: the guidebook and its tick list

The main storyline is one chain of quests (marked ★ in the Journal). Each one ends on a **tick**: a route topped out and logged in the climbing guidebook. The giver hands over the reward when you report back, so no main quest finishes without a climb. The only exceptions are the first (fetching the guidebook) and the last two (the last page, and the finale in the cave, which also needs the press book: see below).

The main-line climbs climb the **Yosemite Decimal System** one grade at a time, from 5.5 on Firefall Slab to 5.13 on the Nose, climbed free, in the order of the Valley's climbing history (`ClimbHistory.ERAS`, the Journal's "Climbing history" section). History puts one climb out of grade order: Nutcracker (5.8, 1967), climbed clean after the 5.10 on Sentinel. Marty explains the scale when he sells you the guidebook, Dick Leonard explains the Sierra Club's classes, and Robbins tells how the decimals were worked out at Tahquitz. The tick report and the journal show your hardest grade so far (`Guidebook.yds()` turns a grade into a number). `tests/cast_test.tscn` checks the ladder: one main-line climb per grade, each harder than everything before it except Nutcracker, and every climb in history's order.

Gear arrives in the order the routes need it, and a quest can hand over gear as each of its steps is finished (a step's `gear` key). `tests/cast_test.tscn` plays the chain and checks every climb's gear is in hand when it comes up.

```
★ 1  The Guardian's Register  Clark sends you to the Curry Village Mountain Shop.
★ 1a A Guidebook of Your Own  Marty Kessler (Mountain Shop) ... fetch the box from Jennie Curry, trade 20 energy of food → guidebook
                              Without it no route will start: you have no tick list to log it in.
★ 1b Fitted Out ............ Marty Kessler .................... lost rental shoes + 40 energy of food → climbing shoes,
                              chalk bag, harness, 5 quickdraws. Marty points you to Wren.
                                                                  grade
★ 1c Looking for a Partner . Wren Alvarez, foot of the Apron .. 5.5   food, then TICK Firefall Slab (Wren belays, brings the rope) → belay device
     — Ropes Arrive, 1931-36 —
★ 2  Rock Climbing Section  Leonard, Swan Slab ................ 5.6   food, then TICK Swan Slab (top rope) → rope, 2 cams
★ 3  Up the Apron .......... Eichorn, at Curry Village ........ 5.7   TICK Glacier Point Apron (the Grack) → 4 cams, 2 quickdraws (opens Glacier Point)
★ 4  The Cathedral Spires .. Eichorn; Robinson's story first .. 5.9   TICK Higher Cathedral Spire (1934) → 2 quickdraws
     — Hard Steel, 1946-50 —
★ 5  Hard Steel ............ Salathé, Camp 4 ................. 5.10b Model A axle from El Portal, then TICK Steck-Salathé (Sentinel Rock) → 2 cams
     — The Big Walls, A Question of Style, Climbing Clean, 1957-72 —
★ 6  Clean Climbing ........ Robbins, at the Ahwahnee ......... 5.8   hear Harding on the 1958 Nose siege, come back → nuts;
                              (a step down on purpose)          then TICK Nutcracker, leaving no trace → 2 quickdraws
     — Free Climbing, 1973-78 —
★ 7  The East Face ......... Beverly Johnson, El Cap Meadow ... 5.11c food, then TICK Astroman (Washington Column) → 2 ascenders, portaledge
★ 8  Separate Reality ...... Beverly Johnson .................. 5.12a TICK Separate Reality (the west-end roof crack) → 2 cams (the new kind)
     — The high country, the first summer (Muir takes anyone who has climbed the Spire; the Spire
       gives the way to Tuolumne) —
★ 9  Cathedral Peak ........ Muir, Tuolumne ................... 5.6   TICK Cathedral Peak → ice axe, crampons
★ 10 Living Ice ............ Muir ............................ ice   TICK Lyell Glacier
     (and Clark's Guardian's Rounds of the five High Sierra Camps, after Cathedral Peak)
     — The Nose, Free: the fall, and the last tick —
★ 11 The Nose .............. Harding, El Capitan Meadow ....... 5.13  acorn cakes → aiders; food → haul bag; 20 acorns stored;
                              (free)  then TICK The Nose, free
   Trunk beats (Clark's, not on the tick list; StoryTree.TRUNK):
   · Asking After the Guardian  after the Apron: ask Lamon, Jennie Curry and Enid Michael what they saw → dried apples;
                                Clark names the four branches (walls, plants and animals, the camera, nights out)
   · Under the Arches ......... after What Grows Under the Giants and the Nose: look at the gap in the talus, don't go in
                                → pilot bread; Clark says the cave waits on the book, the press and the high camps
★ 12 The Last Page ......... Clark: after the Nose, the ice, and Lucy Telles's and Maria Lebrado's stories → you write the last page
                              (pick one of four entries, or leave it blank; it's saved and shown in the journal)
                              → Clark leafs back through the book, and the season turns
★ 13 The Lost Guardian ..... Clark: after the last page is written AND The Full Press (the press book, below)
                              → the gap in the talus under the Royal Arches opens (behind the Ahwahnee)
                              → the looking-glass, everyone gathered behind you, and the end of the game
```

Every main-line quest except the shop errands writes a page in the Register, and its Register note (what's documented, what's dramatized) is read out before the rewards. Between quests, the people you keep passing react to the main line once each (story beats), and after the last page Clark, the climbing mentors, Wren, Lamon, Jennie Curry, Bridget Degnan, and Muir each say goodbye.

After the Nose the scale stops mattering: the high country is alpine climbing, where the hard part is altitude, weather, and ice, not the grade. Cathedral Peak is only 5.6.

Geography is part of the progression. You leave the Lamon Homestead: south to Curry Village (guidebook, then the Apron behind it), north to the Ahwahnee (Robbins), then out across the Valley (Nutcracker near El Capitan, the Spire near Bridalveil, Sentinel Rock above the Four Mile Trail, Washington Column past the Royal Arches, the roof crack at the west end, El Capitan Meadow) and finally up the Tioga Road.

### The press book

The second storyline (`QuestData.press_line`), beside the tick list from the first chapter on. Naturalists and rangers ask for plants, and each quest ends when the press book (`Herbarium`, the Journal's Press Book tab, **P**) holds what they asked for. A press-book quest never holds up its giver's other stories, or the other way round, and the Quests tab shows its next step on a card of its own under the main story's. Each one leaves a clue about the lost Guardian. `tests/press_test.tscn` plays the chain and the finale, and checks that every plant comes up where and when the book says.

```
P1 The Plant Press ......... Enid Michael, Museum garden ....... after Clark's errand. She hands over the PLANT PRESS.
                              Press 3 Valley-floor plants → dried apples. Clue: the bare sheets "for the Guardian of Yosemite".
P2 The Station Herbarium ... Ranger Hodges, ranger station ..... incense-cedar + canyon live oak, 6 plants in all → jerky.
                              Clue: every State Guardian from 1866 to 1906 is on file, and it was none of them.
G1 The Field Notebook ............. Joseph Grinnell, Yosemite Museum .. after P1. Log 6 Transition-zone animals, an acorn woodpecker among them.
P3 Down the Canyon ......... Ranger Hodges ..................... 3 foothill plants from El Portal → trail mix.
                              Clue: the labels name places from El Portal to the Tuolumne.
P4 What Grows Under the Giants  Galen Clark .................... giant sequoia + sugar pine from the Mariposa Grove → bread, apples.
                              Clue: the gap in the talus under the Royal Arches, and a tin box he left alone.
P5 Above the Rim ........... Enid Michael, Sentinel Dome ....... after P2 and the Apron. Jeffrey pine, 3 rim plants in all → tea.
                              The snow plant is protected: you sketch it, and the sketch counts.
G2 Up the Transect ........... Joseph Grinnell ................... after G1, P3, P5. An animal from the foothill, Canadian and
                              Hudsonian zones, 14 animals in all.
P6 Cassiope ................ John Muir, Tuolumne ............... after P5 and Cathedral Peak. White heather, 4 high-country plants → dry crusts.
P7 Above the Trees .......... Enid Michael ...................... after P6. Sketch 4 alpine plants and spend a night at Vogelsang HSC.
G3 A Century Hence ............. Joseph Grinnell, Soda Springs ..... after G2 and P6. Log a pika and an alpine chipmunk, and a night at
                              Vogelsang. He tells what the 2003-06 Resurvey found.
P8 The Full Press .......... Enid Michael ...................... after P4, P6, P7 and G3. 30 of the 146 plants, 3 from every
                              life zone → elderberry sauce.
                              Every outline is filled, by your hand. One sheet is left with no outline. → opens ★ 13.
```

Enid Michael and Joseph Grinnell have two homes (`CharacterData.early_home`, `NPC.stays`): Enid keeps the Museum garden in Yosemite Village until the Apron is climbed, then Sentinel Dome; Grinnell works at the Museum until Up the Transect, then camps at Soda Springs in Tuolumne Meadows.

The plants (`Herbarium.PLANTS`), by where they grow:

| Life zone | Plants |
|---|---|
| El Portal (foothills) | western redbud, California poppy, California buckeye, gray pine |
| The Valley floor | California black oak, incense-cedar, ponderosa pine, canyon live oak, greenleaf manzanita, western azalea, showy milkweed, broadleaf lupine, bracken fern, mountain dogwood |
| Wawona and the Mariposa Grove | giant sequoia, sugar pine, mountain misery (and dogwood) |
| Glacier Point (the rim) | Jeffrey pine, California red fir, pinemat manzanita, snow plant (sketched), and sugar pine and greenleaf manzanita again |
| Tuolumne Meadows | lodgepole pine, Sierra juniper, white mountain heather, alpine shooting star, Lemmon's paintbrush |

Evergreens can be pressed all year, so no quest is ever stuck behind a season; the wildflowers are up in spring and summer only. To add a plant, add it to `Herbarium.PLANTS` with a drawing in `tools/plants/plant_art.gd`.

### The Guardian's camp

Quests that give something for the camp (`Camp.PIECES`, `scripts/story/guardian_camp.gd`). Where it says "instead of", the quest's food reward went to the camp.

```
Apple-box chest .. Lamon, Lamon's Garden ................. the camp chest (10 kinds of thing); 2 apples instead of 4
Camp stool ....... Wren, Looking for a Partner ........... instead of trail mix; the keepsake shelf comes with it
Gear rack ........ Leonard, The Rock Climbing Section .... shows your rope, cams, quickdraws and ice axe
Ranger's lantern . Hodges, her patrol .................... lit at night
Canvas tent ...... Jennie Curry, her errand .............. replaces the little tent; 3 apples instead of 6
Half Dome print .. Ansel Adams, Monolith
Webbing hammock .. Wren, the rest of the Apron ........... instead of chocolate and apricots
Two chalk bags ... Wren, Swinging Leads .................. her old chalk bag on a peg, and a hook for yours; with a cam
Bird bath ........ Enid Michael, the dawn chorus ......... instead of strawberries
Woodpile ......... Lamon, laying food by for winter ...... instead of 3 fresh apples
Pot crane ........ Salathé, Hard Steel
Dutch oven ....... the Ahwahnee's chef, the larder ....... instead of bread pudding
Bear box ......... Hodges, Bear Season ................... instead of jerky; the chest holds 6 more kinds
Fish board ....... Greg, Tight Lines ..................... traced with your biggest fish
Framed sheets .... Enid Michael, The Full Press .......... instead of elderberry sauce
Summit cairn ..... (no quest) ............................ a stone for every summit in the logbook
The sign ......... after the cave ........................ THE GUARDIAN'S CAMP
Field table ...... Enid Michael, Moonbow and High Water .. food in the camp chest ages half as fast
String lights .... Jennie Curry, Let the Fire Fall ....... lit at night; +3 stamina at every climbing rest
Workbench ........ Lamon, After the Flood, Before the Snow +15% barter value with climbers and outfitters
Hearth kettle .... Ansel Adams, Fire on the Granite ...... pour a free mug of spiced wassail each morning
Leopard lilies ... Muir, Hoofed Locusts .................. the lilies he kept the sheep off in 1869
Sedge nursery .... Enid Michael (via Muir), Sod and Sedge  sedge plugs grown on for the next meadow
```

In the cabin (`Camp.CABIN`), from Tie Sing's kitchen: Matthes's **Survey field sheet** of the south rim, tacked to your writing desk (The Survey's Cook); Tie Sing's **sourdough crock** by the hearth, 2 Survey rolls every other morning (Bread at Eight Thousand Feet); a **white linen tablecloth** on your table (White Linen on the Rim).

Inside the cabin, Enid Michael's *What the Meadow Remembers* leaves the photo point plates (`Camp.CABIN`): the gully as you found it and the meadow come back, from the same stake.

Every main-line quest from Firefall Slab on also leaves a keepsake on the shelf (`Camp.KEEPSAKES`).

### The Guardian's Year

After the finale, a year of the Guardian's work (`QuestData.guardian_line`), one arc a season, each offered only in its season and each leaving the map changed (`Stewardship`, `WorkSpot`). Quests ask for the work with `work` steps; a run of them opens one after another without a trip back to the giver. `tests/guardian_year_test.tscn` plays it.

```
Y1 The Steps Below Vernal Fall  George Anderson, Happy Isles ... spring. ROCK BAR; reset 4 Mist Trail steps on the rock-work meter
                                 → bread, jerky. The steps stay set.
Y2 Give the Meadow Back ........ Enid Michael, Sentinel Dome .... summer. Pull 6 weeds in Cook's Meadow, then rope off 3 shortcuts
                                 → tea, spring greens. The meadow greens up the season after.
Y3 Fire in the Big Trees ....... Galen Clark .................... fall. Clear fuel round 4 sequoias by the Grizzly Giant, then light
                                 the burn → dried apples, bread. Ash, then seedlings the spring after.
Y4 A Steel Box at Every Camp ... Ranger Hodges .................. winter. Set bear boxes at Camp 4, Curry Village, Upper Pines and
                                 Housekeeping Camp → jerky, chocolate. The boxes stay, and can be read.
Y5 The Guardian's Year ......... Galen Clark .................... after Y1 to Y4, any season → bread pudding, your page in the Register.
```

Wren, Ansel Adams, Muir and Jennie Curry each react to one arc (story beats). No Native character has lines in the year; the fire arc's Register note says that the people who lived here burned these woods long before the park, and that how the game tells it waits on tribal review.

### Side stories

These stay available alongside the main line, and every chapter opens at least two (`tests/cast_test.tscn` checks this). The seasonal and hour-of-day ones are played through in `tests/side_quests_test.tscn`. The ones that start at the rim (McCauley, Enid Michael, Hodges) open after the Apron.

```
Clark's guidebook errand ─┬─ Lamon: Lamon's Garden ............ onions + berries → 4 apples
                          │     └─ (after the Apron) Lamon: Laying By ... yampah + manzanita → dried apples, apples
                          ├─ Tenaya: Ahwahnee ✦ ............... carry his account to Clark → Register entry
                          └─ Degnan: Bread for the Valley ...... deliver to Leonard + Curry → 3 bread, starter
                                └─ Curry: Let the Bread Rise ... starter → 6 apples
Tabuce: Acorns for the Winter → The Chuckah ✦ .................. acorns → chuckah + acorn recipes (needed for the Nose)
Ansel Adams's camera (any time after Clark's Register; see the README's Photography):
  Ansel Adams: The Box Brownie .... he lends you his first camera; take a photograph and show him → dried apples
  Ansel Adams: A Portfolio ........ (unhurried) 8 pictures from his shot list → the wide and long lenses, trail mix
  Ansel Adams: The Back Wall ...... (unhurried; after his other stories are offered) 18 pictures from the list
                                    → trail mix, cheddar, chocolate
After Swan Slab:
  Wren Alvarez: The Rest of the Apron ... food, then climb the Apron with Wren → chocolate, apricots
  Wren Alvarez: Gold on the Line ... win a gold medal on a Camp 4 slackline → Wren's Slackline (rig it between two trees anywhere)
                                          (pays off Wren's promise; the same tick finishes Eichorn's quest)
Wren's own story (invented, like Wren; Marty and Jo have parts in it):
  Wren Alvarez: With a Form ....... (after Robbins's clean climb and joining Jo's team) carry her climbing-school
                                    application to Marty and Jo for references; Jo asks when she'd turn a client
                                    round; lunch for her check-out climb → trail mix
  Wren Alvarez: First Client ...... (after the Nose; spring or summer, when the guide list goes up) a guided
                                    morning on Firefall Slab (6 to 9 AM); Marty tells how she turned her first
                                    real client round below Nutcracker's mantel in a storm → chocolate
  Wren Alvarez: Swinging Leads .... (after Royal Arches and your first call-out) ask Jo whether she's ever had
                                    to fetch somebody who turned round; food for a long day; Royal Arches at
                                    dawn (5 to 8 AM), swinging leads → a cam, her chalk bag for your camp
  Ansel Adams: Monolith ........... climb the Apron to the rim, report back → 2 quickdraws
  Anderson: Anderson's Iron ....... food worth 60 energy → Anderson's eyebolt (keepsake)
After the Apron:
  McCauley: The Fall of Fire ...... ask Curry about the Firefall → 2 bread, Register entry
  Enid Michael: Leave Some Behind . 2 wild mint → elderberry sauce, toasted toyon, manzanita cider recipes
  Hodges: Mounted Patrol .......... check on Anderson and Michael → 2 quickdraws
After Hard Steel (up the gear ladder; `tests/gear_ladder_chains_test.tscn`):
  John Salathé: The Lost Arrow .... walk up the Yosemite Falls Trail and look down on the Lost Arrow from
                                    Yosemite Point; he tells his solo try of 1946; Dick Leonard tells of the
                                    rope thrown over the tip that Labor Day; report back
                                    → a cam, Salathé's anvil for your gear tent
After Nutcracker (the classics off the ladder):
  Bestor Robinson: The Long Way Up  food, climb the Royal Arches (5.7 A0, 16 pitches), tell him → cheese, dried apples
  Anderson: The Top of the Dome ... climb Snake Dike (5.7 R), tell him about the summit → pilot bread
  Robbins: Old Iron ............... show him Anderson's eyebolt, ask Harding about bolts, report back → wall food
After Astroman (you carry ascenders and a portaledge):
  John Salathé: Five Days in the Chimney  (after The Lost Arrow) show him food worth 60 energy, packed for
                                    five days; Royal Robbins tells how the Salathé Wall got its name (1961);
                                    sit with Salathé at the Camp 4 fire (7 to 10 PM) for the five days of 1947
                                    → a cam, his wall hammer for your gear tent, a Register page
After the Nose (Tuolumne open):
  Beverly Johnson: Ten Days Alone . 4 pine nuts from the high country, pack 60 energy → apricots, chocolate
  Ansel Adams: High Country Light . ask Muir, climb to the Lyell Glacier, report back → trail mix, cheese
After Tuolumne (Muir's glacier first):
  Muir: A Fire at Soda Springs .... supper for two (40 energy), then sit by his fire after dark
                                    (8 PM to 2 AM) → dry crusts recipe, 2 bread
  Muir: Above the Clouds .......... (summer and fall; after Cathedral Peak and Anderson's Cables) a night at
                                    Little Yosemite Valley, on top of Half Dome before 10 AM: the Valley under
                                    cloud and your shadow in a glory; tell him → 3 dry crusts, 2 wild mint
After the Lyell Glacier (you carry an ice axe and crampons; summer and fall):
  François Matthes: An Inch a Day . (after Reading the Ice) ask Muir how he staked the Maclure Glacier in 1872;
                                    sight along the line on the Maclure ice, under Donohue Pass, with ice axe
                                    and crampons in your gear bag; report back → a range pole for your gear tent
  François Matthes: The Little Ice Age  (after An Inch a Day) see what has grown on the old ice's work at the
                                    kettle ponds in Dana Meadows (Tioga Pass), Upper Gaylor Lake and Mono Pass,
                                    in any order; report back → his glacier chart for your gear tent, a Register page
The summer High Sierra (offered in summer; `tests/summer_high_sierra_test.tscn`; STORY.md, "The summer High Sierra"):
  Michael Kochakji: No Such Address  (after General Delivery) find the Great Sierra Mine's stone cabin above
                                    Gaylor Lakes; report back → a quickdraw from the hiker box
  Michael Kochakji: The Road Silver Built  (after that and The First Night Out) the old grade at Tioga Pass, the
                                    Golden Crown cabins at Mono Pass, the old road at White Wolf, and a night
                                    at May Lake, in any order → 3 pilot bread, 2 jerky, a candle lantern
                                    for your gear tent, a Register page
  John Muir: The Great Tuolumne Cañon  (after The Valley Under the Water and The First Night Out) pack 90 energy;
                                    Waterwheel Falls, a night in the canyon, Pate Valley, out at White Wolf;
                                    then stand on O'Shaughnessy Dam → 6 dry crusts, his alder staff, a Register page
  Greg: Fish Where There Weren't Any  (after Tight Lines and The First Night Out) Ten Lakes, McGee Lake,
                                    Sunrise Lakes and Ostrander Lake with a night out; 2 brook trout
                                    → Smoked Trout recipes, 3 smoked trout, a smoke rack
  Joseph Grinnell: The Silent Shore  (after Greg's lakes and The Field Notebook) the frogs at the tarn under
                                    Sunrise Mountain; tell Greg; report back → his dip net, a Register page
Ranger Hodges's blaze line (summer only; `Blazes`, `tests/blazes_test.tscn`):
  Hodges: The Government Blaze .... (after The Patrol Log and Leave No Trace) find the five T blazes on the
                                    Army's patrol map: two up Lyell Canyon, Fletcher Creek, Echo Creek, Long
                                    Meadow → the Army's patrol map on your cabin wall, Register page
  Hodges: Two Kinds of Tree ....... the herders' carvings on lodgepoles at Fletcher Creek, Echo Creek and
                                    Long Meadow → paper and charcoal (rubbings), Register page
  Hodges: Where the Map Stops ..... the three blazes past the end of the map (Clouds Rest, down Snow Creek
                                    to the rim) and a night out on the line → the old patrol drawn on the
                                    park map, boards at the ranger station and Wawona, framed rubbings,
                                    Register page, a Guardian sighting
The meadow below Cathedral Lakes (after Cassiope; `Restoration`, docs/RESTORATION.md):
  Muir: Hoofed Locusts ............ (summer) ask Enid Michael at Sentinel Dome how to mend a meadow; plug
                                    the gully the sheep started in 3 places, fill the old stock rut
                                    → leopard lilies for your yard, Register page
  Muir: Sod and Sedge ............. (summer and fall; after Hoofed Locusts) pull 6 lodgepole seedlings,
                                    plant 5 rows of sedge plugs, camp by the lakes and read the water at
                                    first light, seed 4 bare patches, rope 3 shortcuts → sedge nursery;
                                    the meadow's clock starts
  Enid Michael: What the Meadow Remembers .. (unhurried; after Sod and Sedge) come back to the photo point
                                    for the sedge (next Summer 18), the flowers (Summer 24) and the thriving
                                    meadow (Fall 4), then sketch the upswept moonwort that grows only there
                                    → photo point plates for your cabin, Register page
The seasons, the hours, and the hubs past the Valley:
  Clark: The Big Trees ............ (after Swan Slab) a sequoia cone from the Grizzly Giant,
                                    Mariposa Grove at Wawona → pilot bread, apricots
  Enid Michael: The Dawn Chorus ... (after Leave Some Behind) count birds with her at Sentinel Dome
                                    between 6 and 10 AM, take the count to Hodges → spring greens recipe, strawberries
  Hodges: Bear Season ............. (fall only; after Mounted Patrol and The Chuckah) 20 acorns stored
                                    in your chuckah, warn Lamon about bears → 3 jerky
  Degnan: Snowbound ............... (winter only; after Bread for the Valley and Leave Some Behind)
                                    her flour from the El Portal railyard + toasted toyon → bread pudding recipe, 2 bread
  Chef Marchand: The Chef's Larder  (spring and summer; after The Guardian's Register) 4 wild strawberries,
                                    2 wild mint, then meet him at the old oak on the Tea Lawn
                                    → he shows you the carved face in its bark, 2 bread pudding
The night sky (Dara Whitlow, Yosemite Conservancy; mid-spring to mid-fall; `tests/stargazing_test.tscn`):
  Dara Whitlow: Look Up ............ join the 9 PM night sky program and look through a telescope on the
                                     Valley School field → red headlamp filter (gear)
  Dara Whitlow: Darker Than You Think .. (after Look Up) five sky-quality readings at night, clear sky, moon
                                     down or thin: Village, Glacier Point, Ostrander Lake, Tuolumne, Vogelsang;
                                     bring them to the field during a program → green laser pointer (gear), planisphere, keep the meter
The Bike Share (Tina, Yosemite Conservancy; spring to fall; `tests/bikes_test.tscn`):
  Tina: Borrowed Wheels ............ she signs you up (free), then ride a bike from Curry Village to the hub at
                                     Yosemite Village parking → Bike Share cap, 2 trail mix, chocolate bar
  Tina: Strays ..................... (after Borrowed Wheels; comes round each year) ride in the bikes left at
                                     Happy Isles, Swinging Bridge and the foot of Mirror Lake Road
                                     → your own bike and its rack at the cabin, with paint
Seasonal festivities and natural events (`tests/seasonal_events_test.tscn`):
  Enid Michael: Moonbow and High Water .. (spring only; after Dawn Chorus) 3 miner's lettuce, check spring
                                          runoff with Hodges, witness the full-moon moonbow at Lower Yosemite Fall
                                          → Wildflower Honey Cake recipe + 2 cakes, Field Table, Botanist's Glint perk
  Jennie Curry: Let the Fire Fall ....... (summer only; after Fall of Fire) 3 blackberries, check the rim
                                          bonfire with McCauley, watch the 9 PM Firefall from Camp Curry
                                          → Camp Curry Berry Cobbler recipe + 2 cobblers, String Lights, High-Country Timing perk
  James Lamon: After the Flood, Before the Snow .. (fall only; after Laying By) 3 hazelnuts, check in with Wren
                                          for the Facelift, visit dry Mirror Lake in fall
                                          → Chanterelle Hand Pie recipe + 2 pies, Trail-Crew Workbench, Clean Pack perk
  Ansel Adams: Fire on the Granite, Feast in the Hall .. (winter only; after Monolith) 3 rose hips, deliver to
                                          Chef Marchand for Bracebridge Dinner, watch Horsetail Fall glow in late winter
                                          → Bracebridge Spiced Wassail recipe + 2 mugs, Hearth Kettle, Winter Hearth perk
Tie Sing's kitchen (summer into early fall, while the high camps are open; TieSingKitchen, tests/tie_sing_test.tscn):
  Matthes: The Survey's Cook ...... (after the Apron) carry the Chief's letter and a tin of baking powder up the
                                    Ostrander Lake Trail to Tie Sing → Matthes's field sheet for your desk
  Tie Sing: Bread at Eight Thousand Feet .. 2 dried apples, dried apricots and pilot bread carried up from the
                                    Valley's stores → plum pudding recipe; steam one on the Survey's stove
                                    → sourdough crock by your hearth (Survey rolls)
  Tie Sing: White Linen on the Rim  (after The First Night Out) a night at the Survey camp; carry his lunch out to
                                    Matthes's plane table on Taft Point; back to Ostrander → camp apple pie recipe,
                                    linen tablecloth, the Survey's stove stays yours, Register page
Other:
  Lucy Telles: The Big Basket ✦ ... her name in the Register → 2 acorn cakes
  Carrie Bethel: Over the Crest ✦ . 4 acorn flour → 10 pine nuts
  Maria Lebrado: Where the Villages Were ✦ ... carry her account to Clark → Register entry
```

### Where the ladder is still thin

Mapped from `data/quests/` (each side story filed under the last main-line quest it waits on). Side stories opening at each rung, after Salathé's and Matthes's chains went in:

| Rung (main-line quest) | Opens | Notes |
|---|---|---|
| The Guardian's Register to Something Behind the Ahwahnee | 32 | The first spring is full. Seven more need no climb at all. |
| Rock Climbing Section (5.6) | 10 | |
| Up the Apron (5.7) | 20 | |
| The Cathedral Spires (5.9) | 2 | Bestor Robinson's Royal Arches, Dick Leonard's *The Other Side of the Rim* (North Dome, Eagle Peak, Indian Rock). |
| Cathedral Peak | 7 | |
| Living Ice | 2 | Was 0: *An Inch a Day*, *The Little Ice Age*. |
| The Guardian's Rounds | 0 | The rounds are a long walk themselves. |
| Hard Steel (5.10b) | 1 | Was 0: *The Lost Arrow*. |
| Clean Climbing (5.8) | 3 | |
| The East Face (5.11c) | 1 | Was 0: *Five Days in the Chimney*. |
| Separate Reality (5.12a) | 1 | Was 0: Warren Harding & Dot Pemberton's *Through the Scope* (El Capitan Meadow). |
| The Nose (5.13) | 6 | |

What to fill next, thinnest first:

- **Separate Reality (5.12a) and El Capitan Meadow.** Nothing opens there, and Warren Harding has only the Nose itself. A Harding story at the meadow (with Dot Pemberton's scope) would give the 5.12 rung and the big-wall kit something before the Nose.
- **The Cathedral Spires (5.9).** One side story. Dick Leonard, Jules Eichorn and Bestor Robinson have one or two quests each, all early; a Rock Climbing Section story (the belay practice, the 1934 register) fits here.
- **Summer lines still to write:** summit registers on the walk-up peaks (Mount Hoffmann, Clouds Rest, North Dome); the cavalry's blazes along Lyell Canyon, Echo Creek and Fletcher Creek (the Army patrolled the park from 1891 to 1913); François Matthes reading the glacial polish at Tenaya Lake and in Tenaya Canyon. Snow Creek, Upper Long Meadow, Echo Creek and Fletcher Creek still have no story.
- **People with one chain:** James McCauley, Nic Fiore, Mateo Reyes, Cobble, Marit Solberg, and Harding and Leonard as above.
- **Built areas no story sends you to:** North Dome and Eagle Peak on the north rim, Clouds Rest, Snow Creek, Tenaya Lake and Tenaya Canyon, Lyell Canyon (only walked through), Echo Creek, Fletcher Creek and Upper Long Meadow, Dewey Point and Taft Point, the Merced and Tuolumne groves, and the Wawona History Center's rooms (the blacksmith's shop, Wells Fargo, the jail). The summer chains now reach Gaylor Lakes, Mono Pass, Tioga Pass, White Wolf, the Grand Canyon of the Tuolumne, Pate Valley, Ten Lakes, McGee Lake, Sunrise Lakes and Ostrander Lake.

### Gear curve

| Route | Needs | Comes from |
|---|---|---|
| Firefall Slab (5.5) | climbing shoes, chalk bag, harness, 5 quickdraws (Wren brings the rope) | Marty Kessler (Mountain Shop) |
| Swan Slab (5.6) | nothing (top rope) | start |
| Glacier Point Apron (5.7) | rope, harness, 2 cams | + Leonard |
| Nutcracker (5.8) | rope, harness, 4 cams, 2 quickdraws | + Eichorn (Apron) |
| Higher Cathedral Spire (5.9) | rope, harness, 6 cams, 4 quickdraws, belay device | + Robbins (Nutcracker) |
| Steck-Salathé (5.10b) | rope, harness, 6 cams, 6 quickdraws, belay device | + Eichorn (Spires) |
| Astroman (5.11c) | rope, harness, 8 cams, 6 quickdraws, belay device | + Salathé |
| Separate Reality (5.12a) | rope, harness, chalk bag, 6 cams, 2 quickdraws | (already have) |
| The Nose (5.13) | 10 cams, 6 quickdraws, 2 aiders, 2 ascenders, haul bag, portaledge | + Johnson (Astroman), Robbins (Separate Reality), Harding |
| Royal Arches, Snake Dike (side) | 4 cams + 4 quickdraws; 2 cams + 6 quickdraws + belay device | (after Nutcracker) |
| Cathedral Peak | 4 cams, 4 quickdraws | (already have) |
| Lyell Glacier | + ice axe, crampons | + Muir |

The Mountain Shop and Camp 4 traders sell more of the same pieces for food (cams, quickdraws, and big-wall gear once you have aiders), but not the belay device, which opens the 5.9 tier and comes from Royal Robbins.

### Materials

| Item | From | Used for |
|---|---|---|
| Lamon apple | Lamon, Jennie Curry | Climbing food (12 energy, keeps 12 days) |
| Degnan's bread | Degnan, McCauley | Climbing food (25 energy, keeps 4 days) |
| Sourdough starter | Degnan | Jennie Curry's quest |
| Rental climbing shoes | Pickup by the Curry Village tent cabins | Marty Kessler's *Fitted Out* |
| Anderson's eyebolt | Anderson | Robbins's *Old Iron* (shown, not taken; a keepsake) |
| Model A axle | Pickup at the El Portal railyard | Salathé forges it into cams |
| Sack of flour | Pickup at the El Portal railyard | Degnan's *Snowbound* |
| Giant sequoia cone | Pickup at the Grizzly Giant, Mariposa Grove (Wawona) | Clark's *The Big Trees* |
| Spring greens | Campfire: 3 miner's lettuce + 1 wild onion (Enid Michael) | 36 energy, keeps 1 day |
| Apple bread pudding | Campfire: 1 bread + 2 apples → 2 (Degnan) | 30 energy each, keeps 6 days |
| Smoked trout | Campfire: 1 brook or brown trout → 1 (Greg) | 24 energy, keeps 30 days: summer's wall food for the Nose |
| Dry crusts | Campfire: 1 bread → 3 (Muir) | 9 energy each, keeps 30 days: bread for long trips |
| Pine nuts | Carrie Bethel, Muir | High-country food (20 energy, keeps 30 days) |

### New quest mechanics

- **Guidebook and ticks:** `Guidebook` (`scripts/story/guidebook.gd`) lists every route with its grade and gear. A step with `"unlock": "guidebook"` hands it over, and `ClimbStart` won't start a route without it. `QuestData.main_line` marks the main story. A step can also carry `gear`, `unlock`, or `items` to hand over when it's done. A shop's `talk_target` lets a quest send you to a shopkeeper.
- **`pay` step:** trade food worth `energy` when you turn it in (the soonest to spoil goes first). The Mountain Shop uses it to sell the guidebook and the starter kit.
- **Partners:** `RouteData.partner_quest` names a quest whose giver is your partner. The route only starts while that quest is underway or done (Firefall Slab: Wren's *Looking for a Partner*).
- **Bolted routes:** `RouteData.protection = "bolts"` puts a bolt every 2 moves on the line; each takes a quickdraw.
- **Seasonal quests:** `QuestData.offered_in` (season flags) limits when the giver offers a quest; none ticked means any season. Once started it can be finished in any season. Until its season comes round, the giver says the quest's `out_of_season` line instead of small talk ("Come and see me in the fall"). Hodges's *Bear Season* (fall) and Degnan's *Snowbound* (winter) use it.
- **`time` step:** talk to the giver between the hours `from` and `to` (the range wraps past midnight, so 20 to 2 is 8 PM to 2 AM). Enid Michael's dawn count and Muir's campfire use it.
- **Register notes:** a page in `RegisterPages.PAGES` can carry `history`, the Register's own note on what's documented and what the game dramatized. It shows under the page's margin notes. Every new page should have one.
- **`return` step:** done as soon as you talk to the quest giver again. It closes delivery rounds ("take bread to Leonard and Curry, then come back").
- **`hub:<id>` unlock reward:** opens a locked hub. Harding's *The Nose* uses `hub:tuolumne_meadows`.
- **Register pages and notes:** `RegisterPages.PAGES` (`scripts/story/register_pages.gd`) lists the page each finished quest writes, with margin notes added by later quests. `RegisterPages.HISTORY` holds each story's Register note, keyed by quest. When the quest finishes, the narrator announces the page and reads the note, and the journal shows the note under the page. A new page needs a note: `tests/story_test.tscn` checks this, and that Native people's notes say they're pending tribal review.
- **Story beats:** `CharacterData.story_beats` is a list of `{"after": main-line quest id, "lines": [...]}` in story order. When someone has no quest business with you, they tell you the latest beat whose quest is done, once (remembered in the save as `QuestLog.heard_beats`), then go back to their idle lines. A beat after `clark_last_page` is their epilogue. Native characters get no beats until tribal review (the test checks this).
- **Snowed-in sights:** a sight whose area is reached only from a road that shuts for the season carries `"closure"` (Gaylor Lakes and Ten Lakes: `tioga_road`). A round offers a reachable stop first, and when everything left is shut the map points back at the giver (`QuestSights.waits_on_snow`). `quest_guidance_test` needs every step's first target reachable in every season, so start such an errand somewhere that is: *No Such Address* begins at the Tioga Pass trailhead.
- **Nights out as steps:** a sight with `"night": true` and a list of `regions` is marked by a night at a backcountry camp, or a clean camp of your own, in one of them while its quest is open (`QuestSights.night`, called from `World.sleep`). Put it in a round with the places to see and the trip is one step. Never list a region where camping isn't allowed (Gaylor Lakes, Mono Pass and Tioga Pass are closed to it; `summer_high_sierra_test` checks).
- **Sights** (`QuestSights`, `scripts/story/quest_sights.gd`): a place a quest sends you to stand and look. Each entry in `QuestSights.SIGHTS` names the ability it marks, the quest, the region and the node to stand by (a sign, usually), and the HUD line; an `unlocked` step waits on the ability, with `place` and `spot` for the map. A sight can need gear in your bag (`needs`: the Maclure wants an ice axe and crampons, and says so if you come without). Several sights can make a **round** (`round`, `QuestSights.ROUNDS`) seen in any order: the quest list counts them, the map's flag moves to the next one, and the round's own ability is marked with the last. New sights also go in `WORLD_ABILITIES` in `tests/playthrough_test.gd` and `EVENTS` in `tools/pacing/pacing_model.py`.
- **Recipes from a step:** a step's `"recipes"` (recipe ids) teaches them when the step is done, so a giver can teach a dish before you cook it for them (Tie Sing's plum pudding).
- **Stoves:** `Station.station = "stove"` is a fourth kind of cooking place. The only one is the Survey's at Ostrander Lake (`SurveyStove`), open to you while Tie Sing's stories are under way and every summer and fall after White Linen on the Rim.
- **Story pickups** (`scenes/story/pickup.tscn`): a one-of-a-kind item lying in the park, picked up once and remembered in the save. Give each one a unique node name.

## Before release

- **Tribal review** is done for Tenaya, Tabuce, Lucy Telles, Maria Lebrado, and Carrie Bethel (their looks, dialogue, the acorn and pine nut practices, and the Register entries about Ahwahnee and the village sites), for the side stories that describe Native life (Hodges's *Bear Season*, Muir's *A Fire at Soda Springs*), and for the Indian Village, the Museum's weavers panel and the Ahwahnee's patterns.
- **Approved by Cory (2026-12-16):** the carved oak on the Ahwahnee's Tea Lawn (its art, its description, and Chef Marchand's lines about it in *The Chef's Larder*), and the five in the finale at the mirror: the narrator names the ones the player has met (`GuardianMirror.native_keepers_line`), and nothing is put in their mouths. Nothing else is waiting on review.
- **Verify** every character's `sources`, and fill in the blank dates (Degnan, McCauley, Tabuce).
- **Verify the side-story Register notes:** Clark in the Mariposa Grove (1857) and the start of prescribed fire in the groves (early 1970s); Enid Michael's start as a ranger-naturalist (1921) and her Yosemite Nature Notes; bear feeding shows (1920s to 1940) and the date of the last Yosemite grizzly (usually given as 1895); the Yosemite Valley Railroad (1907 to 1945, year-round to El Portal); Muir and Robert Underwood Johnson at Soda Springs (1889); the tin cup, tea, and dried bread Muir is said to have carried.
- **Verify the Lost Arrow stories:** Salathé's solo attempt and his second with John Thune (August 1946), the rope thrown over the tip by Lippmann, Arnold, Nelson and Hansen (September 2, 1946), the Lost Arrow Chimney with Anton Nelson (five days, September 1947), Dick Leonard's "nightmare of all those who have inspected it closely" (as quoted in Roper's *Camp 4*), the Peninsula Wrought Iron Works mark on Salathé's pitons, and the Salathé Wall's naming and 13 bolts (Robbins, Frost and Pratt, 1961).
- **Verify the glacier stories:** Muir's Maclure stakes (set August 21, 1872, read October 6: 47 inches at the fastest), Matthes's "little ice age" (1939, the AGU Committee on Glaciers), the yearly naturalists' surveys of the Lyell and Maclure from the 1930s, the 2012 survey that found the Lyell stopped and the Maclure still moving about an inch a day, the kettle ponds in Dana Meadows, and the Tioga-age ice crossing Mono Pass into Bloody Canyon.
- **Verify the summer chains:** the lists under "Facts to verify" in STORY.md (the Tioga mines, the canyon, the frogs and the trout). Several quotations rest on search summaries of Hubbard, Trexler and Farquhar and need checking against the books.
- **Permission:** Royal Robbins's family (he died in 2017). He has new lines in Salathé's *Five Days in the Chimney*.
- **Gravestones:** the five Native characters' stones, and the idea that they pass away in the game, haven't been through tribal review. The families of Royal Robbins and Nic Fiore (2009), who died recently, should hear about theirs before release.
- **Community review:** Tie Sing's look, lines and Register note should be read by Chinese American community historians (the Chinese Historical Society of Southern California holds the yearly Sing Peak pilgrimage with the park). Check his note against Albright and Schenck, *Creating the National Park Service: The Missing Years* (1999), ch. 7, which this pass could only read through search extracts.
- **Check the Register notes** in `RegisterPages.HISTORY` against the sources, since they're the game's statements of fact. Notes on Native people's pages go through tribal review with their pages.
- **Confirm** the Royal Arches first-ascent party: Bestor Robinson's side story names Ken Davis as the third climber, and other accounts name Hervey Voge. The Register note names only Harris and Adam until that's settled.
- **Confirm** the Firefall's origin story (McCauley's family is the usual account, and it's told several ways).
