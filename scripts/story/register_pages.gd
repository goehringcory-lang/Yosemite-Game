class_name RegisterPages
extends RefCounted
## The Guardian's Register as the player has filled it: one page per story
## heard, shown in the Journal. A page appears when its quest is finished.
##
## Pages marked "front" go before Clark's own page: Tenaya told Clark to write
## his account "at the front of the book, not the back", and Clark says the
## same of Maria Lebrado's. "notes" are later hands in the margin, so a page
## can be annotated or contradicted as the player hears more people.
## "review" marks a page carrying Native people's words that hasn't been
## through tribal review yet (STORY.md). Each story also carries a source
## note (HISTORY) for writers, saying what's documented and what's dramatized.
## Players never see these notes: Cory asked that they not be shown.

const PAGES: Array[Dictionary] = [
	{"quest": "tenaya_ahwahnee", "front": true, "by": "Tenaya",
		"text": "Our villages were here. In 1851 soldiers came, burned our homes and our food, and made us leave."},
	{"quest": "lebrado_villages", "front": true, "by": "Maria Lebrado (Totuya)",
		"text": "She was a girl in 1851 when the soldiers came. She remembers where the villages stood: by the river, and below the cliffs."},
	{"quest": "clark_register", "by": "Galen Clark",
		"text": "1864: the Valley and the Big Tree Grove granted to California, 'for public use, resort and recreation.' 1866: the State made me Guardian. These pages record what happens here.",
		"notes": [
			{"quest": "tenaya_ahwahnee", "text": "In the margin, in Clark's hand: My pages start after 1851, as if nothing came before."},
			{"quest": "lebrado_villages", "text": "Below that: The places I thought were just meadows were homes. My pages were wrong."},
		]},
	{"quest": "lamon_orchard", "by": "James Lamon",
		"text": "Planted apples on the Valley floor. Apples keep.",
		"notes": [
			{"quest": "lamon_winter", "text": "Added later: I didn't learn to lay food by on my own. The people here had been doing it for a very long time."},
		]},
	{"quest": "tabuce_chuckah", "by": "Tabuce (Maggie Howard)",
		"text": "Gather acorns in the fall and keep them in a chuckah. Pound them, rinse the flour until the bitterness is gone, and cook it with hot stones."},
	{"quest": "degnan_bread", "by": "Bridget Degnan",
		"text": "Bread for the climbers and the camps. Her starter is older than some of those climbers."},
	{"quest": "curry_starter", "by": "Jennie Curry",
		"text": "Camp Curry, 1899: a few tents under Glacier Point, a hot supper, and a fair price. David did the shouting. I did the books."},
	{"quest": "leonard_belay", "by": "Dick Leonard",
		"text": "Everything depends on the belay. Let the rope run a little, and you catch your partner gently."},
	{"quest": "eichorn_spires", "by": "Jules Eichorn",
		"text": "1934: Higher Cathedral Spire, with Dick and Bestor and a sack of pitons from Munich. Everyone said it couldn't be done."},
	{"quest": "bestor_arches", "by": "Bestor Robinson",
		"text": "The Royal Arches, sixteen pitches to the north rim. Not a step up the scale, a step out."},
	{"quest": "mccauley_firefall", "by": "James McCauley",
		"text": "The Firefall: embers pushed off Glacier Point every summer evening, falling like a waterfall of light.",
		"notes": [
			{"quest": "mccauley_firefall", "text": "Underneath, from Jennie Curry: some say it's the finest sight in the park, and some say it's a circus trick. McCauley: Both are true."},
		]},
	{"quest": "enid_leave_some", "by": "Enid Michael",
		"text": "Learn a plant before you gather it, and never take the last one in a patch. People here worked this out over thousands of years."},
	{"quest": "hodges_patrol", "by": "Clare Marie Hodges",
		"text": "Ranger. Yes, a woman ranger. The bears got used to it."},
	{"quest": "ansel_brownie", "by": "Ansel Adams",
		"text": "A Box Brownie, 1916. I was fourteen. Stand where you mean to stand, and then wait for the light.",
		"notes": [
			{"quest": "ansel_exhibition", "text": "Added under it: The back wall of the studio is full, and none of it is mine."},
		]},
	{"quest": "ansel_monolith", "by": "Ansel Adams",
		"text": "You can't really see this valley from the floor. The light on Half Dome lasts about an hour.",
		"notes": [
			{"quest": "ansel_high_country", "text": "Added after the high country: That country was never empty. It only looked empty to some of us."},
		]},
	{"quest": "anderson_half_dome", "by": "George Anderson",
		"text": "Up the back of Half Dome, 1875: a hole, an eyebolt, a step, another hole."},
	{"quest": "robbins_clean", "by": "Royal Robbins",
		"text": "Every bolt and piton leaves a mark, and the next party climbs the rock we leave behind. Climb it clean.",
		"notes": [
			{"quest": "robbins_eyebolt", "text": "Warren Harding, across the page: A route should be climbed. Robbins, below him: It costs the rock something. Write both down."},
		]},
	{"quest": "salathe_steel", "by": "John Salathé",
		"text": "Pitons forged from Model A axles, because soft iron bends. Sentinel Rock, 1950, with Allen Steck."},
	{"quest": "salathe_five_days", "by": "John Salathé",
		"text": "The Lost Arrow, 1947, with Ax Nelson. Five days from the ground, up the chimney. We came the long way.",
		"notes": [
			{"quest": "salathe_five_days", "text": "Under it, from Royal Robbins: We named the Salathé Wall for him in 1961. He has never asked us why."},
		]},
	{"quest": "johnson_astroman", "by": "Beverly Johnson",
		"text": "If you can climb Astroman, you can live on a big wall.",
		"notes": [
			{"quest": "robbins_roof", "text": "Added after Separate Reality: Upside down over the river, on the new cams, and nothing left behind."},
			{"quest": "johnson_solo", "text": "Added later: Scared and ready aren't opposites."},
		]},
	{"quest": "harding_summit", "by": "Warren Harding",
		"text": "The Nose, 1958: forty-seven days, pitons, bolts, and a lot of wine. At the top it wasn't clear who had conquered whom. El Cap looked in better shape than I did."},
	{"quest": "lucy_basket", "by": "Lucy Telles",
		"text": "Her name, written in her own hand."},
	{"quest": "muir_cathedral", "by": "John Muir",
		"text": "Cathedral Peak, 1869. This, I may say, is the first time I have been at church in California."},
	{"quest": "muir_glacier", "by": "John Muir",
		"text": "Glaciers made this valley. I didn't always see the people who lived here, and they saw a great deal I missed.",
		"notes": [
			{"quest": "matthes_reading_ice", "text": "In the margin, in François Matthes's neat surveyor's hand: Three ice ages, Mr. Muir, and the Merced River cutting deep between them. Your boots read the granite better than the professors did."},
		]},
	{"quest": "bethel_trade", "by": "Carrie Bethel",
		"text": "The valley was never cut off. People came and went over the passes long before any road."},
	# Side stories for the seasons, the hours, and the hubs past the Valley.
	{"quest": "clark_big_trees", "by": "Galen Clark",
		"text": "The Mariposa Grove, 1857: I counted the big trees and built a cabin among them. Few young ones come up, and I can't say why."},
	{"quest": "enid_dawn_chorus", "by": "Enid Michael",
		"text": "A dawn count at Sentinel Dome: chickadees, juncos, a Clark's nutcracker. Ordinary days are worth writing down."},
	{"quest": "hodges_bear_season", "by": "Clare Marie Hodges",
		"text": "Fall is bear season. Store food high and covered, pick up the windfalls, and don't teach a bear where you keep your supper.",
		"notes": [
			{"quest": "hodges_bear_season", "text": "Below, from James Lamon: a sow and two cubs in the orchard every night. I pick up the windfalls now."},
		]},
	{"quest": "degnan_snowbound", "by": "Bridget Degnan",
		"text": "Winter: the stage roads close, but the railroad runs. The flour comes up the canyon to El Portal."},
	{"quest": "muir_soda_springs", "by": "John Muir",
		"text": "Soda Springs, 1889: a campfire with Robert Underwood Johnson. He asked why this country wasn't a park. In 1890 it was."},
	{"quest": "hill_painters_light", "by": "Thomas Hill",
		"text": "Wawona Studio, 1886: Bridalveil Fall in spring mist takes the warm afternoon sun like spun gold. Paint what the air is doing, and the cliffs paint themselves.",
		"notes": [
			{"quest": "hill_painters_light", "text": "Below, from Ansel Adams: Silver gelatin needs no paint, Mr. Hill, though I confess I mixed a warm filter just to see what you saw."},
		]},
	{"quest": "hill_last_canvas", "by": "Thomas Hill",
		"text": "A clearing storm at Tunnel View: cold slate cloud above, warm granite below, and ten minutes before the sun goes. Forty years of Yosemite, and I am still hurrying to finish the glaze."},
	{"quest": "matthes_reading_ice", "by": "François Matthes",
		"text": "Glacier Point, 1930: The Valley is neither cataclysm nor ice alone. Three times glaciers filled this trough nearly to the rim, widening the river's canyon into a cathedral of sheer granite."},
	{"quest": "matthes_glacial_erratic", "by": "François Matthes",
		"text": "Exfoliation shells and vertical joints: Half Dome and the Apron peel like giant granite onions as the load above them erodes away. Read the joints, and the rock tells you where to climb."},
	{"quest": "matthes_little_ice_age", "by": "François Matthes",
		"text": "The glaciers on Lyell and Maclure are not the last of the great ice. They were born a few thousand years ago, in a cold spell I have called the Little Ice Age. What is born can die.",
		"notes": [
			{"quest": "matthes_little_ice_age", "text": "In the margin, in John Muir's hand: So the Maclure still keeps its inch a day! I am glad of it."},
		]},
	{"quest": "kochakji_wagon_road", "by": "Michael Kochakji",
		"text": "Filed under Bennettville: one letter, undeliverable. The Great Sierra Wagon Road, 1883, fifty-six miles to a mine that never shipped an ounce. The mine is gone. The road is how you got here."},
	{"quest": "muir_tuolumne_canyon", "by": "John Muir",
		"text": "The Great Tuolumne Cañon, Glen Aulin to Pate Valley, walked the right way: down, with the water. Then the dam. Follow a river from the top and you will know what was taken from it.",
		"notes": [
			{"quest": "muir_tuolumne_canyon", "text": "Under it, in your hand: Out at White Wolf. The staff made it too."},
		]},
	{"quest": "grinnell_silent_shore", "by": "Joseph Grinnell",
		"text": "Yellow-legged frog, tarn under Sunrise Mountain: adults and tadpoles of several sizes, no fish. At four stocked lakes the same season: trout, and no frogs seen. The advent of fish in a lake sooner or later nearly or quite eliminates the frogs.",
		"notes": [
			{"quest": "grinnell_silent_shore", "text": "In the margin, from Greg at Curry Village: Some lakes for the fish and some for the frogs."},
		]},
	{"quest": "tie_sing_white_linen", "by": "Tie Sing",
		"text": "A man maps all day on what I put in him at six. I have never thought that small work."},
	# The press book: what the naturalists and rangers added along the way.
	{"quest": "enid_press", "by": "Enid Michael",
		"text": "A plant press, and a stack of old sheets labeled 'Collected for the Guardian of Yosemite.' All of them bare. Take one sprig, never the plant."},
	{"quest": "hodges_herbarium", "by": "Clare Marie Hodges",
		"text": "A herbarium for the ranger station. The State named Guardians from 1866 to 1906, and the labels belong to none of them."},
	{"quest": "clark_grove_sprigs", "by": "Galen Clark",
		"text": "Sequoia and sugar pine on one page. A gap in the talus under the Royal Arches, and a tin box I left where it was."},
	{"quest": "muir_cassiope", "by": "John Muir",
		"text": "Cassiope, found at last on the cold rock. A sprig is a letter of introduction. The whole plant is a theft."},
	{"quest": "grinnell_field_notes", "by": "Joseph Grinnell",
		"text": "Write it down the day you see it: the date, the exact place, the height, the weather, what the animal was doing. A specimen without its notes is a dead thing twice."},
	{"quest": "grinnell_life_zones", "by": "Joseph Grinnell",
		"text": "Foothill, Transition, Canadian, Hudsonian, Arctic-Alpine: the park climbs through five countries between El Portal and the crest, and every animal keeps to its own."},
	{"quest": "enid_above_trees", "by": "Enid Michael",
		"text": "Above the trees nothing is picked. A cushion of phlox the size of a saucer may be older than I am. We draw them, and walk around."},
	{"quest": "grinnell_century", "by": "Joseph Grinnell",
		"text": "1910: the real value of these notes will come after many years, possibly a century, when someone walks the same line again and sees what has changed."},
	{"quest": "clark_last_page", "by": "Tabuce (Maggie Howard)",
		"text": "A blank page, kept at her request. Some things stay with her family."},
	{"quest": "clark_last_page", "by": "Maria Lebrado (Totuya)",
		"text": "A blank page. The rest belongs to her people."},
	{"quest": "hodges_first_night", "by": "Clare Marie Hodges",
		"text": "Issued: one wilderness permit, Little Yosemite Valley, and one bear canister, to be returned. Food in the canister, canister away from the tent."},
	{"quest": "anderson_cables", "by": "George Anderson",
		"text": "Steel cables now, where my rope went. Boards to stand on. Still my holes underneath."},
	{"quest": "ansel_diving_board", "by": "Ansel Adams",
		"text": "From the Diving Board, a red filter, and the sky gone black behind the face. The first time a picture looked the way it felt."},
	{"quest": "muir_south_dome", "by": "John Muir",
		"text": "The South Dome at sunrise, on Anderson's rope: the Valley drowned in cloud, and my shadow out on it in a ring of rainbow. Only the sun at my back."},
	{"quest": "clark_guardian_rounds", "by": "The High Sierra Camps' crews",
		"text": "Five pages from the five camps, in five hands, none of them signed. At the foot of each, a line for whoever comes walking after."},
	{"quest": "ansel_high_trip", "by": "Ansel Adams",
		"text": "Twelve glass plates up on the mule string, and pictures back down of country nobody at home has seen. It is very hard to fight for a place you've never seen."},
	{"quest": "ansel_muir_trail", "by": "Ansel Adams",
		"text": "Sierra Nevada: The John Muir Trail. Prints to Washington, where the men who decide have never seen a mountain. A photograph can't look after a place; it can make someone want it to still be there."},
	{"quest": "hodges_through_hike", "by": "Clare Marie Hodges",
		"text": "Issued: one wilderness permit, Happy Isles to Donohue Pass, on foot. Returned, walked, stamped at the pass. Ninety-five parts in a hundred of this park have no road in them."},
	# Hodges's summer line on the Army's blazes (Blazes).
	{"quest": "hodges_blaze_government", "by": "Clare Marie Hodges",
		"text": "From the station files: the Army's patrol routes, \"quite well marked all the way with the distinctive government blaze, which is a T.\" Company H, 24th Infantry, 1899. Troops K and L, 9th Cavalry, 1903. Troops C and D, 9th Cavalry, 1904. The troop letters, and no names."},
	{"quest": "hodges_blaze_sheep", "by": "Clare Marie Hodges",
		"text": "Under the Army's account of the sheep, in my hand: the herders were hired men, from Mexico, Portugal, France, Chile and the Basque country. Their names are on the trees, not in the report."},
	{"quest": "hodges_blaze_gap", "by": "Clare Marie Hodges",
		"text": "The patrol line, finished: Lyell Canyon to the rim over Tenaya Canyon, eight T blazes and three herders' marks, walked with a night out. Inked in, and initialed under the Army's."},
	{"quest": "lost_guardian", "by": "The lost Guardian",
		"text": "The last sheet from the press. Where the plant should be, a looking-glass."},
	# The Guardian's Year: a page a season, and the player's own at the end.
	{"quest": "anderson_mist_steps", "by": "George Anderson",
		"text": "Spring: four granite steps at the foot of the Mist Trail, set again after the snowmelt. A trail is made of steps, and so is a day's work."},
	{"quest": "enid_cooks_meadow", "by": "Enid Michael",
		"text": "Summer: blackberry, thistle and velvet grass pulled from Cook's Meadow, and three shortcuts roped off. A meadow heals if you let it."},
	{"quest": "clark_grove_fire", "by": "Galen Clark",
		"text": "Fall: a slow fire through the Mariposa Grove, the first one I didn't put out. In 1857 I wrote that few young trees come up. Now I know why."},
	{"quest": "hodges_bear_boxes", "by": "Clare Marie Hodges",
		"text": "Winter: steel lockers at Camp 4, Curry Village, Upper Pines and Housekeeping Camp. Store it or lose it, and the bear loses more."},
	# The meadow below Cathedral Lakes, mended and watched coming back.
	{"quest": "muir_hoofed_locusts", "by": "John Muir",
		"text": "1869: a summer minding Mr. Delaney's flock in the high country. Hoofed locusts, I called them. Below the Cathedral Lakes the gully they left is plugged now, and the old rut filled."},
	{"quest": "enid_meadow_remembers", "by": "Enid Michael",
		"text": "Cathedral Lakes meadow, from the photo point: water held the first fall, sedge the next summer, flowers by midsummer, and in the fall an upswept moonwort in the wettest sedge. Water first. Everything else follows."},
	{"quest": "clark_guardian_year", "by": "The Guardian (you)",
		"text": "A year of it. None of it stays done, and none of it was mine alone."},
	# Seasonal festivity and natural-event stories, one a season.
	{"quest": "enid_spring_moonbow", "by": "Enid Michael",
		"text": "Spring: snowmelt roaring down Lower Yosemite Fall, and a pale silver moonbow arching through the spray under the full moon. The Wildflower Walk begins where the mist lands."},
	{"quest": "curry_summer_firefall", "by": "Jennie Curry",
		"text": "Summer: long tables on the Camp Curry lawn for the Fourth, thunderheads clearing off the rim, and nine o'clock sharp when the embers poured three thousand feet down the wall."},
	{"quest": "lamon_fall_meadow", "by": "James Lamon",
		"text": "Fall: hazelnuts in the shady woods, Mirror Lake dried back to sand and willow grass, and a valley getting ready for winter."},
	{"quest": "ansel_winter_horsetail", "by": "Ansel Adams",
		"text": "Winter: Bracebridge Hall lit at the Ahwahnee, and a late-February sunset turning Horsetail Fall to molten orange on El Capitan's east shoulder."},
	{"quest": "fiore_beginners", "by": "Nic Fiore",
		"text": "1947: came from Montreal to teach skiing at Badger Pass, saw the Valley walls, and asked where the beginners ski. Here, on a gentle hill, with somebody patient beside you."},
	{"quest": "fiore_ski_test", "by": "Nic Fiore",
		"text": "Passed the ski test: silver on the blue, and the black to the bottom. Given long skis, and with them the high country in winter, when the road is shut and the camps are asleep."},
	{"quest": "harding_scope_check", "by": "Warren Harding",
		"text": "El Capitan Meadow: the Nose read from the grass before tying in. Afternoon sun crosses the Great Roof at three, and past four the upper prow turns cold blue."},
	{"quest": "leonard_north_rim", "by": "Dick Leonard",
		"text": "The north rim, walked before the spires: Eagle Peak, North Dome and Indian Rock. Learn the ridge and the weather first; the rope handles what comes after."},
	{"quest": "matthes_tenaya_polish", "by": "François Matthes",
		"text": "Tenaya Canyon and Tenaya Lake: grooves pointing straight down-canyon, broad granite sheets, and perched erratics. The Tenaya glacier's signature still shines in low sun."},
]


## Source notes: what really happened, and what the game made up. Kept for
## writers and fact checks only; the game doesn't show them to players. STORY.md
## asks that every story have one. Keyed by the quest that writes the
## page; the note goes on that quest's first page. Keep them plain and
## checkable: dates and events that are documented, then what's dramatized.
## Native people's notes go through tribal review with their pages. Living people aren't named (STORY.md, "Real people's rights").
const HISTORY := {
	"tenaya_ahwahnee": "In March 1851 the Mariposa Battalion, a state-backed militia, entered the valley, burned villages and stored food, and forced the Ahwahneechee out. That spring Tenaya's youngest son was killed. Tenaya's words in this game were reviewed with the associated tribes. Bunnell's Discovery of the Yosemite (1880), written by a Battalion member, has to be read critically.",
	"lebrado_villages": "Documented: in 1929 Maria Lebrado, Tenaya's granddaughter, came back to the valley and identified village sites for park staff. How her account is told here was reviewed with the associated tribes.",
	"clark_register": "Documented: Lincoln signed the Yosemite Grant on June 30, 1864, and the state's commissioners named Galen Clark Guardian in 1866. Dramatized: the Register itself and the missing Guardian, which are invented for the game, and Clark's words.",
	"lamon_orchard": "Documented: James Lamon settled at the upper end of the valley around 1859 and planted apple trees there; some still grow near Curry Village. His words here are dramatized.",
	"tabuce_chuckah": "Documented: Maggie Howard (Tabuce) demonstrated acorn preparation and basketry for visitors at the Yosemite Museum for many years. The steps here are simplified for the game, and how they're told was reviewed with the associated tribes.",
	"degnan_bread": "Documented: Bridget and John Degnan settled in the valley in 1884, and the bread she baked in her kitchen grew into Degnan's bakery and store. Dramatized: her deliveries to climbers, who came decades later.",
	"curry_starter": "Documented: David and Jennie Curry, both schoolteachers, opened Camp Curry in 1899 with a handful of tents below Glacier Point. After David died in 1917, Jennie ran the camp for many years and was known to guests as Mother Curry. Dramatized: the sourdough errand, and who kept the books.",
	"leonard_belay": "Documented: Dick Leonard learned rope work from Robert Underhill's 1931 Sierra Club Bulletin article, started the Cragmont Climbing Club in Berkeley in 1932, and championed the dynamic belay. Dramatized: Swan Slab as a Section practice day. They mostly practiced on the Berkeley crags, and the grades here are modern.",
	"eichorn_spires": "Documented: Leonard, Eichorn, and Robinson made the first ascent of Higher Cathedral Spire on April 15, 1934, with pitons and carabiners mail-ordered from Munich. Eichorn had learned rope work from Robert Underhill in person in 1931. Dramatized: who had the idea, and Eichorn teaching on the Glacier Point Apron, where the Section never climbed (the Apron's routes date from the 1950s and 60s). Today the Spire is climbed free at 5.9.",
	"bestor_arches": "Documented: Rock Climbing Section members Morgan Harris, Kenneth Adam, and Kenneth Davis first climbed the Royal Arches in October 1936. Bestor wasn't on that climb, and his notebook here is dramatized.",
	"mccauley_firefall": "Documented: James McCauley paid for the Four Mile Trail (1872) and ran the Mountain House at Glacier Point. The Firefall is usually traced to his family, David Curry made it a nightly show, and the Park Service ended it in January 1968. Its start is told several ways.",
	"enid_leave_some": "Documented: Enid Michael worked as a seasonal ranger-naturalist from 1921 to 1942, kept the Museum's wildflower garden, and wrote hundreds of nature notes. Her lines here are dramatized.",
	"hodges_patrol": "Documented: Clare Marie Hodges was hired in 1918 as Yosemite's first woman ranger and patrolled on horseback. Dramatized: the patrol errand.",
	"ansel_brownie": "Documented: Ansel Adams first came to Yosemite with his family in June 1916, at fourteen, and his parents gave him a Kodak No. 1 Box Brownie for the trip. He came back every year for the rest of his life. Dramatized: lending it to you, and the shot list.",
	"ansel_portfolio": "Documented: Adams's first portfolio, 'Parmelian Prints of the High Sierras', came out in 1927: eighteen prints, with the backing of the San Francisco patron Albert Bender. Dramatized: your portfolio, and the lenses, which no Box Brownie takes.",
	"ansel_exhibition": "Documented: Harry Best opened Best's Studio in the Valley in 1902, selling paintings and photographs to visitors. Adams married Best's daughter Virginia in 1928, and the family has run the studio, now The Ansel Adams Gallery, ever since. Dramatized: a wall of your prints.",
	"ansel_monolith": "Documented: Ansel Adams made 'Monolith, the Face of Half Dome' from the Diving Board in April 1927. Dramatized: his quickdraws, which came long after his time.",
	"ansel_high_trip": "Documented: Adams joined the Sierra Club in 1919, kept its LeConte Memorial Lodge in the Valley for several summers in the early 1920s, and went on the club's month-long High Trips from 1927, as their photographer from 1928. Early on a burro called Mistletoe carried his gear. Dramatized: the High Trips were the club's own pack trips, mostly south of Yosemite, not the Curry Company's High Sierra Camps, so the plate box at Glen Aulin is invented. The Wilderness pictures are yours, not his, except Tenaya Lake (he photographed it with Mount Conness around 1946 and protested the 1958 Tioga Road blasting beside it). Mount Ansel Adams, at the head of the Merced's Lyell Fork, was named by the club on its 1934 outing and made official in 1985. To verify: the years he kept LeConte Lodge (1920 to 1923 in most accounts).",
	"ansel_muir_trail": "Documented: 'Sierra Nevada: The John Muir Trail' (1938) was fifty of Adams's photographs in 500 copies, paid for by Walter Starr in memory of his son Pete, who died climbing in the Minarets in 1933. Adams had lobbied in Washington for a Kings Canyon park in 1936; Secretary of the Interior Harold Ickes showed the book to President Roosevelt, who kept it, and Kings Canyon National Park was made in March 1940. Park Service director Arno Cammerer called the book a silent but most effective voice. Dramatized: most of its plates were made south of Yosemite, not on the park's stretch of the trail, and you, not he, made these; the parcel through the Tuolumne post office is invented.",
	"hodges_through_hike": "Documented: the John Muir Trail, built from 1915 to 1938, runs about 211 miles from Happy Isles to Mount Whitney; about 37 of them are in Yosemite, over Cathedral Pass and up Lyell Canyon to Donohue Pass (11,056 feet), where the park ends and the Ansel Adams Wilderness (the Minarets Wilderness, renamed in 1984) begins. The 1964 Wilderness Act defines wilderness as a place 'where man himself is a visitor who does not remain'; the 1984 California Wilderness Act made about 94 percent of Yosemite designated wilderness (the Park Service says nearly 95). The High Sierra Camps are not in it: they're left out as enclaves. Dramatized: Hodges, hired in 1918, issuing permits, which Yosemite required only from about the early 1970s; her ride with gate money is from accounts of her patrols between Tuolumne and the Valley. To verify: the details of that ride. The country was never empty: people lived in and crossed it for thousands of years before any of these laws, and how the game tells that waits on tribal review.",
	"hodges_blaze_government": "Documented: the U.S. Army patrolled Yosemite National Park every summer from 1891 until 1914 (Camp A.E. Wood at Wawona, 1891-1906, then a post in the Valley); civilian rangers took over after. Buffalo Soldiers served among them: a detachment of Company H, 24th Infantry, for a few weeks in 1899; Troops K and L of the 9th Cavalry in 1903; and Troops C and D of the 9th Cavalry in 1904 under Maj. John Bigelow Jr. (Capt. Charles Young's 9th Cavalry troops were at Sequoia and General Grant in 1903, not Yosemite.) Army patrol routes were described as \"quite well marked all the way with the distinctive government blaze, which is a T\" (Bingaman, Pathways, on the 1895 routes); no source says what the T stood for, and other Army blazes were diamond-shaped. Sources: NPS, Buffalo Soldiers (nps.gov/yose/learn/historyculture/buffalo-soldiers.htm); NPS Presidio, Patrolling Sequoia National Park (nps.gov/prsf); NPS, Camp A.E. Wood (nps.gov/yose/blogs/camp-ae-wood-the-original-wawona-campground.htm); John W. Bingaman, Pathways: A Story of Trails and Men (1968), at yosemite.ca.us/library/pathways. Dramatized: Hodges (hired 1918) reading the Army's files, the patrol map and its exact route, and every blaze the player finds: whether any T blazes survive today is unverified, and the game's are placed by the game. No documented name of an individual Buffalo Soldier who served in Yosemite was found; none is invented. The Army patrolled to enforce park rules on everyone, including Native people whose homeland this was and is; how that history is told here waits on review with the seven associated tribes.",
	"hodges_blaze_sheep": "Documented: from 1892-93, under Capt. A.E. Wood of the 4th Cavalry, the Army escorted trespassing sheepherders out of one side of the park while sending their flocks out a different side, since it had no legal power to punish them; NPS notes the officers' claims of success were overstated. The acting superintendents' reports describe the herders as mostly foreign-born: Mexican, Portuguese and French, with Chileans and Basques named in other histories. Herders carved trees (arborglyphs); NPS notes Yosemite has very few aspens, so most of its arborglyphs are on lodgepole pine, documented in the upper Merced watershed, Spiller Canyon and Virginia Canyon, the oldest known from 1875, and few can be confirmed as Basque. Aspens live about a century, so 1890s aspen carvings are mostly gone. Soldiers carved trees too. Sources: NPS, Basque Sheepherders (nps.gov/yose/learn/historyculture/basque-sheepherders.htm); NPS Great Basin, Basque Sheepherder Aspen Carvings; Bingaman, Pathways, Army reports. Dramatized: the three carvings (the initials, the Azores, the sheep), their places and dates, and Hodges's lines.",
	"hodges_blaze_gap": "Documented: the Snow Creek Trail climbs from Tenaya Canyon by Mirror Lake to the high country, and the Clouds Rest trail runs from the Sunrise country toward Little Yosemite. In 1904 the 9th Cavalry built an arboretum beside Camp A.E. Wood at Wawona: Maj. John Bigelow Jr. asked for it, and three Buffalo Soldiers built and kept it, which NPS calls the very first marked nature trail in the national park system (nps.gov/yose/learn/historyculture/buffalo-soldiers.htm; nps.gov/yose/blogs/camp-ae-wood-the-original-wawona-campground.htm). Dramatized: the gap in the Army's map, the route over Clouds Rest and down Snow Creek, the blazes on it, Hodges's lettered boards (the Wawona one stands by the History Center, not at the old camp), and the rubbings. Taking a rubbing is gentle on bark, but the game never has anyone cut a mark: carving or blazing trees in the park today is vandalism. The high country's routes were walked long before the Army; how the game tells that waits on tribal review.",
	"hodges_first_night": "Documented: Yosemite requires a wilderness permit for overnight trips, Little Yosemite Valley is a backcountry camp above Nevada Fall on the way to Half Dome, and food must be stored in bear-resistant canisters or lockers. Dramatized: Hodges handing out permits and canisters, which came long after her time.",
	"anderson_cables": "Documented: the Sierra Club put up the first cables on Half Dome's back in 1919, roughly along George Anderson's 1875 route, and the posts go up for the summer and come down for the winter. Dramatized: Anderson, who died in 1884, seeing them.",
	"muir_south_dome": "Documented: John Muir climbed Half Dome in November 1875, a few weeks after George Anderson's first ascent, using Anderson's rope, and wrote of the view in The Yosemite (1912). A glory, the ring of rainbow light around your own shadow on cloud or mist with the sun behind you, is a real effect, often called the Brocken specter. The John Muir Trail, named for him after his death in 1914, was built from 1915 to 1938 and runs from Happy Isles past Little Yosemite Valley to Mount Whitney. Dramatized: the errand, the cloud sea on the morning you go, and his words here. To verify: whether Muir saw a glory from the Dome, against The Yosemite's chapter on the South Dome.",
	"ansel_diving_board": "Documented: Ansel Adams made 'Monolith, the Face of Half Dome' from the Diving Board in April 1927, using a red filter to darken the sky, and later called it his first visualized photograph. Dramatized: his cam, and sending you there.",
	"anderson_half_dome": "Documented: George Anderson, a Scottish-born blacksmith, reached the top of Half Dome in October 1875 by drilling holes, setting iron pins, and roping between them. Later cables roughly follow his line. His beans are dramatized.",
	"robbins_clean": "Documented: Royal Robbins, Jerry Gallwas, and Mike Sherrick climbed Half Dome's northwest face in five days in 1957. Warren Harding's team finished the Nose in 1958, and Robbins's party repeated it in 1960 in about a week, without fixed ropes to the ground. Robbins and his wife made the first ascent of Nutcracker in 1967, protecting it with nuts to show that clean climbing worked. He was among the Tahquitz climbers who worked out the decimal grades in the 1950s. His lines here are dramatized; his portrayal is to be confirmed with his family.",
	"salathe_steel": "Documented: John Salathé and Anton (Ax) Nelson climbed the Lost Arrow Chimney over five days in 1947, and Salathé and Allen Steck climbed Sentinel Rock's north wall from June 30 to July 4, 1950, short of water, using aid where they had to. Today the route is climbed free and graded 5.10b (some guides say 5.9). Salathé's hard-steel pitons are often said to come from Model A Ford axles; that story is told several ways. The axle errand is dramatized.",
	"johnson_astroman": "Documented: Beverly Johnson made the first all-woman ascent of El Capitan in 1973 and in 1978 soloed the Dihedral Wall in ten days. Washington Column's east face was first climbed with aid in 1959 by a party led by Warren Harding, and freed in 1975 as Astroman. Dramatized: her sending you up it.",
	"robbins_roof": "Documented: Separate Reality was first climbed free in 1978, and climbers still argue over whether it's 5.11d or 5.12a. Spring-loaded camming devices first went on sale that same year. Dramatized: Beverly Johnson sending you there, and handing over the new cams.",
	"harding_summit": "Documented: Warren Harding's team climbed the Nose in 47 days spread over about 16 months, from July 1957 to November 12, 1958, after Harding drilled some 28 bolts up the final headwall through the night. Royal Robbins's party made the second ascent in 1960 in about a week, and in 1975 a party climbed it in a single day. Dramatized: the free climb. The Nose wasn't climbed free until 1993, and its real grade is 5.14a; the game calls it 5.13.",
	"lucy_basket": "Documented: Lucy Telles demonstrated weaving at the Yosemite Museum for many years, and between 1929 and 1933 wove one of the largest baskets of its kind, now in the museum's collection. Her words here were reviewed with the associated tribes.",
	"muir_cathedral": "Documented: John Muir climbed Cathedral Peak in September 1869 and wrote in My First Summer in the Sierra that it was his first time at church in California. His lines here paraphrase him.",
	"muir_glacier": "Documented: in 1872 Muir set stakes in the ice on Mount Maclure, next to Mount Lyell, and measured them moving, proof of living glaciers, against Josiah Whitney's claim that the valley floor had simply dropped. Muir often wrote dismissively of Native people; the line on this page is the game's, not his.",
	"bethel_trade": "Documented: Carrie Bethel's baskets won prizes at Yosemite Indian Field Days and are in the Yosemite Museum, and trade across the Sierra passes, pine nuts among it, is well recorded. Her words here were reviewed with the associated tribes.",
	"clark_last_page": "These blank pages are the game's, not a historical record. Families decided what to share with outsiders and what to keep, and the game leaves that choice with them.",
	"clark_big_trees": "Real: Clark settled at Wawona in 1856 and explored the Mariposa Grove in 1857, and the 1864 Grant protected the valley and the grove together. Dramatized: the cone and his words. The answer came a century later: studies in the 1960s found sequoias need fire to open their cones and clear the ground for seedlings, and the park has set careful fires in its groves since the early 1970s.",
	"enid_dawn_chorus": "Real: Enid Michael was one of the first women ranger-naturalists in the Park Service, from 1921, and wrote hundreds of short pieces on Yosemite's birds and flowers for Yosemite Nature Notes. Dramatized: this count, and its trip to Clare Hodges, whose one season as a ranger (1918) came before Michael's.",
	"hodges_bear_season": "Real: Yosemite's black bears feed hard in fall, and the old orchard by Curry Village still draws them. Bears were fed for crowds in the park from the 1920s until 1940; today every campsite has a bear box. Grizzlies are gone from the park; the last is usually dated to the 1890s. Dramatized: this patrol, and Lamon's bears.",
	"degnan_snowbound": "Real: the Yosemite Valley Railroad ran from Merced up the Merced River canyon to El Portal from 1907 to 1945, all year, and made winter trips to the valley practical. The Degnans' bakery fed the valley from the 1880s. Dramatized: this sack of flour, the toyon on the loaves, and the pudding.",
	"muir_soda_springs": "Real: Muir and Johnson camped in Tuolumne Meadows in 1889 and planned a campaign; Johnson's Century Magazine printed Muir's articles, and Congress created Yosemite National Park around the state-held valley in 1890. Muir herded sheep here in 1869 and later called them hoofed locusts. Dramatized: the supper and Muir's words. Those park lines were drawn without asking the Native people whose homeland it was.",
	"enid_press": "Documented: the Yosemite Museum keeps a herbarium of pressed park plants, and Enid Michael, who tended its wildflower garden, collected for it. Collecting plants in a national park takes a permit. Dramatized: the old press, its bare sheets, and the lost Guardian, all invented for the game.",
	"hodges_herbarium": "Documented: California appointed Guardians of the Yosemite Grant from 1866 until the Valley was returned to the federal government in 1906. Galen Clark served twice, with James Hutchings and Walter Dennison among those between his terms. Dramatized: the station herbarium and Hodges's files.",
	"clark_grove_sprigs": "Documented: Galen Clark chose his own grave in the Yosemite Valley cemetery and planted giant sequoia seedlings around it, years before he died in 1910. Dramatized: the tin box under the Royal Arches.",
	"muir_cassiope": "Documented: in My First Summer in the Sierra Muir wrote of hunting all summer of 1869 for Cassiope, the white mountain heather, and finding it at last that September in front of Cathedral Peak. Dramatized: the errand, and his words here.",
	"grinnell_field_notes": "Documented: Joseph Grinnell (1877 to 1939), first director of the Museum of Vertebrate Zoology at Berkeley, led its survey of Yosemite's animals from 1914 to 1920 and taught a strict method of field notes: a journal, species accounts and a catalog, with date, place and height for every record. Dramatized: meeting him at the Museum, and his words here.",
	"grinnell_life_zones": "Documented: Grinnell and Tracy Storer's crews (among them Walter Taylor, Joseph Dixon and Charles Camp) worked a strip from the San Joaquin Valley across the park to Mono Lake and published Animal Life in the Yosemite in 1924, sorted by C. Hart Merriam's life zones. Ecologists now draw the bands as vegetation zones, but the stack up the mountain is real. Dramatized: the errand.",
	"enid_above_trees": "Documented: Enid Michael, a ranger-naturalist from 1921 to 1942, climbed widely in the high country with her husband Charles, and the alpine plants here grow on the passes over Vogelsang, Donohue, Gaylor and Mono. Collecting in a national park takes a permit, and alpine cushion plants can be decades old. Dramatized: her errand, and the Vogelsang stay.",
	"grinnell_century": "Documented: in 1910 Grinnell wrote that the value of his museum's field notes might only be realized after many years, possibly a century. From 2003 the Grinnell Resurvey walked his Yosemite transect again (Moritz and others, Science, 2008): about half of the small mammals had shifted their ranges, most of them upslope, the alpine chipmunk's lower edge by roughly 500 meters, while some did not move at all. Dramatized: Grinnell's words to you.",
	"clark_guardian_rounds": "Documented: the High Sierra Camps were set up from 1916 on, and the five-camp loop out of Tuolumne Meadows (Glen Aulin, May Lake, Sunrise, Merced Lake, Vogelsang) has been walked since Sunrise opened in 1961, supplied by mule strings and kept by seasonal crews; the camps have shut some summers for snow or war. Invented: the pages, their writers and the Guardian's rounds. Galen Clark died in 1910, before the camps, so he speaks only of what the packers tell him. The high country's trails follow much older routes of the people who lived and traded here; how the game tells that waits on tribal review.",
	"lost_guardian": "Invented for the game: there was no missing Guardian, no cave, and no mirror, and the sightings people pass on are the game's. Documented: the Guardian's office ended in 1906, and this valley has been looked after by a great many people before, during, and since, the seven traditionally associated tribes first among them.",
	"anderson_mist_steps": "Documented: the Civilian Conservation Corps ran camps in Yosemite from 1933 to 1942, and its crews built and rebuilt many of the park's trails, bridges and campgrounds. Trail crews still set the Mist Trail's granite steps by hand with rock bars, and high water and rockfall still wash sections out. Dramatized: George Anderson, who died in 1884, on the crew, and these four steps.",
	"enid_cooks_meadow": "Documented: Himalayan blackberry, bull thistle and velvet grass are among the non-native plants that the park's crews and volunteers pull from Yosemite Valley's meadows, and boardwalks and fences in Cook's Meadow keep walkers off the wet ground so trampled paths can grow back. Dramatized: Enid Michael directing the work, which came long after her time.",
	"muir_hoofed_locusts": "Documented: sheep grazed the Sierra high country from the 1860s, when droughts drove flocks up out of the Central Valley, into the early 1900s; the park service estimates that as many as 15,000 sheep grazed Tuolumne Meadows in the summer of 1870 (NPS, Basque Sheepherders). In 1869 Muir went up with Pat Delaney's flock, minded by the shepherd Billy, and in My First Summer in the Sierra (1911) wrote that 'almost every leaf that these hoofed locusts can reach within a radius of a mile or two from camp has been devoured'; in The Mountains of California (1894) he wrote of 'flocks of hoofed locusts, sweeping over the ground like a fire.' Filling gullies and ditches to raise a meadow's water table is real park work: Wawona Meadow's 1930s ditch was filled in 2010, and the Ackerson Meadow gully in 2023 to 2024 (NPS). Dramatized: the gully, the plugs and the stock rut at Cathedral Lakes, which are invented; the documented damage was worst in Tuolumne Meadows and around Mount Lyell. Lodgepoles moving into meadows is blamed on grazing, fire suppression and dry years together, not on sheep alone.",
	"enid_meadow_remembers": "Documented: crews in Tuolumne Meadows have pulled lodgepole saplings from the meadow (California Conservation Corps, 2007; Yosemite Conservancy projects, 2022 and 2024), planted sedge (about 40,000 Carex scopulorum seedlings from 2016) and sod plugs taken from nearby sedges (Wawona), spread locally collected native seed, and closed and replanted informal trails; repeat photography from fixed photo points is a standard way to watch the change. Upswept moonwort (Botrychium ascendens) is a small fern of wet meadows, fens and seeps, ranked rare in California (CNPS 2B.2) and recorded in Yosemite. Dramatized: the meadow's timetable, which a real meadow can take decades to keep, and the moonwort coming back to it, which stands for what a raised water table makes possible; Enid Michael's part, which came long after her time.",
	"clark_grove_fire": "Documented: giant sequoias need fire. Its heat opens their cones and a burn clears the litter down to the bare mineral soil their seedlings need, which studies in the 1960s showed, and the Park Service has set prescribed fires in the Mariposa Grove since the early 1970s. For most of Clark's life fires were put out wherever they could be. Dramatized: Clark at a burn. The people who lived here burned these woods and meadows long before the park; how the game tells that history waits on tribal review.",
	"hodges_bear_boxes": "Documented: Yosemite's black bears den in winter but can wake and forage on warm days. Steel food lockers now stand at campsites across the park, and after the park's bear program took hold, bear incidents fell sharply from their peak in the late 1990s. Dramatized: Hodges, a ranger in 1918, putting them in.",
	"clark_guardian_year": "Invented for the game: the Guardian's Year. Documented: trail crews, restoration crews, fire crews and wildlife staff do this work in Yosemite every year, with volunteers and partners, the traditionally associated tribes among them.",
	"enid_spring_moonbow": "Real: full-moon lunar rainbows form in the spray of Lower Yosemite Fall during spring snowmelt, and Enid Michael led spring wildflower walks as a ranger-naturalist from 1921. Dramatized: her wildflower honey cake, the field table, and sending you to Hodges.",
	"curry_summer_firefall": "Real: Camp Curry celebrated the Fourth of July with outdoor suppers and the nightly Firefall of red-fir bark embers pushed off Glacier Point until 1968, and Sierra summer afternoons regularly build cumulus storms over the high country. Dramatized: the cobbler errand and McCauley tending the coals alongside Jennie Curry.",
	"lamon_fall_meadow": "Real: Mirror Lake fills with spring snowmelt from Tenaya Creek and dries back into a sandy meadow by fall, and since 2004 volunteers have gathered each autumn for the Yosemite Facelift park cleanup. Dramatized: James Lamon, who died in 1875, cooking for the Facelift crew and building the workbench with Wren.",
	"ansel_winter_horsetail": "Real: the Ahwahnee's Bracebridge Dinner has been staged at Christmas since 1927, directed for decades by Ansel Adams, and on clear evenings in mid-to-late February the setting sun lights Horsetail Fall on El Capitan's east shoulder like glowing embers (first widely photographed by Galen Rowell in 1973). Dramatized: the wassail errand and hearth kettle.",
	"hill_painters_light": "Documented: Thomas Hill (1829–1908) built his Wawona studio in 1886 and painted Yosemite for decades, returning again and again to Bridalveil Fall and the view down the canyon. Dramatized: his errand for spring mist, and the golden warmth filter for your camera.",
	"hill_last_canvas": "Documented: Hill kept painting at Wawona into his final years and left hundreds of Yosemite oils and field studies; his studio still stands in the Pioneer Yosemite History Center. Dramatized: the oil study he gives you for camp.",
	"matthes_reading_ice": "Documented: François Matthes (1874–1948) mapped Yosemite Valley for the U.S. Geological Survey in 1905 to 1906 and published Geologic History of the Yosemite Valley (Professional Paper 160) in 1930, showing that both rivers and glaciers carved the valley. Dramatized: his hut at Glacier Point and sending you to sketch the valley walls.",
	"fiore_beginners": "Documented: Nic Fiore (about 1920 to 2009), from Montreal, taught skiing for the Canadian army from 1940 and then in the Laurentians, and came to Badger Pass in 1947, at 27, to teach under ski school director Luggi Foeger. By his own story, on first seeing the Valley's walls he asked Foeger where the beginners ski. He directed the Yosemite ski school for about 45 years, was its ambassador from 2001 and retired in 2004; he and the school taught some 137,500 people to ski. He wrote So You Want to Ski (1965), ran dry-land ski schools in the 1950s and 1960s, and from 1966 also directed the High Sierra Camps in summer. Sources: California Outdoors Hall of Fame; Yosemite Winter Club obituary (SkiTrax, June 2009); Los Angeles Times obituary (June 2009). Dramatized: Foeger's laughing, the lesson on the green run, and Fiore's words here. He died in 2009, so his portrayal should be confirmed with his family.",
	"fiore_ski_test": "Documented: from 1966 Nic Fiore directed the High Sierra Camps in summer, walking between them. The Tioga Road closes each winter, and skiers reach Tuolumne Meadows then on their own legs, by Snow Creek from the Valley, along the Tioga Road, or over from the east side. Dramatized: his ski test, his touring skis and everything he says here. He died in 2009, so his portrayal should be confirmed with his family.",
	"matthes_little_ice_age": "Documented: John Muir set stakes across the Maclure Glacier on August 21, 1872 and found on October 6 that the fastest had moved 47 inches, about an inch a day. François Matthes introduced the term \"little ice age\" in a 1939 report of the American Geophysical Union's Committee on Glaciers, arguing that the Sierra's small glaciers formed within the last few thousand years and are not remnants of the Pleistocene ice. Park naturalists surveyed the Lyell and Maclure glaciers yearly from the 1930s. A survey published in 2013 found the Maclure still moving about an inch a day and the Lyell stopped. Dana Meadows' kettle ponds and the old glacier that crossed Mono Pass into Bloody Canyon are as geologists describe them. Dramatized: Matthes sending you to sight the line and walk the three places, his range pole and his chart.",
	"salathe_five_days": "Documented: in August 1946 John Salathé roped down alone to the notch behind the Lost Arrow, found the ledge that carries his name, and climbed part of the spire solo on his hard-steel pitons; a second try with John Thune stopped short of the top. On September 2, 1946 Fritz Lippmann, Jack Arnold, Anton Nelson and Robin Hansen got a line over the tip from the rim and reached the summit on it. In September 1947 Salathé and Nelson climbed the Lost Arrow Chimney from the ground in five days, the longest climb yet done in the Valley, short of water throughout. Royal Robbins, Tom Frost and Chuck Pratt named the Salathé Wall on El Capitan in 1961 and placed 13 bolts on it. Dick Leonard's \"nightmare\" remark is quoted in Steve Roper's Camp 4. Dramatized: the evening at the Camp 4 fire and the details of the bivouacs, the anvil and the hammer.",
	"kochakji_wagon_road": "Documented: George W. Chase posted a claim on Tioga Hill in 1860; William Brusky, a sheepherder, found it again about 1874 or 1875, and the Tioga Mining District was organized in 1878 with more than 350 claims. The Great Sierra Consolidated Silver Company (1881) worked the Sheepherder lode from Dana, then from Bennettville, which had a post office from 1882 to 1884. In the winter of 1882 eight tons of machinery were sledded up from Lundy in about two months, and an avalanche killed two men. The Great Sierra Wagon Road was built in 130 days in 1883, 56 miles from Crocker's Station, by a crew of about 160, most of them Chinese. The tunnel reached 1,784 feet without finding ore, and work stopped in 1884 after more than $300,000 had been spent. Stephen Mather and others bought the road for $15,500 in 1915 and gave it to the park. Orlando Fuller located the Golden Crown at Mono Pass in 1879. Camping is not allowed in the Gaylor Creek, Dana Fork or Parker Pass Creek watersheds. Dramatized: the letter, the tin lantern, and Michael Kochakji, who is invented.",
	"muir_tuolumne_canyon": "Documented: John Muir explored the Grand Canyon of the Tuolumne in the early 1870s and published \"Explorations in the Great Tuolumne Cañon\" in the Overland Monthly in August 1873. Robert M. Price named Muir Gorge for him in 1894, \"the first man to go through the canyon.\" The trail leaves the river to climb around the gorge. Park crews finished the trail through the canyon in 1925. From Glen Aulin the falls are California, LeConte and Waterwheel; the wheels show at high water in early summer. The Raker Act of 1913 allowed the dam at Hetch Hetchy; O'Shaughnessy Dam was finished in 1923 and raised in 1938. Dramatized: Muir sending you, his alder staff, and everything he says about the dam, which was finished after his death in 1914. In the game the trip comes out at White Wolf, the usual way; the real trail on from Pate Valley to Hetch Hetchy over Rancheria Mountain is not built here.",
	"grinnell_silent_shore": "Documented: Joseph Grinnell and Tracy Storer, in Animal Life in the Yosemite (1924), called the yellow-legged frog the commonest amphibian in most of the Yosemite section, and wrote that the advent of fish in a lake \"sooner or later nearly or quite eliminates the frogs.\" Yosemite's waters above the Valley's waterfalls had no fish until trout were first planted in 1877; the last were planted in 1990, and stocking formally ended in 1991. The Sierra Nevada yellow-legged frog is gone from about 95 percent of its former range, from introduced trout and the chytrid fungus, and was listed as endangered in 2014. Its tadpoles take up to four years to become frogs, so they need lakes deep enough not to freeze solid. Since 2007 the park has removed fish from some lakes to bring the frogs back. Dramatized: Greg, who is invented; which of these lakes hold trout or frogs (nothing lake by lake is published, and the park does not name its frog lakes); the tarn under Sunrise Mountain and what lives in it; Grinnell's dip net.",
	"matthes_glacial_erratic": "Documented: Matthes traced glacial erratics perched high on Yosemite's granite domes and ridges to prove how deep the Pleistocene ice had stood. Dramatized: his rock-reading lessons and your granite-reader skill.",
	"tie_sing_white_linen": "Documented: Tie Sing (spelled Ty Sing by Horace Albright), born in Nevada to Chinese immigrant parents, cooked for U.S. Geological Survey field parties for about thirty years, from about 1888. In July 1915 the Survey's chief geographer, R. B. Marshall, lent him to Stephen Mather's mountain party in the southern Sierra (Giant Forest to Mount Whitney). Albright recorded the white linen washed and ironed daily, a plum pudding with brandy sauce, and a last-night pastry holding a note for each man in Chinese and English; Marshall's read \"Chief, long may you search the mountains.\" The party's members helped win the National Park Service in 1916. The USGS named Sing Peak, on Yosemite's southern boundary, for him in 1899. He worked through the Chinese Exclusion era, and Chinese crews built the Wawona Road (1874 to 1875) and the Great Sierra Wagon Road (1882 to 1883). He died on August 19, 1918, when a Survey wagon overturned on Bird Creek Road in San Benito County. Dramatized: a Survey camp at Ostrander Lake, his stove, crock and kitchen boxes, cooking for Matthes (who mapped Yosemite Valley in 1905 to 1906; no record puts them in one party), and his words. Sources: NPS, Chinese Immigrants in Yosemite; NPS, 50 Nifty Finds #12: Glamping Gear; Albright and Schenck, Creating the National Park Service: The Missing Years (1999), ch. 7.",
	"harding_scope_check": "Documented: Warren Harding's team climbed the Nose in 47 days over about 16 months (1957 to 1958), hauling water and supplies in plain sight of watchers in El Capitan Meadow, and white-throated swifts nest on the upper walls. Dramatized: Dot Pemberton (invented), her tally sheet, and Harding sending you to speak with her before the free climb.",
	"leonard_north_rim": "Documented: before and alongside the 1934 ascent of Higher Cathedral Spire, Dick Leonard and the Sierra Club Rock Climbing Section studied Robert Underhill's 1931 Sierra Club Bulletin rope-work paper and scouted approaches and terrain across Yosemite's rims. Dramatized: sending you over Eagle Peak, North Dome and Indian Rock after the Spire, and the club brass compass.",
	"matthes_tenaya_polish": "Documented: François Matthes mapped the Tenaya Canyon glacier's path joining the main Merced ice stream (USGS Professional Paper 160, 1930); exfoliating granite sheets, perched erratics and glacial polish are prominent above Tenaya Lake and along Tenaya Canyon, and John Muir described the shining polish in 1869. Dramatized: Matthes's errand and the polished granite sample by the gear tent (visitors must not collect rock in the park).",
}


## The pages written so far, front pages first, each a Dictionary with "by",
## "text", "notes", "history", and "review". "notes" holds the margin notes
## written so far, which the journal shows with the page. "history" is the
## page's source note, kept for tests and tools; it isn't shown.
static func written() -> Array[Dictionary]:
	var front: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	var noted := {}
	for page: Dictionary in PAGES:
		if not QuestLog.is_completed(page.quest):
			continue
		var notes := PackedStringArray()
		for note: Dictionary in page.get("notes", []):
			if QuestLog.is_completed(note.quest):
				notes.append(note.text)
		var history: String = "" if noted.has(page.quest) else HISTORY.get(page.quest, "")
		noted[page.quest] = true
		var shown := {"by": page.by, "text": page.text, "notes": notes, "history": history, "review": page.get("review", false)}
		(front if page.get("front", false) else rest).append(shown)
	return front + rest


## What to tell the player when [param quest_id] is finished: which pages it
## wrote in the Register. Narrator lines, or [].
static func on_completed(quest_id: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var hands := PackedStringArray()
	for page: Dictionary in PAGES:
		if page.quest == quest_id:
			hands.append(page.by)
	if hands.is_empty():
		return lines
	lines.append({"speaker": "", "text": "New in the Register: %s." % (
		"a page from %s" % hands[0] if hands.size() == 1 else "pages from %s" % " and ".join(hands))})
	return lines
