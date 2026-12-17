# Story: The Guardian's Register

This is the narrative frame for [docs/DESIGN.md](docs/DESIGN.md), which covers climbing, gear, food, and real geography. DESIGN.md sets the mechanics, and this file sets the story.

## Premise

In 1866, California named Galen Clark the first **Guardian of Yosemite**. In this game there has been a Guardian ever since, in one shape or another, and now there isn't: **the Guardian of Yosemite, the one for now, has gone missing.** Nobody has seen them in a long while, and their camp under Lamon's apple trees is standing empty when the player pitches a tent in it.

On the player's first morning, Clark tells them so and gives them a battered logbook, the **Guardian's Register**. His instructions are simple: go meet the people of this place, listen, write down what they tell you, and ask after the Guardian. Everyone who ever had a hand in making the valley a park is worried, and somebody must have seen something.

The player camps at the Lamon Homestead and sets out across Yosemite. Everyone they meet is a real person from the park's history: Ahwahneechee and Paiute people, settlers, rangers, naturalists, and climbers. These people share their stories and teach the player what they know. As the player earns their trust, they hand over the gear that gets the player up the walls and into new parts of the park.

The Register fills up as the game goes on. It starts as Clark's book, and by the end it holds many voices, some of which disagree with each other. The player comes to understand that no single person was ever the valley's guardian. It was always many people, and many of them were never asked to write in the book.

The search is the spine of the story, and its answer is the ending: the player is the missing Guardian (see "The missing Guardian" below).

## The shape of the year

The search takes one year, and the calendar gives it its acts. The game shows them as chapters, each with a title card when its first quest is taken on (`Chapters`, `scripts/story/chapters.gd`), and the Journal names the chapter above the story's next step:

1. **Arrival** (spring): Clark's Register, the guidebook, the first tick.
2. **The Rim** (spring): the Rock Climbing Section's rope, and the Apron to Glacier Point.
3. **Domes and Walls** (spring into summer): the Spire, Sentinel, Nutcracker, Astroman, Separate Reality.
4. **The High Country** (summer): Muir's Cathedral Peak and the Lyell ice, the press book's alpine pages, and the Guardian's Rounds of the High Sierra Camps. Muir takes anyone who has climbed the Spire, so the first summer is his.
5. **The Nose** (fall): Tabuce's acorns, the chuckah, and the last tick in the guidebook.
6. **The Last Page** (fall): the Register goes back to Clark.
7. **The Lost Guardian** (fall): the cave.
8. **The Guardian's Year**: the second year, one arc a season.

Before 2026-12-16 the high country came after the Nose. The Nose waits on fall acorns and the camps shut on Fall 10, so the cave could not open before the next summer: the pacing model had the main story stand still for about 84 days before its ending, and for the whole first summer. Now the ending lands in the first fall. Either order still works: a player who climbs the Nose first finds Muir as before, and the last page waits on both.

## The story tree

The search for the lost Guardian is the **trunk**: it starts with Clark's Register on the first morning and ends in the cave under the Royal Arches. Four **branches** grow off it, and each one feeds the trunk with sightings of the missing Guardian (`StoryTree`, `scripts/story/story_tree.gd`):

- **Climbing**: the guidebook's tick list, which tells the history of Yosemite climbing route by route, from Firefall Slab to the Nose and the Lyell ice (`QuestData.main_line`).
- **Naturalist**: the press book and the field log, plant by plant and animal by animal, life zone by life zone (`QuestData.press_line`).
- **Camera**: Ansel Adams's camera and his shot list (the `ansel_*` quests).
- **Backcountry**: nights out, the wilderness and the High Sierra Camps (`StoryTree.BACKCOUNTRY`).

The trunk has beats of its own, all Clark's: the Register (*The Guardian's Register*), *Something Behind the Ahwahnee* just after the first climb (he sends the player to find "something" in the talus behind the Ahwahnee without saying what; they find a cave stacked shut with stones; he tells them people have long said the Guardian never left but sleeps somewhere in the rocks of Yosemite, and sends them back to try to get in; the stones won't give, and he says maybe if they knew more about the Guardian they'd find the way, and to go and ask), *Asking After the Guardian* once the player has stood on the rim (he sends them to the first witnesses, Lamon, Jennie Curry and Enid Michael, and then names the four ways the Guardians before him went), *Under the Arches* once the Nose is climbed and he has told them about the tin box (look at the gap, don't go in), *The Guardian's Rounds* to the High Sierra Camps, *The Last Page*, and *The Lost Guardian*. The cave needs what `lost_guardian.tres` requires: the climbing branch (through the last page), the full press, and the Rounds. The camera stays optional, but its sightings are read back in the cave like the rest.

The Journal's Quests tab shows the tree: the trunk on top (its step now, and a checklist of what the cave still waits on), then each branch with its own next step. When the last page is written, the narrator says what the cave still waits on and who has it, so the end of the book is never a dead end.

Beside the Register runs a second book. Early on, **Enid Michael**, the ranger-naturalist who keeps the Museum's wildflower garden, hands the player an old **plant press** that came with a stack of bare sheets, each labeled "Collected for the Guardian of Yosemite." Nobody knows who that Guardian was, and Enid suspects the labels mean the one who's gone missing. Filling the press book, plant by plant, for the park's naturalists and rangers is the game's second storyline, and it carries the same mystery to the very end, where the player finds out the Guardian is themselves.

## The missing Guardian

Every historical person in the game kept the valley for a while, and each had a hand in making the park it is today: Tenaya's people, who lived in Ahwahnee and cared for it long before 1851; Clark, who held it under the 1864 Grant; Lamon's orchard, McCauley's trail, Anderson's line up Half Dome; Degnan's bread and Curry's tents, which let ordinary people come and stay; Muir's writing, which made it a national park; Hodges and Enid Michael, the first women rangers and naturalists; Ansel Adams's photographs; the Rock Climbing Section's ropework, Salathé's steel, Harding's Nose, Robbins's clean climbing, and Johnson's solo. The player is meeting the valley's **keepers through history**, and all of them are worried about the same thing: who looks after it now?

How the game carries this:

- **Clark's opening** (`clark_register`) says the Guardian is missing and sends the player out to ask.
- **Each keeper's first quest** has one worried line, in their own voice and from their own era. Lamon says the player is camped on the Guardian's old spot, Curry has kept them a tent since 1899, Harding says nobody's the Guardian till somebody does the job, and Beverly Johnson says to look for the work, not the person.
- **Sightings.** As the tick list climbs, people pass on what they've heard about the Guardian, and each sighting is something the player just did: a speck on the Apron at sunrise (Lamon), someone walking up to the rim without the trail (Curry), a Nutcracker ascent that left no scratch (Degnan), an axle taken and nothing else touched (Hodges), a figure in one of Ansel Adams's negatives he can't quite make out ("It looks a bit like you"), a headlamp on the Nose (Marty), a climber on the Lyell ice whom Muir's sheepherders take for the Guardian. They're story beats, and the Journal keeps them all under "The missing Guardian" (`GuardianSearch.SIGHTINGS`), so a player who walks past one can still read it.
- **The keepers' timeline.** The Journal lists every Register character the player has met, in the order they had a hand in making the park, each with one plain sentence of what they did (`CharacterData.legacy` and `legacy_year`). These are facts, like the bio, not dialogue. Native people's entries are marked as placeholders pending tribal review.
- **The case board.** The Journal puts the sightings and the press book's clues on one page, with a blank for each one still to come, so the mystery is something the player watches build. The last four sightings come from the press book's walk and the last page: a snow plant drawn and never picked (Jennie Curry), a figure in the Tuolumne heather (Ansel Adams), the Register carried the length of the valley (Wren), plants pressed and never signed (Bridget Degnan). The gap in the talus changes as they come in: cold air, then frost, then a glint when Clark sends the player in.
- **Clark's own search.** Clark doesn't only send the player out and wait. After the rim he has them ask the first witnesses what they saw (*Asking After the Guardian*), his beats after the first tick, Salathé's axle and the Nose come back to the Guardian, and once he has told them about the tin box he sends them to look at the gap, not into it (*Under the Arches*).
- **The gap** only talks of a tin box once Clark has: it stays two fallen blocks until *What Grows Under the Giants*.
- **The cave.** The mirror reads back the sightings the player actually has, a line for each branch ("On the walls: ...", "In the press book: ...", "Through the lens: ...", "In the backcountry: ..."), then "Every sighting, the whole time" (`GuardianMirror.read_back`, with each sighting's few words in `GuardianMirror.SHORT`). Only the people the player has met speak in the gathering. Clark ends it: they were all looking for the Guardian, and the player was the one doing the looking. The closing line tallies every branch the player walked.

Native characters can be given new lines, sightings and worried lines included (Cory, 2026-12-16), written with the care in "Cultural review & rights" below.

## The timeline: a timeless valley

People from 1851 to the 1970s share a single season. Tenaya, John Muir, Dick Leonard, and Warren Harding are all in the valley at once, each living in their own era: their own clothes, their own tools, their own concerns. The game never explains this. There's no time travel, magic, or ghosts. It's a storytelling convention, like a museum where every exhibit is alive.

Rules that keep this honest:
- **Everyone is equally "out of time."** Native people are never presented as spirits, memories, or a vanished people while settlers and climbers are presented as real. Everyone is a living person going about their work.
- **People speak from their own era.** Muir doesn't know about the Nose, and Leonard doesn't know about cams. When the player gets gear from someone, it's described as "what they can spare from their kit." The game simplifies gear to its modern version so the mechanics stay clear.
- **Every story has a source note** that says what really happened and what was dramatized, with sources. It's for writers and fact checks only: players never see it (Cory asked for the "Dramatized: ..." lines to be taken out of the game, 2026-12-01). When a quest writes a page in the Register, the narrator says so ("New in the Register: a page from Dick Leonard.") before the rewards. The notes live in `RegisterPages.HISTORY` (`scripts/story/register_pages.gd`): documented dates and events first, then what's dramatized. Living people aren't named in them, and notes on Native people's pages say they're placeholders pending tribal review. `tests/story_test.tscn` checks that every page has one.

## Tone

Cozy, curious, and grounded, with real awe at scale: a tent at dawn under Half Dome, a night on a portaledge on El Cap. Walking, gathering, cooking, climbing, and listening are all ways of learning the valley. Hard history is told plainly and never played for drama.

## The player

A newcomer with a tent and a pair of approach shoes, pitched in the missing Guardian's empty camp. They have no special heritage, and nothing marks them out except a willingness to show up, carry things, and listen. That willingness is the whole of the reveal: they become the Guardian by doing the work, and find out at the end that the Guardian everyone was looking for was them. At first they treat the Register as a checklist of people to meet. Over time they learn that each story belongs to the person telling it, and that some people will choose not to share theirs.

## The main storyline: the tick list

The player's way through the story is the **climbing guidebook**. Clark's first errand sends them to the Mountain Shop in Curry Village. The clerk, Marty Kessler, has them fetch the new printing from the Registration porch and trade food for a guidebook listing every route, its grade, and the gear it takes. Then Marty fits them with a starter kit (climbing shoes, a chalk bag, a harness, and five quickdraws) in exchange for food and a pair of lost rental shoes, and sends them to Wren Alvarez, a new hire looking for a climbing partner. Wren belays the player up **Firefall Slab**, a bolted route on the Glacier Point Apron, and that's the first tick. A route counts only when the player tops it out and ticks it. Every main-line quest after the shop errands ends on a tick, and the person who gave the quest hands over the next piece of gear when they hear about it. The ticks climb the Yosemite Decimal System one grade at a time, so the player feels themselves getting stronger, and they come in the order of the Valley's climbing history, so the player climbs through it era by era (`ClimbHistory`, shown in the Journal under the guidebook as each era is told):

- **Today's school.** Firefall Slab (5.5) with Wren, who also hands over a belay device: everybody uses one now.
- **Ropes Arrive, 1931 to 1936.** Dick Leonard and the Sierra Club's Rock Climbing Section learn the belay: Swan Slab (5.6), then Jules Eichorn's friction on the Glacier Point Apron (5.7), then the Section's great climb, Higher Cathedral Spire (5.9, 1934), with Bestor Robinson's side of the story. The Royal Arches (1936) opens here as a side story.
- **Hard Steel, 1946 to 1950.** John Salathé forges pitons that don't bend, and climbs start to last for days: the Steck-Salathé on Sentinel Rock (5.10b).
- **The Big Walls and A Question of Style, 1957 to 1970.** Royal Robbins tells of Half Dome's face (1957) and sends the player to hear Warren Harding on the 1958 siege of the Nose; Robbins answers with his own one-push ascent in 1960. Snake Dike (1965) opens here as a side story.
- **Climbing Clean, 1967 to 1972.** Robbins hands over a set of nuts for Nutcracker (5.8), climbed clean. It is the one step down the scale, on purpose: an easier route climbed a new way, because pitons were scarring the cracks.
- **Free Climbing, 1973 to 1978.** Beverly Johnson sends the player up Astroman on Washington Column (5.11c), the old aid line freed in 1975, then Separate Reality (5.12a, 1978), and hands over the first spring-loaded cams.
- **The Nose, Free.** Warren Harding's Nose of El Capitan, climbed free (5.13 on the game's ladder; the real free grade is 5.14a, first done in 1993). Everything the player learned goes up it with them.

Rack rewards follow the eras: the Section's pieces are described as pitons and carabiners from Munich, Salathé's as hard steel, Robbins's as nuts, Johnson's as the new cams; the game counts them all as one rack. In the first summer, between the Valley's ladder and the Nose, comes the high country: Cathedral Peak (Muir, 1869, the "Before the Rope" era) and the Lyell Glacier, where the grade matters less than the altitude. Royal Arches and Snake Dike are side stories, classics off the ladder. The full chain is in [docs/CAST.md](docs/CAST.md#quest-chains). Side stories (the people who aren't on the main line) come alongside it.

## The second storyline: the press book

The **plant press** is the other way through the story, and it runs beside the tick list from the first chapter. Enid Michael gives it to the player at the Museum garden in Yosemite Village (she goes up to Sentinel Dome once the way to Glacier Point is open). With it, the player can press a sprig of any of the park's plants: 124 real species, from redbud and buckeye at El Portal to white heather at Tuolumne, each common, uncommon, rare or very rare. The rarest (orchids, the snow plant, and plants that grow in Yosemite and almost nowhere else) grow in a single patch, and the player sketches them rather than picking. Each grows where and when it really does, in the same spots every day, and a plant not yet in the book glints so it stands out from the scenery.

The rules are Enid's, and they're the park's: collecting takes a permit (the player works under hers), you take one sprig and leave the plant, and some plants you only draw. The snow plant is protected, so the player sketches it.

Naturalists and rangers ask for plants, the way climbers ask for ticks: Enid Michael, Ranger Clare Hodges for her station herbarium, Galen Clark for the big trees, and John Muir for Cassiope. Each quest sends the player to a different life zone, so the press book is also a walk up the mountain: foothills, Valley floor, sequoia grove, rim, and high country. The chain is in [docs/CAST.md](docs/CAST.md#the-press-book).

**The transect.** The naturalist line is built on a real survey. From 1914 to 1920 **Joseph Grinnell** of the Museum of Vertebrate Zoology and his crew (Tracy Storer, Walter Taylor, Joseph Dixon, Charles Camp) walked a line from the San Joaquin foothills over the park to Mono Lake and logged every animal by height, in C. Hart Merriam's life zones; in 1910 Grinnell wrote that the notes might be most valuable a century on, and the Grinnell Resurvey (2003-06; Moritz et al., *Science* 2008) found about half the small mammals had shifted, mostly uphill. The game uses his zones as its spine (`Naturalist`, `scripts/story/naturalist.gd`): every plant and animal has one, shown with its modern name on its journal page (Upper Sonoran or foothill woodland below about 3,500 ft, Transition or lower montane to 6,000, Canadian or upper montane to 8,000, Hudsonian or subalpine to 10,000, Arctic-Alpine above timberline), and both the Press Book and Wildlife tabs keep a tally for each zone. Grinnell appears at the Museum early and at Soda Springs later, and asks for the field log the way Enid asks for plants:

1. **The Field Notebook** (after Enid's press): six Valley animals, an acorn woodpecker among them.
2. **Up the Transect** (after Hodges's canyon and Enid's rim): an animal from the foothills, the fir forest and the lodgepole country, fourteen in all.
3. **Above the Trees** (Enid, after Muir's Cassiope): sketch four alpine plants and spend a night at Vogelsang High Sierra Camp.
4. **A Century Hence** (Grinnell, after Cassiope): log a pika and an alpine chipmunk above the trees, with a night at Vogelsang; he tells what the Resurvey found.

**The Full Press** then needs both: thirty plants, three from every life zone. So the press book now runs through the High Sierra Camps, and the finale waits on the whole mountain, foothills to the passes.

**The lost Guardian.** The press's old sheets are bare, but each carries the faint outline of a plant, and the player's specimens fit them. Each press-book quest adds a clue (the Journal's Press Book tab keeps them): Hodges's files hold every Guardian the State named from 1866 to 1906, and the sheets belong to none of them; the labels name places from El Portal to the Tuolumne; Clark remembers a tin box in a gap in the talus under the Royal Arches that he never felt was his to open. When the book is full, every outline has been filled by the player's own hand, and one sheet is left with no outline at all.

Nothing in this is magic (see "The timeline" below). The sheets are a list: walk the whole park with a press and these are the plants you'd bring home. Who left them is never said.

## Story arc

The chapters follow DESIGN.md's gear tiers. The seasons pace the story: acorns drop in fall, and snow closes the high country in winter.

The full cast (who lives where, with sprites) and every quest chain, with the gear and materials each one trades, are in [docs/CAST.md](docs/CAST.md).

### 1. Arrival: the Valley floor (Tier 0, Spring)

- **Galen Clark** gives the player the Register and his own account of the 1864 Yosemite Grant: Lincoln signing the valley and the Big Tree Grove over to California "for public use, resort and recreation," and the State making him Guardian two years later. Then the news: the Guardian for now has gone missing, and everyone is worried. He asks the player to ask after them, and to write down who told them each story, not just what.
- **James Lamon**, whose cabin and apple orchard became the player's camp, tells how he settled in the valley in the late 1850s. His old log cabin still stands on the Guardian's spot, empty and leaky, and becomes the player's home as the keepers fix it up.
- **Tenaya's** story comes early and is told plainly. The Ahwahneechee were living in Ahwahnee when the Mariposa Battalion entered it in 1851, and they were forced out. The Grant was signed 13 years later. Clark's first pages leave this out, and noticing that gap sets the direction of the game.
- **Tabuce (Maggie Howard)** teaches the player to gather acorns, build a chuckah, and prepare acorn food. The skill starts now but pays off in the fall (quests: *Acorns for the Winter*, *The Chuckah*).
- At the Mountain Shop the player earns a guidebook and a starter kit, and leads **Firefall Slab** with **Wren Alvarez** on belay. Marty and Wren are invented shop staff, not historical figures: they never appear in the Register.
- The player boulders at Camp 4 and climbs Swan Slab, where **Dick Leonard** belays them from above.

### 2. The rim: Glacier Point (Tier 1, late Spring)

- **Dick Leonard, Jules Eichorn, and Bestor Robinson** of the Sierra Club Rock Climbing Section teach the player to belay. Then they hand over a rope and 2 cams (quest: *The Rock Climbing Section*).
- The **Glacier Point Apron** leads up to the rim.
- At the top: **David and Jennie Curry** and the Firefall (which ended in 1968). People in the game disagree about whether it was a wonder or a spectacle, and the game doesn't pick a side.
- **Clare Marie Hodges**, Yosemite's first woman ranger (1918), and **Enid Michael**, a naturalist who teaches which plants can be gathered and which should be left alone.

### 3. Domes and walls: 5.8 to 5.10 (Tier 2, Summer)

- **Royal Robbins** and the clean-climbing ethic ask whether you can climb without damaging the rock. He sends the player up **Nutcracker** (5.8) with nothing but removable protection, explains how the decimal grades were worked out, and gives them more cams and a belay and rappel device.
- **Higher Cathedral Spire** (5.9), the Rock Climbing Section's 1934 route.
- **John Salathé's** own route, the **Steck-Salathé** on Sentinel Rock (5.10b).
- **The Lost Arrow** is Salathé's side story at this rung: the spire his hard steel was made for, seen from Yosemite Point (see "Up the gear ladder" below).
- **Royal Arches** and **Snake Dike** are side stories: long, easy classics off the ladder.
- **George Anderson** drilled his way up Half Dome in 1875. His story is about the marks people leave: bolts, cables, trails, and place names. Snake Dike tops out on the summit itself, and once Ranger Hodges has sent you on **your first night out** in Little Yosemite Valley (a wilderness permit, a bear canister, and a bear in the night), Anderson sends you up the cables that follow his eyebolts, and Ansel Adams sends you to the Diving Board to see the face in the light he photographed.

### 4. The big walls: 5.11 to 5.13 (Tier 3, Summer into Fall)

- **John Salathé**, the blacksmith who forged hard steel pitons.
- **Beverly Johnson**, the first woman to solo El Cap (1978), teaches self-reliance. She sends the player up **Astroman** (5.11c), then gives them ascenders and a portaledge.
- With the ascenders and the portaledge in hand, Salathé tells **Five Days in the Chimney**: the Lost Arrow Chimney of 1947, the Valley's first climb of many days, done with neither.
- **Royal Robbins** sends them out a roof: **Separate Reality** (5.12a).
- **Warren Harding** and the Nose (1958). He hands over aiders and a haul bag and makes the case for fixed ropes and siege tactics. Then he dares the player to climb it free, at 5.13.
- Climbs that last several days make food matter. The acorns stored in the chuckah in fall become the acorn cakes that get the player up the wall.
- **Lucy Telles** at the Yosemite Museum, with her weaving and the work of feeding a family.

### 5. High country: Tuolumne and Mono Lake (Tier 4, the first Summer, before the Nose)

- **John Muir** on Cathedral Peak (1869), which he called his first time at church in California, and the living glaciers he found: he staked the Maclure ice in 1872 and watched it move, against Josiah Whitney's claim that the Valley floor simply sank. He came up that first summer with a sheep drive, and says so. He gives the player an ice axe and crampons. Once the player has been up Anderson's cables, he sends them back up Half Dome at sunrise (*Above the Clouds*): he followed Anderson's rope in November 1875, and the morning after a night at Little Yosemite the Valley lies under a sea of cloud with the player's shadow out on it in a glory. His Register page admits what he didn't see, and its note says plainly that his writing often dismissed Native people.
- **François Matthes** gives the ice axe and crampons a second job. **An Inch a Day** sends the player back onto the ice to sight along Muir's stake line on the Maclure, and **The Little Ice Age** round Tioga Pass, Gaylor Lakes and Mono Pass to see what the old glaciers left (see "Up the gear ladder" below).
- Over the crest are the **Mono Lake Kutzadika'a** and Paiute trade routes, with pine nuts carried over the passes. **Carrie Bethel's** weaving shows that the valley was always connected to places far beyond it.
- **Maria Lebrado (Totuya)**, Tenaya's granddaughter, returned to the valley in 1929 and identified the village sites. Her story is the emotional turning point: the record gets corrected by the people it left out.

### 6. Return: the last page (Fall)

The player brings the Register back to Galen Clark and sees how the book has changed: Clark's single account has become many voices that don't always agree. It includes stories told in full, stories told in part, and blank spaces for the stories people chose not to share.

Clark's last talk is personal: he came up into these mountains in 1856 expecting to die of his lungs, lived another fifty years, and spent them thinking he was the one looking after the place. He sends the player to ask Tabuce and Maria Lebrado whether they want anything written, and both ask for blank pages.

The player adds one final entry of their own and can choose what it says: every voice they heard, a thank-you, the tick list, or a blank page like the ones Tabuce and Maria Lebrado asked for. Clark leafs back through the book (how many pages, in how many hands, with Tenaya's still at the front), hands it back ("when you read it, start at the front"), and the season turns. Looking after the valley doesn't end, and it was never one person's job. The Register is finished, but a closing line says the press's old labels are still unanswered.

### 7. The missing Guardian (the ending)

The finale opens only when **both** storylines are done and the Guardian's rounds are walked: the last page is written, Enid Michael has seen the full press, and Clark has read the five pages from the High Sierra Camps (see "The Guardian's Rounds"). Clark then says what he thinks ("I don't think that Guardian was ever lost. I think nobody had got there yet") and sends the player to the gap in the talus under the Royal Arches, behind the Ahwahnee. Until then the gap is there to look at, and shut: Clark walled it up himself long ago, stone on stone, to keep it for whoever had done the walking, and it stays stacked shut (in the open world too: a story lock isn't an area lock) until he sends the player in. In the finale's intro he says he has set the stones aside, and they sit in a cairn by the mouth (`GuardianGap`).

The cave is the story's first mystery, and Clark's to reveal: the player finds it in the first day or so (*Something Behind the Ahwahnee*), and can't get in. He lets them think the stones are the Guardian's doing; in the finale he owns up that he walled the gap himself, to keep it for whoever had done the walking. The way there is foreshadowed. Once Clark has told the player what's said of the cave, people talk of the Guardian living in a cave somewhere in Yosemite. Most say it's in the talus behind the Ahwahnee, and that something comes down at night for the kitchen's scraps, but nobody's sure. The talk grows with the gap: then it's stacked shut with stones and "opens when the work's done," then there's frost on the stones and it's nearly time. It comes through everyday talk, passersby on the trail, and a few quests (the chef's larder hints at the talus behind the hotel; Clark's grove sprigs and Under the Arches), and stops once Clark sends the player in (`CaveRumors`). Nobody but Clark speaks of the tin box, and the Native characters get no new lines until the tribes have read them.

Inside is a small cave, a tin box, and the last sheet from the press. It has no plant and no outline: where the specimen should be, the sheet is cut away, and behind it hangs a looking-glass. The player leans in to read the collector's name and sees their own face. The looking-glass says it plainly: that is the specimen, and the Lost Guardian of Yosemite is the player. Every sighting the keepers passed on comes back to them too: the speck on the Apron, the clean Nutcracker, the headlamp on the Nose. They turn around, and everyone from the story is standing in the cave behind them. Clark says it: it was you all along. They were all looking for the Guardian, and the player was the one doing the looking. The quests were never a test. They were the work, and the work is what a Guardian is.

How this sits with the rest of the story: the player finds out they are the Guardian by doing what everyone in the book taught them, so the title is something the valley's people hand over, not something an outsider claims. Clark's own lesson stands (nobody guards the valley alone), and the finale's Register note says plainly that the lost Guardian, the cave and the mirror are invented, and that the valley has been looked after by many people before, during and since, the seven associated tribes first among them. What Native characters say in the gathering, and whether they are in it at all, is a placeholder pending tribal review, like the rest of their dialogue.

Then everyone walks the player home, and there's a supper round the fire at the camp under the oaks, where a sign has gone up: the Guardian's camp. Each guest has one thing to say. When the player turns in, the credits roll. Native characters are in the cave, as before, but the supper is a scene the game invented, so they aren't put in it: whether and how they'd be part of it waits on tribal review.

Afterwards the valley stays open: the tick list and the press book can still be finished, Clark calls the player Guardian, and the people they met still have things to say.

### 8. The Guardian's Year (after the ending)

"Looking after the valley doesn't end" is a line the game can play, not only say. After the mirror comes a second year in which the player does the Guardian's work, one arc a season, and each one ends with a change on the map that stays. The work is the kind the park's crews and volunteers really do, and the people who ask for it are the ones whose own work it echoes:

- **Spring, trail crew.** George Anderson, who drilled his way up Half Dome, hands over a rock bar: the snowmelt has washed out the lowest steps of the Mist Trail. Resetting them is a short timing minigame (pry, lever, drop it square). The Register note is about the Civilian Conservation Corps, whose crews built and rebuilt many of the park's trails in the 1930s, and the trail crews who still set those steps by hand.
- **Summer, Cook's Meadow.** Enid Michael has the player pull Himalayan blackberry, bull thistle and velvet grass, telling each from the native plant the press book taught them, and rope off the shortcuts walkers have worn across the wet ground. The meadow greens up the next season.
- **Fall, fire in the big trees.** Clark's own Register page from 1857 says few young sequoias come up in the Mariposa Grove, and he could never say why. Now he can: they need fire. He spent years putting fires out there, and says that other people here knew better long before he came. The player clears the fuel from round the giants and lights a slow burn, and the next spring sequoia seedlings come up in the ash. The people who lived here burned these woods and meadows long before the park; the Register note says so, and that how the game tells that history waits on tribal review. The game doesn't speak for them here.
- **Winter, the bear boxes.** Ranger Hodges sets steel food lockers at the Valley's campgrounds, where the last campers of the year leave coolers out. It builds on her fall Bear Season and the bears that wander the map.

With the four done, Clark has one more talk ("None of it stays done"), and the player's own page goes in the Register. Wren, Ansel Adams, Muir and Jennie Curry each notice one of the arcs. Nobody Native has new lines in the year: the same rule as the rest of the game.

### Between the chapters: story beats

People don't only speak when they have a quest. As the main line moves on, the people the player keeps passing react to it, once each, before going back to their usual lines (`CharacterData.story_beats`; only the latest piece of news is told, so someone who rushes ahead never hears stale news). Galen Clark, at the homestead gate, carries most of these: he reacts to the guidebook, the first tick, Glacier Point, Robbins's "leave no mark" (his own name is on Mount Clark, though every peak had a name before the surveyors), Salathé's steel, the Nose, and the return from the glacier, where he reminds the player that not everybody walks up to the gate. The climbing mentors, Wren, Marty, Lamon, Jennie Curry, Bridget Degnan, Hodges, Ansel Adams, and Muir also have beats, among them the sightings of the missing Guardian (see "The missing Guardian" above), and after the last page everyone who isn't waiting on tribal review says goodbye in their own voice (the naturalists, Ansel Adams, Anderson and McCauley included), so the whole valley acknowledges the ending. After the finale, the people closest to the press book (Enid Michael, Ranger Hodges, Muir, and Wren) react to the mirror. Native characters have no story beats yet: any new lines for them wait on tribal review.

For a player who climbs the Nose before going up to Tuolumne, the story can't move between the two: the Tioga Road shuts on Fall 23 and opens on Summer 1. So Clark keeps it warm (and in the first spring and summer he sends everyone who has climbed the Spire up to Muir). A story beat can be seasonal (`"in"`, season flags, and `"until"`, a quest), told only once the person's real news has been heard: in winter Clark says Hank Lyle's packers are down with a tale about the camps out past Tuolumne that he won't spoil secondhand, and in spring that the first mule string goes up on the first of summer. It pays off in *The Guardian's Rounds*. Nobody names the camps' rounds before then. In winter the stacked-shut gap gives itself away the other way round: snow everywhere in the talus but on the stones, and the gap breathing mist, because a cave stays warmer than the snow.

The answer is the cave's to give. Early witnesses don't tell the player it was them: Lamon told Clark about the speck on the Apron and "he only smiled", and the Guardian's camp was empty that same morning. Ansel's "it looks a bit like you" is the first crack, and Muir's sheepherders nodding "as if that were the same thing" the last before the mirror.

Back from the glacier, Clark doesn't go quiet if the last page is still waiting on someone. He names who hasn't been heard yet, one at a time: Tenaya, then Maria Lebrado, then Lucy Telles (`QuestData.waiting_on`). These are Clark's words about them, not theirs, and he asks whether they *want* to talk, never assumes it.

### Ansel's camera

Ansel Adams's line in the story has always been that he photographs the valley and leaves the people out, and that the Register doesn't. The camera turns that round, and his branch off the trunk follows his own life outward from the Valley floor to the wilderness:

- **The Box Brownie** (any time after Clark's Register): he lends the player the camera his parents gave him in 1916. "The rest is light, and light is mostly waiting."
- **A Portfolio** (8 pictures off his list) and **The Back Wall** (18): the list of pictures is a collection like the press book and the field log, but it asks for something those don't: being in the right place at the right hour.
- **Across from Half Dome** (the Apron climb to the rim), then **Monolith**: after the first night out, the player stands on the Diving Board in the hour of afternoon light and photographs the face, as he did in 1927 with one plate left.
- **The High Trip** (summer or fall, after Monolith and the portfolio): he has been the Sierra Club's High Trip photographer since 1928, and sends a box of glass plates up on Hank Lyle's mule string to Glen Aulin. With it come the back pages of his list: eleven Wilderness pictures, each a riddle with no place name ("the peak at the middle of the park, standing in a lake under its own face"), so the player has to work out where to go. Four finish the quest. Every High Sierra Camp has one, and so do Tenaya Lake, Clouds Rest, Little Yosemite, the Cathedral Lakes, the Lyell Fork and Donohue Pass. "It's very hard to fight for a place you've never seen."
- **Sunrise at Sunrise** and **High Country Light** (the Lyell Glacier) send the player back up for light.
- **Sierra Nevada: The John Muir Trail**, the branch's last story: his 1938 book for Walter Starr, which went to Washington and helped make Kings Canyon a park. The player photographs the park's stretch of the trail (Liberty Cap, Long Meadow, the Cathedral Lakes, the Lyell Fork and Donohue Pass, in any order, in any number of trips), and mails the prints to the Secretary of the Interior from Michael Kochakji's counter at Tuolumne. Ansel hears the President kept the book. "A photograph can't look after a place. All it can do is make somebody who's never been there want it to still be there. Then somebody has to go and do the looking after." His print of the player's own Donohue Pass goes on the cabin wall, and Ranger Hodges hears a Guardian sighting: someone mailed the whole trail to Washington, and signed none of it.

It's a branch, never needed for the tick list or the finale. Nothing on the list is of Native people or their places as such, and the portrait line takes anyone who's about. The README's Photography section has the rules.

### Into the wilderness

Nearly 95 percent of Yosemite is designated wilderness, with no roads in it, and the backcountry branch is Ranger Clare Hodges's: a way of walking into it, one permit at a time, with the High Sierra Camps on the way.

- **The First Night Out**: a permit, a bear canister, and a night in Little Yosemite Valley.
- **Leave No Trace**: Marty fits a pack, and the player can make camp anywhere, off the trail and back from the water, or wake up beside a wilderness ranger.
- **The Patrol Log** and the other High Sierra Camp stories below, and Muir's **Above the Clouds** on Half Dome.
- **Happy Isles to Donohue Pass**, the branch's last story: a permit for the whole of the John Muir Trail in the park, about 37 miles. The walk starts at Happy Isles and moves on one stretch at a time (`ThroughHike`): Little Yosemite, then Sunrise or Merced Lake, then Cathedral Lakes, Tuolumne Meadows or Vogelsang, then Lyell Canyon and the pass. A drive up the Tioga Road skips nothing. It asks for two nights out on the way, in a camp the player would show a ranger or a bed at one of the canvas camps. In pieces is fine; in one go, never a morning under a roof of the player's own, Hodges stamps the permit in gold. On the pass, the park ends and the Ansel Adams Wilderness begins, and Hodges talks about the Wilderness Act: a place where people are visitors who don't remain. The stamped permit goes on the cabin wall, and Jennie Curry hears a packer's sighting of a walker on Donohue Pass at sunrise who'd come all the way from Happy Isles.

The two branches meet on the trail: one walk can make Ansel's book and Hodges's permit both, but neither asks for the other. Their sightings go at the end of `GuardianSearch.SIGHTINGS` (with a few words each in `GuardianMirror.SHORT`), so the cave's mirror reads them back with the rest, under the camera and the backcountry (`StoryTree`).

### Wren's own story

Wren Alvarez is the player's first partner, and the one friendship the game opens on day one. She has a story of her own, in three side quests that run beside the tick list (invented, like Wren; Marty Kessler and Jo Tolliver have parts in it). Its question is the one the cave answers for the player: what makes someone good at looking after other people up here?

- **With a Form.** Wren applies to guide for the climbing school and needs two references. Marty signs (he checks every rope she brings back twice, and has never found a thing wrong with how she treats her gear, or her partners). Jo won't sign for a good climber, because everyone here is one: she signs for the ones who know when to turn round. Wren's answer ("when I'm scared and pretending I'm not") is the whole job in one sentence, Jo says.
- **First Client.** The guide list goes up in spring, and the player is her first client, as she promised. Then her first real one wants Nutcracker, the thunderheads build, and she turns him round below the mantel. He wants his money back and writes to the school. Marty tells the player; Wren thinks she's a good climber and a bad guide.
- **Swinging Leads.** Jo has never once had to fetch somebody who turned round ("the ones who turn round walk home"), and she wrote to the school as well. Wren and the player climb Royal Arches together, lead for lead, nobody the client. On top, Wren says yes to the school. Her old chalk bag goes on a peg at the Guardian's camp, beside a hook for the player's.

Afterwards she, Marty and Jo talk about her guiding, and at the supper after the cave she comes as a guide. It mirrors the main story on a small scale: the Guardian turns out to be whoever does the work, and the guide turns out to be whoever walks people home.

### Up the gear ladder: the Lost Arrow and the Little Ice Age

Two chains fill the rungs of the gear ladder that had the least to do: the climbs between Hard Steel and the Nose (5.10b to 5.12a), where four side stories opened across five main-line climbs, and the rung after Muir's glacier, where the ice axe and crampons opened one route and nothing else. Neither is needed for the tick list or the cave. Both send the player to built places no story had a reason to visit: Yosemite Point, the Maclure ice under Donohue Pass, Dana Meadows at Tioga Pass, Gaylor Lakes and Mono Pass. Each place is a sight (`QuestSights`): walk there, stand by the sign, and it's seen.

**John Salathé and the Lost Arrow** (two side quests; Dick Leonard and Royal Robbins have parts).

- **The Lost Arrow** (after Hard Steel). Salathé sends the player up the Yosemite Falls Trail to look down on the spire from the rim. Back at Camp 4 he tells August 1946: two partners who didn't come, the rope down to the notch alone, the ledge on the outside face, a second try with one partner that stopped short of the top. Then Dick Leonard, who looked the Arrow over in the 1930s and went home, tells of the four Sierra Club climbers who got a line over the tip from the rim that Labor Day. "A rope thrown over a rock is clever. It is not a climb." Salathé gives a cam and his small anvil.
- **Five Days in the Chimney** (after Astroman, once the player carries ascenders and a portaledge). Salathé and Ax Nelson had neither. He looks over the player's five days of food ("So much!"), and sends them to Royal Robbins, who tells what came of it: the first climb in the Valley that anyone lived on for days, on pitons pulled out and used again, and the wall on El Capitan that Robbins, Frost and Pratt named for him in 1961. Then an evening at the Camp 4 fire (7 to 10 PM), where Salathé tells the five days himself: the dark, the thirst, the steel that didn't bend, and the tip. His page goes in the Register with a line from Robbins under it, and his wall hammer hangs by the gear tent.

The chain's question is Robbins's, asked earlier than Robbins: how you get up matters. It gives Salathé a story of his own (he had one quest), puts the big-wall gear in context the moment it's handed over, and adds no route: the Arrow is looked at and talked about, not climbed.

**François Matthes and the living ice** (two side quests, summer and fall; John Muir has a part).

- **An Inch a Day** (after Living Ice and Reading the Ice). Matthes wants Muir's 1872 stake line on the Maclure Glacier sighted again. Muir tells how he set it and what he found: the line bent like a bow, forty-seven inches at the middle in forty-six days. The player walks up Lyell Canyon to the ice under Mount Maclure and, with ice axe and crampons in the gear bag, sights along it. Matthes enters the measurement, and is troubled by the bare new moraine the ice lies against. He stands a range pole by the gear tent.
- **The Little Ice Age** (after An Inch a Day). Matthes sends the player to see the old ice's work beside the new, three places in any order: the kettle ponds in Dana Meadows, the rock basin of Upper Gaylor Lake, and Mono Pass, where the ice went east down Bloody Canyon. All three are grown over; the Maclure's moraine is bare. So the small glaciers are not the last of the great ones: the range stood bare for thousands of years, and these were born afterward, in a cold spell Matthes names the Little Ice Age. "It also means they can go as they came." His glacier chart goes up by the gear tent, with room in the margin for more years, and his page goes in the Register with a line from Muir.

The chain picks up what the Lyell sign and the Vogelsang page already say (the ice is shrinking) and gives it a person and an argument. Matthes speaks only from his own time; what the surveys found later is in the Register note. At Mono Pass he speaks only of the ice: the pass's older story is on its sign and isn't the game's to add to without the tribes.

Source notes. Documented: Salathé's solo attempt on the Lost Arrow and his second with John Thune (August 1946); the ascent by Fritz Lippmann, Jack Arnold, Anton Nelson and Robin Hansen by a line thrown over the tip (September 2, 1946); Salathé and Nelson's five days in the Lost Arrow Chimney (September 1947; Nelson's "Five Days and Nights on the Lost Arrow", *Sierra Club Bulletin*, 1948); Dick Leonard's remark that the Arrow was "the nightmare of all those who have inspected it closely" and the Rock Climbing Section's reconnaissances in the 1930s (Steve Roper, *Camp 4*, 1994); Salathé's Peninsula Wrought Iron Works in San Mateo and its diamond-P mark; the Salathé Wall (Robbins, Frost and Pratt, September 1961, 13 bolts). Muir's stakes on the Maclure Glacier (set August 21, 1872, read October 6; "Living Glaciers of California", *Overland Monthly*, December 1872); Matthes's "little ice age" ("Report of Committee on Glaciers", *Transactions of the American Geophysical Union*, 1939) and his view that the Sierra's glaciers formed within the last few thousand years; the park naturalists' yearly glacier surveys from the 1930s; the 2012 survey of the Lyell and Maclure (Greg Stock and Robert Anderson; the Lyell stopped, the Maclure still about an inch a day); Dana Meadows' kettle ponds and the Tioga-age ice over Mono Pass into Bloody Canyon (N. King Huber, *The Geologic Story of Yosemite National Park*, USGS Bulletin 1595, 1987). Dramatized: every conversation, the evening at the fire and the details of the bivouacs, Matthes sending anyone to the Maclure, and the four gifts. All of it is on the verify list below.

### The summer High Sierra: three trips

Summer opens most of the map, and until now few stories sent the player into it: the tick list waits on fall's acorns for the Nose, and the high country beyond the camps had signs and no errands. Three chains, each offered in summer (finished in any season), each with a night out, lead into it. None is needed for the tick list or the cave. Every stop is a sight or a night (`QuestSights`), so the map's flag and the tracker lead from one to the next and the walk between them is the game.

**The Tioga mines** (Michael Kochakji, two side quests).

- **No Such Address** (after General Delivery). A letter at the back of the general delivery drawer is addressed to "Dana, Tioga Mining District". Kochakji owes it one honest attempt, so the player walks up from the Tioga Pass gate, past Gaylor Lakes, to the stone cabin of the Great Sierra Mine. Nobody is home. He tells of Chase's claim notice of 1860 and the sheepherder who found it again, marks the letter "attempted", and hands over a quickdraw nobody claimed from the hiker box.
- **The Road Silver Built** (after that, with a wilderness permit). The return address is Bennettville, whose mail all came up one road. Four stops, in any order: the old grade at Tioga Pass, the Golden Crown cabins at Mono Pass, the unpaved stretch at White Wolf, and a night at May Lake, where the last of the old roadbed ends. Kochakji tells the rest: fifty-six miles in a hundred and thirty days by a crew mostly Chinese, eight tons of machinery sledded up from Lundy, a tunnel that never touched silver. He gives miners' rations that keep till fall, and a tin candle lantern. Nothing is picked up at the ruins: they are protected, and both the signs and Kochakji say so.

The chain stays on the mining rush. The pass's far older history as a trade route is on its own sign and is not written here.

**Down the Grand Canyon of the Tuolumne** (John Muir, one long quest; after The Valley Under the Water, with a wilderness permit). The player has stood over Hetch Hetchy at dusk; Muir says they have seen the foot of a staircase and none of the stairs. Pack three days' food, then walk it: Waterwheel Falls, a night in the canyon, Pate Valley, and the climb out to White Wolf. It is the game's one long committing trip: from Glen Aulin the way on is a five-hour stretch down to Pate Valley and a six-hour climb out, with one camp at Return Creek and one at Pate Valley. Then Muir sends the player to stand on O'Shaughnessy Dam, where the same water stops. "A river should be met at the top and followed." He gives six dry crusts for the wall and the alder staff he cut at Pate Valley.

Adapted to what is built: the real route on from Pate Valley to Hetch Hetchy (over Rancheria Mountain, about 25 miles) is not in the game, so the trip comes out at White Wolf, as most real trips do, and the dam is visited after. Muir died before the dam was finished; as in his existing quest, the game lets him speak of it.

**The frogs and the trout** (Greg, then Joseph Grinnell; two side quests).

- **Fish Where There Weren't Any** (Greg; after Tight Lines, with a wilderness permit). Greg has a list of high lakes he has never fished and cannot leave the river in summer. The player looks at all four (Ten Lakes, McGee Lake, Sunrise Lakes, Ostrander Lake), sleeps a night at one, and brings him two brook trout. At each lake the note says what is rising, and that nothing jumps from the bank. Greg teaches the player to smoke trout, which keeps a month: wall food. He mentions that Mr. Grinnell asked about the same lakes, and only about frogs.
- **The Silent Shore** (Grinnell; after that and The Field Notebook). Grinnell asks one question: did anything jump in ahead of you? He sends the player to a tarn under Sunrise Mountain too small to have been stocked. Its edge is alive with yellow-legged frogs and tadpoles of several sizes. Grinnell explains: the tadpoles take years, so they need water that does not freeze solid, which is the water trout want, and the trout eat them. He quotes what he and Storer wrote in 1924. Greg hears it from the player and does not promise to quit: "Some lakes for the fish and some for the frogs." Grinnell enters that under Greg's name.

The player sees the trade-off from both sides and is told to take neither: the trout are a pleasure and a food, and the frogs were there first. What the park later did (it stopped planting fish, and removes them from some lakes) is in the Register note, not in Grinnell's mouth.

**Toward the Nose.** The three chains pay in food that keeps into fall: smoked trout and its recipe, dry crusts, pilot bread and jerky, together more than the 150 energy Harding asks the player to carry. So summer earns part of the Nose and fall's acorns are the last piece. The haul bag stays Harding's to give: a second one from a summer story would only be a spare, and the main line's gear curve and its tests are unchanged.

Source notes. Documented (National Park Service unless noted): the Great Sierra Mine and Dana, the Tioga Mining District (1878), the Great Sierra Consolidated Silver Company (1881), Bennettville, the 1882 sled haul from Lundy (eight tons, two months, two men killed), the Great Sierra Wagon Road (finished September 4, 1883: 130 days, 56 miles, about $61,000, a crew of about 160, many or most of them Chinese), the tunnel's 1,784 feet, and the closing in 1884 (NPS, *Tuolumne Meadows Historic District Cultural Landscapes Inventory*, 2007; Douglass Hubbard, *Ghost Mines of Yosemite*, 1958; Keith Trexler, *The Tioga Road: A History*, 1961); the Golden Crown at Mono Pass, located by Orlando Fuller in 1879 (NPS, "Mine Site"); Stephen Mather's purchase of the road for $15,500 in 1915 (HAER CA-149); no camping in the Dana Fork, Parker Pass Creek and Gaylor Creek watersheds (NPS wilderness regulations). Muir's "Explorations in the Great Tuolumne Cañon" (*Overland Monthly*, August 1873); Muir Gorge, named by Robert M. Price in 1894 (Farquhar, *Place Names of the High Sierra*); the canyon trail finished in 1925 (Bingaman, *Guardians of the Yosemite*); the order of the falls and the waterwheels' season; the Raker Act (1913) and O'Shaughnessy Dam (1923, raised 1938). Grinnell and Storer, *Animal Life in the Yosemite* (1924), on the yellow-legged frog and on fish eliminating frogs; Yosemite's waters above the Valley's falls fishless before 1877, stocking ended 1991, fish removal since 2007, the frog's decline of about 95 percent and its listing as endangered in 2014 (NPS, "Sierra Nevada Yellow-legged Frog" and "Fish"). Dramatized: Kochakji, Greg and everything they say; the letter; which of the four lakes hold trout or frogs (nothing is published lake by lake) and the tarn under Sunrise Mountain; Muir's staff and his words about the dam; every gift. The checker could not open the Yosemite Online Library or Wikipedia directly, so quotations from Hubbard, Trexler and Farquhar rest on search summaries and are on the verify list below.

### The High Sierra Camps

Out of Tuolumne Meadows, five canvas camps stand a day's walk apart on a loop: **Glen Aulin** (7,800 ft) beside White Cascade, **May Lake** (9,270 ft) under Mount Hoffmann, **Sunrise** (9,400 ft) above Long Meadow, **Merced Lake** (7,150 ft), the lowest, and **Vogelsang** (10,300 ft), the highest. Mule strings out of the Tuolumne stables bring in everything they cook and sleep on, and crews keep them every summer. They let people walk the high country for a week "without carrying a pack". In the story they belong to the same idea as Curry's tents and Degnan's bread: places that let ordinary people come and stay, kept by people whose names nobody writes down. Five side stories, offered in summer once the Tioga Road is open (after the Nose), send the player to one camp each, in any order (`HighSierraStory`, `data/quests/`):

- **Camp Mail** (Michael Kochakji). Hank Lyle's mule string went down the river without the Glen Aulin mail sack, and in it is a letter for a crew kid on a first summer away from home. The player walks it down past Soda Springs and hands it to the crew.
- **Mary's Lake** (Jennie Curry). Her daughter Mary and son-in-law Don Tresidder run the park's hotels and camps, and chose May Lake's site themselves. Jennie has never seen it: her knees stopped climbing long ago. The player stays a night and tells her what it's really like.
- **Sunrise at Sunrise** (Ansel Adams). Mary Tresidder opened the youngest camp; Ansel has argued for years that a night up there makes people fight for the place. The player is there at dawn (a night there counts) and tells him which way the shadows fell.
- **The Patrol Log** (Ranger Hodges). The oldest camp has a log on its shelf that every ranger signs, and the troopers who rode patrol before the rangers camped by the lake too. The player carries it home and the crew signs it at supper. "Nobody's name is the last one."
- **The Highest Camp** (François Matthes). Vogelsang sits in a glacier's cirque; the player stays a night and finds ice on the wash basin in August. (Vogelsang is German for birdsong.)

With all five done, Jennie shows the player **Mary's map** of the loop, with a star at every camp Mary slept at and a space at the bottom "for whoever walks it next". **Six Days Without a Pack** asks for a night at all five camps, in one go or in pieces; in one go (never more than a night between camps), the Logbook gives it a gold star. Jennie never walked it, and doesn't need to now: the map goes on the player's cabin wall. Afterwards Kochakji has a reply from the Glen Aulin kid, and Muir, wry, would have taken bread and tea in a sack. The Logbook lists the five camps, slept at or walked into, with their heights. The camps, crews and mule strings are built by `HighSierraCamps`; Muir never speaks as if he knew the camps (they came after him).

### The Guardian's Rounds

The camps are where the main story goes into the wilderness. Once the player has been up to Tuolumne (after Cathedral Peak, in the first summer), Galen Clark has news: Hank Lyle's packers say someone walks the five camps most summers, before the snow, and leaves a page with each crew "for whoever comes walking after". Clark has never been up there ("my legs stop at Wawona these days"), so he asks the player to walk the rounds and bring the pages home (*The Guardian's Rounds*, `clark_guardian_rounds`, main line). The cave waits on it, beside the last page and the full press.

At each camp the manager hands over that camp's page, any day the camps are open, in any order (`GuardianRounds`, `scripts/story/guardian_rounds.gd`). Each one is in a different hand on different paper, unsigned and undated, and each touches one of the game's branches: the water ouzel under White Cascade and the crew's letters from home (Glen Aulin), first light on Mount Hoffmann (May Lake), frost on Long Meadow and climbers on Cathedral Peak from the pass (Sunrise), a bear through camp and the water that runs down to Happy Isles (Merced Lake), ice on the wash basin, pikas and the shrinking ice up the canyons (Vogelsang). Under each there's a blank line, and the player writes in it. Clark reads all five: "Five hands. I counted too. And not one of them signed." Every one of those lines is the player's now. It's the cave's answer on a small scale, and nothing in it is magic: the Guardian was always whoever went. The pages go on the keepsake shelf, Jennie Curry has a letter from Mary about it (the case board's sighting), and the five camp stories each pick up a Guardian rumour from the crews: the mail walked down on foot, someone sitting by May Lake till Hoffmann went dark, someone on the rock at Sunrise before the stove was lit, a name in the Merced Lake patrol log nobody knows, the Vogelsang wash basin filled before dawn.

Fable's rules: Clark speaks only from what the packers tell him (he died in 1910, before the camps); "most summers", not every summer (the camps have shut for snow and war, and the full loop dates from 1961); no Native writers, witnesses or page content; the Register note says the high country's trails follow much older routes, and that how the game tells it waits on tribal review. While the crews are down (after Fall 10) the Quests card says so, and the tent can sleep the player through to Summer 1.

### The Guardian's camp

The player's camp is the missing Guardian's empty spot, and the story fills it. The keepers give things for it, often in place of food: James Lamon an apple box to keep things in and a winter's woodpile, Jennie Curry a canvas wall tent like Camp Curry's, Ranger Hodges a lantern and a bear box, Salathé a pot crane he forged, Ansel Adams a print of Half Dome, Enid Michael a bird bath and frames for the press book's sheets; Wren, Greg and the Ahwahnee's chef give a stool, a hammock, a fish board and a Dutch oven. Every main-line quest leaves a small keepsake on a plank shelf, and a cairn by the tent grows a stone for every summit. Lamon's old cabin, where you sleep from the first night, fills up the same way: Lamon patches its roof and gives his rope bed, then a shake roof; Bridget Degnan a table and a lean-to kitchen; Anderson a porch; McCauley a stone hearth; Hodges glass windows; Matthes, Muir, Ansel Adams, Harding, Enid Michael, Kochakji and Clark a map, a desk, prints, a loft, a window box, a mailbox, and a Register stand with a nameplate over the door: THE GUARDIAN; and Jennie Curry hangs her daughter Mary's map of the High Sierra loop, with the player's name at the bottom. The yard and a gear tent fill up too: an apple tree and a garden that feed you, a redbud from the canyon, a haul bag, a topo board, a rescue litter, Salathé's anvil and wall hammer, Matthes's range pole and glacier chart. The whole place is the reward: Lamon's note on the first morning says the cabin is the player's if they mean to stay, and the longer they stay and the more the valley gives them, the more they belong to it, from camper to seasonal, local, resident (after a winter) and old-timer. By the end, the camp says who the player has been, and that the Guardian has a camp after all. No camp thing comes from a Native character: anything new in their voices waits on tribal review.

## The seven associated tribes

The Ahwahneechee and all seven tribes traditionally associated with Yosemite should be part of the story. Their historical figures appear in the chapters above. How each nation appears should be worked out with that nation, including which people, which stories, and whether any at all:

1. American Indian Council of Mariposa County (Southern Sierra Miwuk Nation)
2. Tuolumne Band of Me-Wuk Indians
3. Picayune Rancheria of the Chukchansi Indians
4. North Fork Rancheria of Mono Indians
5. Mono Lake Kutzadika'a Tribe
6. Bishop Paiute Tribe
7. Bridgeport Indian Colony

The game doesn't invent Native characters. Present-day tribal voices come through the review process, through Register notes written with the tribes, and through credits, not through fictional stand-ins.

## Gameplay fit

- **Climbing** is how the story reaches new places. Each tier's big climb comes at a turning point in a chapter.
- **Gear** comes from the people you meet, once they trust you with it, or in trades with the Camp 4 climbers, who swap spare gear for food. It's never bought with money.
- **Food** ties the seasons to the plot. Acorns stored in the fall are what get you up El Cap, and fresh forage gets you through day climbs.
- **Seasons and road closures** are story gates the player can see and understand.
- **The Register** is the quest log and journal. Entries fill in, get annotated, and get contradicted as you hear more people.
- **The press book** is the second storyline. Plants grow by habitat, elevation, and season, so finding them teaches the park's life zones, and the naturalists' requests gate the finale alongside the tick list.
- **Choices** decide who you help first, which accounts you trust, and what you write at the end. Native characters' rights and belonging are never the player's decision.

## Writing guardrails

- **Dramatized history.** Stick to documented facts. Where you invent dialogue, keep it plausible and respectful, and let each Register note say what's documented and what isn't.
- **Real people's rights.** Portray deceased historical figures respectfully. Living and recently deceased people (for example Chouinard, Jardine, Lynn Hill, and Julia Parker) appear only with permission.
- **Native content** may be written by the team (Cory lifted the wait on tribal review, 2026-12-16). Write it from documented history. Use each nation's preferred spelling. Don't use ceremonies, sacred stories, regalia, or sacred objects as quest material.
- **Don't cast settlers and climbers as simple heroes.** Clark, Muir, and the Grant are part of the history of removal as well as protection. Let people see that differently.
- **No "pristine wilderness saved by one outsider."** People have always lived in, shaped, and looked after this valley.

## Facts to verify before writing

- The press book: that the Yosemite Museum's herbarium holds specimens Enid Michael collected; the list of State Guardians between 1866 and 1906 (Clark, Hutchings, Dennison, and their successors) and their dates; Clark's sequoia seedlings at his grave in the Yosemite cemetery; Muir's search for Cassiope in 1869 and where he first found it; and each plant's name, range, and season in `Herbarium.PLANTS` against a current Yosemite flora (the Sentinel Dome Jeffrey pine, the snow plant's protected status, the alpine shooting star's current Latin name).

- The Guardian's Year: the Civilian Conservation Corps in Yosemite (1933 to 1942) and its trail work; how the Mist Trail's steps are built and rebuilt; which invasive plants the park pulls from Cook's Meadow, and its restoration and boardwalks; when prescribed fire began in the Mariposa Grove; the history of the park's bear lockers and the late-1990s peak in bear incidents.
- Galen Clark appointed Guardian (1866), the Yosemite Grant (1864), Clark's Station at Wawona.
- James Lamon's arrival date and his orchard at what's now Curry Village.
- The Mariposa Battalion (1851) and Tenaya's later life. Use sources reviewed with tribal advisors.
- Maria Lebrado's 1929 visit and the sites she identified.
- Maggie "Tabuce" Howard, Lucy Telles, and Carrie Bethel: dates and their work at the Yosemite Museum.
- David and Jennie Curry, and the Firefall's dates and end (1968).
- The Guardian's Rounds: Mount Hoffmann (10,850 ft) and its first light over May Lake; that Cathedral Peak isn't visible from Sunrise camp but is from Cathedral Pass; Jeffrey pine and aspen at Merced Lake; whitebark pine, Clark's nutcracker and pika at Vogelsang, under Fletcher Peak (NPS gives Vogelsang 10,130 ft against the game's 10,300).
- The High Sierra Camps: the 1916 Desmond Company camps (Tenaya Lake, Tuolumne, Merced Lake), the 1923-24 camps chosen by Carl P. Russell, May Lake (1938, site chosen by Mary and Don Tresidder), Sunrise (opened July 15, 1961 by Mary Curry Tresidder), Vogelsang's move from Boothe Lake to Fletcher Creek (1940), the troopers' patrol camp at Merced Lake (soft: "before there were rangers"), and the story that May Lake is named for Charles Hoffmann's wife. Sources: Wikipedia's "High Sierra Camps" and the concessioner's loop hiking sheet.
- Rock Climbing Section history and the first ascent of Higher Cathedral Spire (1934), Royal Arches (1936), Anderson on Half Dome (1875), Robbins on the NW Face (1957), Harding on the Nose (1958), Snake Dike (1965), Johnson's solo (1978). Nutcracker (Royal and Liz Robbins, 1967), the Steck-Salathé (1950), the East Face of Washington Column (1959) and its free ascent as Astroman (1975), Separate Reality's free ascent (1978) and its grade (5.11d or 5.12a), and the Nose's first free ascent (1993) and grade.
- Muir on Cathedral Peak (1869) and his glacier work (early 1870s): the Maclure Glacier stakes (1872), the Whitney dispute, and the "mere sheepherder" remark as it's usually told.
- The Lost Arrow: the dates and parties of 1946 and 1947 (Salathé alone, then with John Thune; Lippmann, Arnold, Nelson and Hansen on September 2, 1946; Salathé and Nelson in the chimney, usually given as September 3 to 7, 1947); how far below the top Salathé and Thune stopped (the game says only "a short way"); Leonard's "nightmare" remark and its wording; the diamond-P mark of Peninsula Wrought Iron Works; the Salathé Wall's 13 bolts; and whether "the longest climb yet done in the Valley" is the right claim for the chimney (the game avoids "first big wall in America").
- The glaciers: Muir's five stakes and their readings (11, 18, 34, 47 and 40 inches in 46 days); the year and wording of Matthes's "little ice age" (1939) and his estimate of the glaciers' age; when the naturalists' yearly surveys of the Lyell and Maclure began (the game says "from the 1930s"); the 2012 survey's findings and its 2013 publication; that Upper Gaylor Lake sits in a glacial rock basin; and the kettle ponds in Dana Meadows.
- The Tioga mines: the year William Brusky found Chase's claim again (NPS says 1875, Hubbard 1874; the game says "years later"); the dates of the Dana and Bennettville post offices (Bennettville March 13, 1882 to November 19, 1884 by Hubbard; Dana's are not settled, so the game dates neither); the wagon road crew's make-up and pay (accounts differ); whether Fuller built the Golden Crown's cabins or only located the claim (the game says the rush "began on this side of the hill, in 1879"); and the rusty pick and shovel, which is Trexler's detail.
- The Grand Canyon of the Tuolumne: the year Muir went through it (usually 1872; the game gives none); the exact title of his 1873 article (singular and plural both appear); the 1925 completion of the trail.
- The frogs and the trout: Grinnell and Storer's sentences against the 1924 text; whether the last planting was 1990 or 1991; and, before release, whether any of the four named lakes should be described as holding trout or lacking frogs at all, since that part is invented.
- Clark's own account of coming to the mountains in 1856 to die, his 1857 count of the Mariposa Grove, and Mount Clark's naming.
- Harding's summit night on the Nose (bolts up the final headwall, topping out November 12, 1958) and his "who was conqueror" line, from his own account.
- The Royal Arches first-ascent party (1936). Bestor Robinson's side story names Morgan Harris, Ken Adam, and Ken Davis, and other accounts name Hervey Voge as the third; check it against the sources.
