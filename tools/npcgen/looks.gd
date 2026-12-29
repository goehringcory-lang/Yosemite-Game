extends RefCounted
## How each person looks, for tools/npcgen/npcgen.gd. Keys match the
## character id (data/characters/<id>.tres) or visitor id.
##
## Looks follow each person's era and documented photographs where they
## exist. Native people are drawn in the everyday clothes they wore in
## photographs of their time, never regalia. Their looks have been reviewed
## with the associated tribes, like their dialogue.
##
## Keys (all optional):
##   skin, hair, eyes           hex colors
##   hair_style                 short, long, braid, bun, bald, balding (dark sides and back),
##                              wild, none
##   beard                      none, mustache, goatee, short, long (+ beard_color)
##   hat                        wide, campaign, fedora, bowler, top, cap, painter_cap,
##                              beanie, bonnet, scarf, headband, helmet, toque, cowboy (+ hat_color, hat_band)
##   top, top2                  shirt color, accent color
##   top_style                  shirt, vest, suspenders, jacket, plaid, sweater, coat,
##                              shawl, blouse, stripes, vneck (over a turtleneck of top2)
##   bottom, bottom_style       pants, knickers, skirt, dress (uses top color), coat_long
##   shoes, socks, sleeve, collar, belt, apron, bandana, badge, glasses, chaps (leather over the legs)
##   aviators                   lens color: wire-framed teardrop sunglasses
##   gloves                     leather color
##   grin                       true: their easy smile shows teeth (portrait)
##   waves                      true: long hair falls in loose waves from a side part (portrait)
##   lashes                     true: long lashes (portrait)
##   tattoos                    ink color, on bare arms (set sleeve to the skin)
##   pack                       pack, frame_pack, haul_bag (+ pack_color)
##   carry                      rope, chalk_bag, book, register, basket, loaf, hammer,
##                              drill, camera, stick, cane, ski_pole, parasol, suitcase, rod, shovel,
##                              notebook, apple, lantern, acorn, map

const SKIN_LIGHT := "f0c8a0"
const SKIN_FAIR := "e0ac7e"
const SKIN_TAN := "c8905e"
const SKIN_BROWN := "a8703f"
const SKIN_DEEP := "7e4c2a"

## The player: a ranger-naturalist's wide hat, a red work shirt and a small
## pack. Drawn to assets/sprites/player.png (not a character id, so it is not
## in LOOKS).
const PLAYER := {
	"skin": SKIN_FAIR, "hair": "5a3a22", "hat": "wide", "hat_color": "7a5232", "hat_band": "3a2a20",
	"top": "b3362b", "top_style": "shirt", "bottom": "3b4660", "shoes": "3a2a20",
	"pack": "pack", "pack_color": "8a5a30", "belt": "5a3622",
}

const LOOKS := {
	# ------------------------------------------------ Valley floor, Chapter 1
	"galen_clark": {
		"skin": SKIN_FAIR, "hair": "e8e4dc", "beard": "long", "hat": "wide", "hat_color": "3a3230",
		"top": "3a3a42", "top_style": "coat", "top2": "22222a", "bottom": "3a3a42", "bottom_style": "coat_long",
		"collar": "e8e0d0", "carry": ["register"],
	},
	"james_lamon": {
		"skin": SKIN_FAIR, "hair": "6a4a2a", "beard": "short", "hat": "wide", "hat_color": "c8a860",
		"top": "a83a2a", "top_style": "suspenders", "top2": "4a3020", "bottom": "5a4a3a", "carry": ["apple"],
	},
	"tenaya": {
		"skin": SKIN_BROWN, "hair": "1a1410", "hair_style": "long",
		"top": "8a6a48", "top_style": "shirt", "bottom": "5a4632", "shoes": "6a4a30",
	},
	"maggie_howard": {
		"skin": SKIN_BROWN, "hair": "2a2220", "hat": "scarf", "hat_color": "a83838",
		"top": "3a4a7a", "top_style": "blouse", "top2": "e0d8c8", "bottom_style": "dress",
		"apron": "d8d0c0", "carry": ["acorn"],
	},
	"bridget_degnan": {
		"skin": SKIN_LIGHT, "hair": "8a4a2a", "hair_style": "bun",
		"top": "4a6a8a", "top_style": "blouse", "top2": "e8e8e0", "bottom_style": "dress",
		"apron": "f0ece0", "carry": ["loaf"],
	},
	"dick_leonard": {
		"skin": SKIN_FAIR, "hair": "3a2a1a",
		"top": "5a738f", "top_style": "shirt", "bottom": "a89870", "bottom_style": "knickers",
		"socks": "7a6a5a", "carry": ["rope"],
	},
	"jules_eichorn": {
		"skin": SKIN_FAIR, "hair": "8a6a3a",
		"top": "7a7a72", "top_style": "sweater", "top2": "5a5a52", "bottom": "b0a078", "bottom_style": "knickers",
		"socks": "8a3a2a", "carry": ["rope"],
	},
	"bestor_robinson": {
		"skin": SKIN_FAIR, "hair": "4a3a2a", "hat": "fedora", "hat_color": "6a5a48", "glasses": true,
		"top": "b09a70", "top_style": "jacket", "top2": "8a7650", "bottom": "6a5a48", "carry": ["hammer"],
	},
	"jennie_curry": {
		"skin": SKIN_LIGHT, "hair": "b0aaa0", "hair_style": "bun",
		"top": "2a2a38", "top_style": "blouse", "top2": "f0ece0", "bottom_style": "dress", "collar": "f0ece0",
		"carry": ["lantern"],
	},
	"george_anderson": {
		"skin": SKIN_FAIR, "hair": "8a5a2a", "beard": "short", "hat": "cap", "hat_color": "2a3040",
		"top": "7a2a2a", "top_style": "shirt", "bottom": "3a3a48", "belt": "3a2a1a", "carry": ["drill"],
	},
	"clare_hodges": {
		"skin": SKIN_LIGHT, "hair": "6a4028", "hair_style": "bun", "hat": "campaign", "hat_color": "8a7048",
		"top": "7a7248", "top_style": "jacket", "top2": "5a5434", "bottom": "7a7248", "badge": true,
		"belt": "4a3020", "shoes": "4a3020",
	},
	"ansel_adams": {
		"skin": SKIN_FAIR, "hair": "5a5048", "beard": "short", "beard_color": "8a8278", "hat": "campaign",
		"hat_color": "4a4038", "top": "3a3a38", "top_style": "jacket", "top2": "6a6a60", "bottom": "5a5a52",
		"carry": ["camera"],
	},
	"lucy_telles": {
		"skin": SKIN_BROWN, "hair": "1e1814", "hair_style": "bun",
		"top": "7a3a4a", "top_style": "blouse", "top2": "d8c8b8", "bottom_style": "dress",
		"apron": "c8c0a8", "carry": ["basket"],
	},
	"maria_lebrado": {
		"skin": SKIN_BROWN, "hair": "c8c4bc", "hair_style": "bun",
		"top": "2a2a30", "top_style": "shawl", "top2": "6a4a5a", "bottom_style": "dress", "carry": ["cane"],
	},
	# ------------------------------------------------ The rim, Chapter 2
	"james_mccauley": {
		"skin": SKIN_FAIR, "hair": "5a3a22", "beard": "mustache", "hat": "bowler", "hat_color": "2a2420",
		"top": "e0d8c8", "top_style": "vest", "top2": "4a3a3a", "bottom": "3a3430", "sleeve": "d8d0c0",
	},
	"enid_michael": {
		"skin": SKIN_LIGHT, "hair": "5a4030", "hair_style": "bun", "hat": "wide", "hat_color": "c8b080",
		"top": "a8a078", "top_style": "blouse", "top2": "e8e0c8", "bottom": "7a6a48", "bottom_style": "skirt",
		"carry": ["notebook"],
	},
	# ------------------------------------------------ Camp 4, Chapters 3–4
	"royal_robbins": {
		"skin": SKIN_FAIR, "hair": "4a3a2a", "hat": "painter_cap", "hat_color": "e8e8e0", "glasses": true,
		"top": "5a7aa0", "top_style": "shirt", "bottom": "d8d0b8", "carry": ["rope", "chalk_bag"],
	},
	"john_salathe": {
		"skin": SKIN_FAIR, "hair": "a8a098", "hair_style": "bald",
		"top": "8a8a7a", "top_style": "shirt", "bottom": "4a4a48", "apron": "5a3a22", "carry": ["hammer"],
	},
	"warren_harding": {
		"skin": SKIN_FAIR, "hair": "2a2018", "hair_style": "wild", "beard": "goatee",
		"top": "a83a2a", "top_style": "plaid", "top2": "3a1a1a", "bottom": "4a5068", "pack": "haul_bag",
		"pack_color": "5a6a3a", "carry": ["hammer"],
	},
	"beverly_johnson": {
		"skin": SKIN_LIGHT, "hair": "d8b060", "hair_style": "long",
		"top": "c84a3a", "top_style": "jacket", "top2": "8a2a22", "bottom": "3a4a6a", "bandana": "3a6a9a",
		"carry": ["rope", "chalk_bag"],
	},
	# ------------------------------------------------ High country, Chapter 5
	"john_muir": {
		"skin": SKIN_FAIR, "hair": "8a6040", "beard": "long", "beard_color": "9a7050",
		"top": "6a5a48", "top_style": "coat", "top2": "4a3e30", "bottom": "5a5040", "carry": ["stick"],
	},
	"carrie_bethel": {
		"skin": SKIN_BROWN, "hair": "221a16", "hat": "scarf", "hat_color": "3a6a5a",
		"top": "6a4a7a", "top_style": "blouse", "top2": "d8d0c0", "bottom_style": "dress", "carry": ["basket"],
	},

	# Chongo, the Camp 4 boulderer (a visitor, invented with a nod to the real
	# one): his old hand-made three-column sheet, now as a look, so he has
	# every pose: wild sandy hair, a dark tee, brown pants, his physics book.
	"chongo": {
		"skin": SKIN_FAIR, "hair": "a88456", "hair_style": "wild",
		"top": "343446", "top_style": "shirt", "bottom": "5a4430", "shoes": "3a2a20", "carry": ["book"],
	},
	# ------------------------------------------------ Visitors (not quest givers)
	# Everyday people from each era who walk the trails and roads. They are
	# the only people in the game who aren't historical figures, so they never
	# give quests or stand in for anyone real, and none of them is Native.
	"visitor_stage_lady": {
		"skin": SKIN_LIGHT, "hair": "6a4028", "hat": "bonnet", "hat_color": "e0d0b0",
		"top": "7a4a6a", "top_style": "blouse", "top2": "f0e8e0", "bottom_style": "dress", "carry": ["parasol"],
	},
	"visitor_stage_gent": {
		"skin": SKIN_FAIR, "hair": "3a2a1a", "beard": "mustache", "hat": "top", "hat_color": "2a2626",
		"top": "c8b890", "top_style": "coat", "top2": "a89870", "bottom": "c8b890", "bottom_style": "coat_long",
		"carry": ["suitcase"],
	},
	"visitor_motorist": {
		"skin": SKIN_TAN, "hair": "2a2018", "hat": "cap", "hat_color": "8a7a60",
		"top": "d8ccb0", "top_style": "coat", "top2": "b0a488", "bottom": "d8ccb0", "bottom_style": "coat_long",
		"carry": ["map"],
	},
	"visitor_ccc_worker": {
		"skin": SKIN_DEEP, "hair": "1a1410", "hat": "campaign", "hat_color": "7a6a48",
		"top": "8a7a50", "top_style": "shirt", "bottom": "6a5a3a", "belt": "3a2a1a", "carry": ["shovel"],
	},
	"visitor_camper": {
		"skin": SKIN_FAIR, "hair": "c8a060", "hat": "cap", "hat_color": "3a5a8a",
		"top": "3a6a4a", "top_style": "plaid", "top2": "1a3a2a", "bottom": "3a4a6a", "carry": ["lantern"],
	},
	"visitor_angler": {
		"skin": SKIN_TAN, "hair": "5a4a3a", "hat": "fedora", "hat_color": "7a7a5a",
		"top": "8a8a6a", "top_style": "vest", "top2": "5a6a4a", "bottom": "4a4a3a", "carry": ["rod"],
	},
	"visitor_backpacker": {
		"skin": SKIN_BROWN, "hair": "2a1a14", "hat": "beanie", "hat_color": "c86a2a",
		"top": "4a6a8a", "top_style": "shirt", "bottom": "8a6a4a", "pack": "frame_pack", "pack_color": "c8a030",
		"carry": ["stick"],
	},
	# Zach Jones, who DJs outside Vogelsang High Sierra Camp after dark (till
	# ten): headphones on, a warm jacket for 10,300 ft, white sneakers.
	"visitor_zach_jones": {
		"skin": SKIN_FAIR, "hair": "5a3a22", "hat": "headphones",
		"hat_color": "26262c", "hat_band": "3a3a46",
		"top": "3a4a6a", "top_style": "jacket", "top2": "2a3448", "bottom": "3a3a42", "shoes": "e8e4dc",
	},
	"visitor_dirtbag": {
		"skin": SKIN_FAIR, "hair": "a8783a", "hair_style": "long", "hat": "headband", "hat_color": "c83a3a",
		"top": "e0d8c0", "top_style": "stripes", "top2": "4a6a9a", "bottom": "e8e0c8", "carry": ["rope", "chalk_bag"],
	},
	# Crow, who camps up Tenaya Creek where nobody goes: a black tank top over
	# arms inked to the wrist, a beanie, and a beard.
	"crow": {
		"skin": SKIN_TAN, "hair": "2a2018", "beard": "goatee", "beard_color": "2a2018",
		"hat": "beanie", "hat_color": "6a7a3a", "top": "26262a", "top_style": "shirt", "sleeve": SKIN_TAN,
		"collar": "26262a", "bottom": "4a5a6e", "shoes": "4a3a2a", "tattoos": "2a3550",
	},
	"visitor_rail_passenger": {
		"skin": SKIN_TAN, "hair": "3a2a20", "hat": "bowler", "hat_color": "3a3a3a",
		"top": "4a4a58", "top_style": "jacket", "top2": "e0e0d8", "bottom": "4a4a58", "carry": ["suitcase"],
	},
	# ------------------------------------------------ Curry Village shopkeepers (unnamed)
	"curry_store_clerk": {
		"skin": SKIN_LIGHT, "hair": "5a3a24", "hair_style": "short",
		"top": "efe8d8", "top_style": "shirt", "top2": "3c6a44", "sleeve": "3c6a44", "collar": "3c6a44",
		"bottom": "4a4038", "apron": "3f7a4a", "shoes": "3a2a20",
	},
	"curry_shop_clerk": {
		"skin": SKIN_TAN, "hair": "2a1a14", "hat": "beanie", "hat_color": "c8402e",
		"top": "3a6a8a", "top_style": "jacket", "top2": "27485e", "bottom": "8a6a48", "bottom_style": "pants",
		"beard": "short", "beard_color": "2a1a14", "carry": ["rope"],
	},
	# ------------------------------------------------ Gear traders and the Village Store (unnamed)
	"camp4_rack_trader": {
		"skin": SKIN_TAN, "hair": "6a4a2a", "hair_style": "long", "hat": "headband", "hat_color": "e8a030",
		"top": "e8dcc0", "top_style": "stripes", "top2": "c8402e", "bottom": "5a6a8a", "bottom_style": "pants",
		"carry": ["rope", "chalk_bag"],
	},
	"camp4_bigwall_trader": {
		"skin": SKIN_FAIR, "hair": "3a2a1a", "beard": "short", "hat": "beanie", "hat_color": "3a5a8a",
		"top": "6a7a4a", "top_style": "plaid", "top2": "3a4a2a", "bottom": "6a5a48", "pack": "haul_bag",
		"pack_color": "c86a2a", "carry": ["hammer"],
	},
	"village_store_clerk": {
		"skin": SKIN_BROWN, "hair": "2a1a14", "hair_style": "bun",
		"top": "e8e4d8", "top_style": "shirt", "top2": "8a3a2a", "sleeve": "8a3a2a", "collar": "8a3a2a",
		"bottom": "4a4038", "apron": "8a3a2a", "shoes": "3a2a20",
	},
	# ------------------------------------------------ Mountain Shop staff (invented, not historical)
	"wren_alvarez": {
		"skin": SKIN_TAN, "hair": "3a2418", "hair_style": "braid", "hat": "headband", "hat_color": "e8b040",
		"top": "4a8a8a", "top_style": "shirt", "top2": "2f6464", "bottom": "7a6a52", "bottom_style": "knickers",
		"socks": "c8402e", "shoes": "c8502e", "pack": "pack", "pack_color": "8a5a3a", "carry": ["rope"],
	},
	# ------------------------------------------------ Curry Village's fishing guide (invented, not historical)
	"greg": {
		"skin": SKIN_FAIR, "hair": "8a5a2a", "hat": "cap", "hat_color": "c8a030",
		"beard": "short", "beard_color": "8a5a2a",
		"top": "c8b88a", "top_style": "vest", "top2": "4a6a8a", "bottom": "5a6a4a", "shoes": "4a5a3a",
		"carry": ["rod"],
	},
	# ------------------------------------------------ The Camp 4 rescue site (invented, not historical)
	# The team wears the yellow search and rescue shirt, as Yosemite's
	# rescuers do, so you can pick them out across a meadow.
	"jo_tolliver": {
		"skin": SKIN_BROWN, "hair": "2a1a14", "hair_style": "short", "hat": "helmet", "hat_color": "d84a2a",
		"top": "e8b820", "top_style": "shirt", "top2": "b88a10", "bottom": "4a5a6a", "bottom_style": "pants",
		"shoes": "3a2a20", "pack": "pack", "pack_color": "3a5a8a", "carry": ["rope"],
	},
	"mateo_reyes": {
		"skin": SKIN_TAN, "hair": "1a1410", "hair_style": "short", "beard": "short", "beard_color": "1a1410",
		"hat": "cap", "hat_color": "3a4a3a",
		"top": "e8b820", "top_style": "shirt", "top2": "b88a10", "bottom": "5a6a4a", "belt": "3a2a1a",
		"shoes": "4a3020", "carry": ["notebook"],
	},
	"visitor_sar_volunteer": {
		"skin": SKIN_FAIR, "hair": "8a5a2a", "hair_style": "bun", "hat": "helmet", "hat_color": "e8e0d0",
		"top": "e8b820", "top_style": "shirt", "top2": "b88a10", "bottom": "4a4a52",
		"shoes": "3a2a20", "pack": "pack", "pack_color": "c8402e", "carry": ["rope"],
	},
	"visitor_sar_hauler": {
		"skin": SKIN_DEEP, "hair": "1a1410", "hat": "beanie", "hat_color": "2a3a4a",
		"top": "e8b820", "top_style": "shirt", "top2": "b88a10", "bottom": "6a5a42",
		"shoes": "4a3020", "pack": "frame_pack", "pack_color": "3a5a8a", "carry": ["map"],
	},
	# ------------------------------------------------ Tuolumne Meadows post office (invented, not historical)
	# The postmaster wears the post office's light blue shirt and a navy cap.
	"michael_kochakji": {
		"skin": SKIN_TAN, "hair": "2a1e18", "hair_style": "short", "beard": "mustache", "beard_color": "2a1e18",
		"hat": "cap", "hat_color": "2a3a5a", "glasses": true,
		"top": "9ab8d8", "top_style": "shirt", "top2": "6a88a8", "bottom": "2a3a5a", "belt": "2a1f1a",
		"badge": true, "shoes": "2a1f1a", "carry": ["notebook"],
	},
	# A Pacific Crest Trail thru-hiker, lost on the way north (one quest).
	"switchback": {
		"skin": SKIN_FAIR, "hair": "b87838", "hair_style": "braid", "hat": "wide", "hat_color": "d8c898",
		"top": "e06a3a", "top_style": "shirt", "top2": "a84a28", "bottom": "5a5a4a", "bottom_style": "knickers",
		"socks": "8a8a8a", "shoes": "6a6a5a", "pack": "frame_pack", "pack_color": "3a6a5a", "carry": ["map"],
	},
	# ------------------------------------------------ Ahwahnee staff (invented, not historical)
	"ahwahnee_chef": {
		"skin": SKIN_FAIR, "hair": "4a3a2e", "beard": "mustache", "beard_color": "4a3a2e",
		"hat": "toque", "hat_color": "f5eee0",
		"top": "f0ece0", "top_style": "jacket", "top2": "d8d2c0", "collar": "b3362b",
		"bottom": "3a3a42", "apron": "e8e4d8", "shoes": "2a1f1a",
	},
	# ------------------------------------------------ Curry Village visitors
	"visitor_pavilion_cook": {
		"skin": SKIN_FAIR, "hair": "5a4030", "hat": "cap", "hat_color": "f0ece0",
		"top": "f0ece0", "top_style": "shirt", "top2": "d8d2c0", "bottom": "4a4a52", "apron": "e8e4d8", "carry": ["loaf"],
	},
	"visitor_ranger": {
		"skin": SKIN_TAN, "hair": "3a2a1a", "hat": "campaign", "hat_color": "7a6a48",
		"top": "6a7a4a", "top_style": "shirt", "top2": "4a5a34", "bottom": "8a7a5a", "belt": "3a2a1a", "badge": "e0c060",
		"carry": ["notebook"],
	},
	"visitor_tourist": {
		"skin": SKIN_LIGHT, "hair": "8a5a2a", "hat": "fedora", "hat_color": "c8b88a",
		"top": "e8dcc0", "top_style": "vest", "top2": "6a8aa0", "bottom": "6a5a4a", "bottom_style": "knickers", "socks": "8a7a6a",
		"carry": ["camera"],
	},
	"visitor_shop_climber": {
		"skin": SKIN_BROWN, "hair": "1a1410", "hat": "beanie", "hat_color": "3a9a5a",
		"top": "c8402e", "top_style": "jacket", "top2": "8a2a1a", "bottom": "5a5a6a", "shoes": "d8d0c0",
		"carry": ["chalk_bag"],
	},
	"visitor_store_shopper": {
		"skin": SKIN_FAIR, "hair": "7a3a1a", "hair_style": "bun",
		"top": "6a8aa0", "top_style": "blouse", "top2": "e8e4d8", "bottom_style": "skirt", "bottom": "5a4a3a", "carry": ["basket"],
	},
	"visitor_painter": {
		"skin": SKIN_LIGHT, "hair": "8a3a1a", "hair_style": "bun", "hat": "wide", "hat_color": "e0d0a0",
		"top": "e8e0d0", "top_style": "blouse", "top2": "6a8aa0", "bottom": "5a6a8a", "bottom_style": "skirt",
		"carry": ["notebook"],
	},
	# ------------------------------------------------ Townsfolk who keep a timetable (invented)
	# Curry Village's lifeguard and housekeeper, and Yosemite Village's
	# postmaster, baker and photographer: everyday people with somewhere to be.
	"visitor_lifeguard": {
		"skin": SKIN_BROWN, "hair": "2a1a14", "hair_style": "short", "hat": "cap", "hat_color": "c8402e",
		"top": "f0ece0", "top_style": "shirt", "top2": "c8402e", "collar": "c8402e", "bottom": "c8402e",
		"shoes": "d8d0c0",
	},
	"visitor_housekeeper": {
		"skin": SKIN_DEEP, "hair": "1a1410", "hair_style": "bun",
		"top": "8aa0b8", "top_style": "blouse", "top2": "e8e4d8", "apron": "f0ece0", "bottom_style": "skirt",
		"bottom": "4a4a58", "carry": ["basket"],
	},
	"visitor_postmaster": {
		"skin": SKIN_FAIR, "hair": "5a4030", "beard": "mustache", "beard_color": "5a4030", "hat": "cap",
		"hat_color": "3e4c62", "top": "3e4c62", "top_style": "jacket", "top2": "2c374a", "bottom": "3e4c62",
		"badge": "e0c060", "carry": ["book"],
	},
	"visitor_baker": {
		"skin": SKIN_TAN, "hair": "2a2018", "beard": "mustache", "beard_color": "2a2018", "hat": "painter_cap",
		"hat_color": "f0ece0", "top": "f0ece0", "top_style": "shirt", "top2": "d8d2c0", "apron": "e8e4d8",
		"bottom": "6a5a4a", "carry": ["loaf"],
	},
	"visitor_photographer": {
		"skin": SKIN_BROWN, "hair": "2a1a14", "hair_style": "long", "glasses": true,
		"top": "b0603a", "top_style": "sweater", "top2": "8a4a2a", "bottom": "4a5a6e", "bottom_style": "pants",
		"shoes": "4a3a2a", "carry": ["camera"],
	},
	# The volunteer host at the Sierra Club's LeConte Memorial Lodge (the
	# Yosemite Conservation Heritage Center): invented, in the club's
	# summer-volunteer look, a green vest, a name badge and a library book.
	"visitor_sierra_club_host": {
		"skin": SKIN_TAN, "hair": "b8b0a4", "hair_style": "bun", "glasses": true,
		"top": "d8cfb8", "top_style": "vest", "top2": "3f5a3c", "bottom": "7a6a50", "bottom_style": "pants",
		"shoes": "4a3a2a", "badge": "e8e4d8", "carry": ["book"],
	},
	# ------------------------------------------------ Travelers (invented, see Travelers)
	# Everyday people who walk between the Valley's areas on a day of their
	# own: a pair of big-wall climbers, a patrol ranger, a camp kid on an
	# errand, a day hiker and a guest from the Ahwahnee.
	"traveler_climber_lead": {
		"skin": SKIN_FAIR, "hair": "c8904a", "hair_style": "long", "hat": "headband", "hat_color": "3a8a9a",
		"top": "c8482e", "top_style": "shirt", "top2": "8a2a1a", "bottom": "d8ccb0", "bottom_style": "pants",
		"shoes": "6a4a30", "pack": "pack", "pack_color": "3a5a8a", "carry": ["rope", "chalk_bag"],
	},
	"traveler_climber_second": {
		"skin": SKIN_TAN, "hair": "2a1a14", "hair_style": "short", "beard": "short", "beard_color": "2a1a14",
		"hat": "beanie", "hat_color": "5a6a3a", "top": "5a7a9a", "top_style": "plaid", "top2": "34506a",
		"bottom": "6a5a48", "shoes": "4a3020", "pack": "haul_bag", "pack_color": "c8402e",
	},
	"traveler_ranger": {
		"skin": SKIN_BROWN, "hair": "1a1410", "hair_style": "short", "hat": "campaign", "hat_color": "8a7a52",
		"top": "b0a27a", "top_style": "jacket", "top2": "8a7c58", "bottom": "4a5a3a", "belt": "3a2a1a",
		"badge": "e0c060", "shoes": "3a2a20", "carry": ["map"],
	},
	"traveler_camp_kid": {
		"skin": SKIN_LIGHT, "hair": "b0703a", "hair_style": "short", "hat": "cap", "hat_color": "c8402e",
		"top": "e8d050", "top_style": "stripes", "top2": "3a7aba", "bottom": "4a5a8a", "shoes": "d8d0c0",
		"carry": ["basket"],
	},
	"traveler_day_hiker": {
		"skin": SKIN_DEEP, "hair": "1a1410", "hair_style": "bun", "hat": "wide", "hat_color": "c8b070",
		"top": "4a8a6a", "top_style": "shirt", "top2": "2f6a4e", "bottom": "7a6a52", "bottom_style": "knickers",
		"socks": "c8402e", "shoes": "6a4a30", "pack": "pack", "pack_color": "c87a2a", "carry": ["stick"],
	},
	"traveler_hotel_guest": {
		"skin": SKIN_FAIR, "hair": "4a3020", "hair_style": "bun", "hat": "wide", "hat_color": "e8dcc0",
		"hat_band": "4a6a9a", "top": "8aa0c8", "top_style": "blouse", "top2": "e8e4d8", "bottom_style": "skirt",
		"bottom": "3a4a6a", "shoes": "3a2a20", "carry": ["parasol"],
	},
	"traveler_thru_hiker": {
		"skin": SKIN_TAN, "hair": "5a3a22", "hair_style": "short", "hat": "cap", "hat_color": "3a6a5a",
		"top": "c86a3a", "top_style": "shirt", "top2": "8a4624", "bottom": "5a5244", "bottom_style": "knickers",
		"socks": "d8cfa8", "shoes": "4a3525", "pack": "pack", "pack_color": "3c5a7a", "carry": ["stick"],
	},
	"traveler_wawona_walker": {
		"skin": SKIN_LIGHT, "hair": "6a523c", "hair_style": "short", "hat": "wide", "hat_color": "8a7254",
		"hat_band": "4a6a4a", "top": "6a8058", "top_style": "jacket", "top2": "4a5e3c", "bottom": "4e463a",
		"belt": "3a2a1a", "shoes": "4a3222", "carry": ["map"],
	},
	"thomas_hill": {
		"skin": SKIN_FAIR, "hair": "c8c2b4", "hair_style": "long", "beard": "c8c2b4",
		"top": "5a3828", "top_style": "jacket", "top2": "e0d8c8", "bottom": "3a342e",
		"belt": "2e2218", "shoes": "2c2018", "carry": ["palette"],
	},
	"francois_matthes": {
		"skin": SKIN_LIGHT, "hair": "5a5248", "hair_style": "short", "mustache": "5a5248",
		"hat": "wide", "hat_color": "7a6a50", "hat_band": "3c3024",
		"top": "8a7e5c", "top_style": "jacket", "top2": "d8d0b8", "bottom": "4e4838",
		"belt": "3a2a1a", "shoes": "3e2c1e", "carry": ["map"],
	},
	# Tie Sing, the Survey's camp cook (c. 1900-1915 photographs): a dark felt
	# hat, a white shirt with the sleeves rolled, a dark vest, a cook's white
	# apron, and a loaf from his oven. Working clothes, nothing costumed.
	"tie_sing": {
		"skin": SKIN_FAIR, "hair": "1a1410", "hair_style": "short",
		"hat": "fedora", "hat_color": "3a3430", "hat_band": "2a1f1a",
		"top": "e8e2d0", "top_style": "vest", "top2": "3a3a40", "sleeve": "e8e2d0",
		"bottom": "3a3632", "apron": "f0ece0", "belt": "2a1f1a", "shoes": "2a1f1a", "carry": ["loaf"],
	},
	# Joseph Grinnell on a field season: a felt hat, a canvas field coat
	# over a collar and tie, breeches and boots, and his notebook.
	"joseph_grinnell": {
		"skin": SKIN_LIGHT, "hair": "4a3a2c", "hair_style": "short", "beard": "mustache", "beard_color": "4a3a2c",
		"hat": "wide", "hat_color": "6a5e48", "hat_band": "2e261c",
		"top": "a89870", "top_style": "jacket", "top2": "e8e2d0", "bottom": "6a5e44",
		"belt": "3a2a1a", "shoes": "3a2a1c", "carry": ["notebook"],
	},
	"arthur_bellamy": {
		"skin": SKIN_TAN, "hair": "3c2e24", "hair_style": "short", "hat": "cap", "hat_color": "283854",
		"top": "2c3c58", "top_style": "jacket", "top2": "e4dfd2", "bottom": "263044",
		"belt": "282018", "badge": "d8b454", "shoes": "241e1a",
	},
	# The Badger Pass Nordic Center's ski instructor: a Norwegian sweater, a
	# wool hat, knickers and long red socks, the cross-country uniform.
	"marit_solberg": {
		"skin": SKIN_LIGHT, "hair": "d8b878", "hair_style": "braid", "hat": "beanie", "hat_color": "23567a",
		"top": "c8402a", "top_style": "sweater", "top2": "f0ead8", "bottom": "2a3448", "bottom_style": "knickers",
		"socks": "c8402a", "shoes": "2a2420",
	},
	# The Tuolumne Meadows winter rangers, in the winter uniform: green parka,
	# gray shirt, dark green trousers, a wool hat, a pack and a ski pole. They
	# are real people; these are not likenesses.
	"laura_pilewski": {
		"skin": SKIN_LIGHT, "hair": "6a4a30", "hair_style": "braid", "hat": "beanie", "hat_color": "3a4a34",
		"top": "3f5238", "top_style": "jacket", "top2": "b8b4a4", "bottom": "39432f", "bottom_style": "pants",
		"belt": "2a2018", "badge": "e0c060", "shoes": "2a2420", "pack": "pack", "pack_color": "a8482e", "carry": ["ski_pole"],
	},
	"rob_pilewski": {
		"skin": SKIN_FAIR, "hair": "5a4a3c", "hair_style": "short", "beard": "short", "beard_color": "6a5a4a",
		"hat": "beanie", "hat_color": "8a7a52", "top": "3f5238", "top_style": "jacket", "top2": "b8b4a4",
		"bottom": "39432f", "bottom_style": "pants", "belt": "2a2018", "badge": "e0c060", "shoes": "2a2420",
		"pack": "pack", "pack_color": "2f5a78", "carry": ["ski_pole"],
	},
	# Tina, who runs Yosemite Conservancy's Bike Share from the blue canopy at
	# Curry Village: long blonde waves, blue eyes, a shirt in the bikes' blue.
	"tina": {
		"skin": SKIN_LIGHT, "hair": "f0dc8c", "eyes": "3a78b0", "hair_style": "long",
		"waves": true, "lashes": true,
		"top": "5a80bc", "top_style": "shirt", "top2": "f0ece0", "bottom": "c8b48a", "bottom_style": "knickers",
		"belt": "5a3a22", "shoes": "f0ece0",
	},
	# Nic Fiore, who ran the Yosemite ski school at Badger Pass from 1947, as a
	# 1960s photo shows them on the hill: balding with dark hair at the sides,
	# aviator sunglasses, a dark V-neck sweater over a white turtleneck, dark
	# stretch pants, leather ski boots and gloves, and a ski pole.
	"nic_fiore": {
		"skin": "d69c6c", "hair": "241a16", "hair_style": "balding", "aviators": "4a463c", "grin": true,
		"top": "262a36", "top_style": "vneck", "top2": "f4f0e4", "bottom": "2a2830",
		"shoes": "1a161c", "gloves": "3a2a22", "carry": ["ski_pole"],
	},
	# Cobble, Glen Aulin's keeper of the Megatron match: a trail-crew lifer
	# with a blond mane and a blond beard to match, in a faded red flannel.
	"cobble": {
		"skin": SKIN_LIGHT, "hair": "e8c860", "hair_style": "short", "beard": "long", "beard_color": "c8a040",
		"top": "a83a2a", "top_style": "plaid", "top2": "6a2418", "bottom": "6a5a40", "belt": "3a2a1a",
		"shoes": "4a3222", "bandana": "3a5a8a",
	},
	# The High Sierra Camps' packers and crews (PackTrains, CampCrews)
	"tuolumne_packer_lead": {"skin": SKIN_TAN, "hair": "6a5a4a", "hair_style": "short", "beard": "mustache", "beard_color": "6a5a4a", "hat": "cowboy", "hat_color": "8a7458", "hat_band": "3a2a1a", "top": "6a8aa8", "top_style": "plaid", "top2": "4a6a88", "bottom": "3a4a62", "chaps": "7a5236", "belt": "3a2418", "shoes": "3a2418", "bandana": "a83a2a", "carry": ["rope"]},
	"tuolumne_packer": {"skin": SKIN_LIGHT, "hair": "1a1410", "hair_style": "braid", "hat": "cowboy", "hat_color": "5a4a3a", "hat_band": "8a3a2a", "top": "4a6a8a", "top_style": "shirt", "top2": "3a5070", "bottom": "3a4a62", "chaps": "6a4628", "belt": "3a2418", "shoes": "3a2418", "bandana": "d8b040", "carry": ["rope"]},
	"hsc_glen_aulin_manager": {"skin": SKIN_FAIR, "hair": "8a5a3a", "hair_style": "bun", "top": "6a8a5a", "top_style": "plaid", "bottom": "5a5040", "belt": "3a2a1a", "shoes": "4a3222", "top2": "5a4a3a", "carry": ["notebook"]},
	"hsc_glen_aulin_cook": {"skin": SKIN_LIGHT, "hair": "1a1410", "hair_style": "short", "top": "c8503a", "top_style": "shirt", "bottom": "4a4a4a", "belt": "3a2a1a", "shoes": "4a3222", "apron": "f0ece0", "hat": "cap", "hat_color": "3a5a8a", "carry": ["loaf"]},
	"hsc_glen_aulin_housekeeper": {"skin": SKIN_TAN, "hair": "3a2418", "hair_style": "long", "top": "b85a4a", "top_style": "shirt", "bottom": "5a5040", "belt": "3a2a1a", "shoes": "4a3222", "bandana": "4a6a9a", "carry": ["basket"]},
	"hsc_may_lake_manager": {"skin": SKIN_LIGHT, "hair": "b8a888", "hair_style": "bald", "top": "5a6a8a", "top_style": "plaid", "bottom": "5a5040", "belt": "3a2a1a", "shoes": "4a3222", "top2": "5a4a3a", "carry": ["notebook"]},
	"hsc_may_lake_cook": {"skin": SKIN_FAIR, "hair": "1a1410", "hair_style": "bun", "top": "4a8a5a", "top_style": "shirt", "bottom": "4a4a4a", "belt": "3a2a1a", "shoes": "4a3222", "apron": "f0ece0", "hat": "cap", "hat_color": "2a2a2a", "carry": ["loaf"]},
	"hsc_may_lake_housekeeper": {"skin": SKIN_FAIR, "hair": "c89a5a", "hair_style": "short", "top": "4a8a7a", "top_style": "shirt", "bottom": "5a5040", "belt": "3a2a1a", "shoes": "4a3222", "bandana": "4a6a9a", "carry": ["basket"]},
	"hsc_sunrise_manager": {"skin": SKIN_BROWN, "hair": "1a1410", "hair_style": "braid", "top": "8a4a6a", "top_style": "plaid", "bottom": "5a5040", "belt": "3a2a1a", "shoes": "4a3222", "top2": "5a4a3a", "carry": ["notebook"]},
	"hsc_sunrise_cook": {"skin": SKIN_FAIR, "hair": "8a8a8a", "hair_style": "short", "top": "d8a040", "top_style": "shirt", "bottom": "4a4a4a", "belt": "3a2a1a", "shoes": "4a3222", "apron": "f0ece0", "hat": "cap", "hat_color": "8a3a2a", "carry": ["loaf"]},
	"hsc_sunrise_housekeeper": {"skin": SKIN_DEEP, "hair": "1a1410", "hair_style": "short", "top": "c8a040", "top_style": "shirt", "bottom": "5a5040", "belt": "3a2a1a", "shoes": "4a3222", "bandana": "4a6a9a", "carry": ["basket"]},
	"hsc_merced_lake_manager": {"skin": SKIN_FAIR, "hair": "d8c8a0", "hair_style": "short", "top": "7a5a3a", "top_style": "plaid", "bottom": "5a5040", "belt": "3a2a1a", "shoes": "4a3222", "top2": "5a4a3a", "carry": ["notebook"]},
	"hsc_merced_lake_cook": {"skin": SKIN_DEEP, "hair": "2a1a12", "hair_style": "bun", "top": "5a7aa8", "top_style": "shirt", "bottom": "4a4a4a", "belt": "3a2a1a", "shoes": "4a3222", "apron": "f0ece0", "hat": "cap", "hat_color": "5a6a3a", "carry": ["loaf"]},
	"hsc_merced_lake_housekeeper": {"skin": SKIN_LIGHT, "hair": "6a4a2a", "hair_style": "wild", "top": "6a7a4a", "top_style": "shirt", "bottom": "5a5040", "belt": "3a2a1a", "shoes": "4a3222", "bandana": "4a6a9a", "carry": ["basket"]},
	"hsc_vogelsang_manager": {"skin": SKIN_LIGHT, "hair": "c8a070", "hair_style": "long", "top": "3a6a8a", "top_style": "plaid", "bottom": "5a5040", "belt": "3a2a1a", "shoes": "4a3222", "top2": "5a4a3a", "carry": ["notebook"]},
	"hsc_vogelsang_cook": {"skin": SKIN_TAN, "hair": "4a3a2a", "hair_style": "short", "top": "9a6aa0", "top_style": "shirt", "bottom": "4a4a4a", "belt": "3a2a1a", "shoes": "4a3222", "apron": "f0ece0", "hat": "cap", "hat_color": "3a3a5a", "carry": ["loaf"]},
	"hsc_vogelsang_housekeeper": {"skin": SKIN_FAIR, "hair": "e0c890", "hair_style": "braid", "top": "9a4a3a", "top_style": "shirt", "bottom": "5a5040", "belt": "3a2a1a", "shoes": "4a3222", "bandana": "4a6a9a", "carry": ["basket"]},
	# Ranger Dick Ewart's guided group round the High Sierra Camp loop
	# (GuidedHikes): the ranger naturalist in his flat hat, and four hikers
	# with light packs (the camps carry the beds and the food).
	"ranger_dick_ewart": {"skin": SKIN_FAIR, "hair": "c8c4b8", "hair_style": "short", "beard": "mustache", "beard_color": "c8c4b8",
		"hat": "campaign", "hat_color": "8a7a52", "top": "a8a698", "top_style": "shirt", "top2": "8a887a", "bottom": "4a5a3a",
		"belt": "3a2a1a", "badge": "e0c060", "shoes": "4a3222", "pack": "pack", "pack_color": "5a6a3a", "carry": ["stick"]},
	"loop_hiker_fran": {"skin": SKIN_LIGHT, "hair": "d8d0c0", "hair_style": "bun", "hat": "wide", "hat_color": "e0d4a8",
		"top": "c86a8a", "top_style": "shirt", "top2": "9a4a68", "bottom": "6a6a5a", "bottom_style": "pants", "shoes": "6a4a30",
		"pack": "pack", "pack_color": "4a7a9a", "carry": ["stick"]},
	"loop_hiker_walt": {"skin": SKIN_LIGHT, "hair": "a8a8a0", "hair_style": "bald", "beard": "short", "beard_color": "a8a8a0",
		"hat": "cap", "hat_color": "3a5a8a", "top": "6a8a5a", "top_style": "plaid", "top2": "4a6a3a", "bottom": "7a6a52",
		"bottom_style": "knickers", "socks": "c8402e", "shoes": "4a3020", "pack": "frame_pack", "pack_color": "c87a2a"},
	"loop_hiker_doris": {"skin": SKIN_DEEP, "hair": "6a6a6a", "hair_style": "short", "hat": "wide", "hat_color": "c8b070",
		"top": "e8c050", "top_style": "shirt", "top2": "b89030", "bottom": "4a4a5a", "bottom_style": "pants", "shoes": "3a2a20",
		"pack": "pack", "pack_color": "8a3a3a", "carry": ["notebook"]},
	"loop_hiker_kenji": {"skin": SKIN_TAN, "hair": "1a1410", "hair_style": "short", "hat": "beanie", "hat_color": "c8502e",
		"top": "3a7a8a", "top_style": "jacket", "top2": "2a5a6a", "bottom": "5a5244", "bottom_style": "pants", "shoes": "8a6a4a",
		"pack": "pack", "pack_color": "3a3a3a", "carry": ["camera"]},
	# The night sky program (AstronomyProgram): Dara Whitlow, a Yosemite
	# Conservancy naturalist in the Conservancy's forest-green fleece, and
	# the evening's stargazers, present-day visitors.
	# The ranger at the Valley Welcome Center's desk (WelcomeRanger): a
	# present-day NPS ranger in the gray shirt, green trousers and flat hat.
	"welcome_ranger": {"skin": SKIN_TAN, "hair": "2a1c14", "hair_style": "bun",
		"hat": "campaign", "hat_color": "8a7448", "hat_band": "3a2a20", "top": "b0ae9c", "top_style": "shirt", "top2": "8e8c7c",
		"bottom": "3e5034", "bottom_style": "pants", "belt": "3a2a20", "badge": "e0c060", "shoes": "3a2a20", "carry": ["notebook"]},
	"dara_whitlow": {"skin": SKIN_BROWN, "hair": "2a1a12", "hair_style": "braid", "hat": "beanie", "hat_color": "3a4a5a",
		"top": "2e5a3e", "top_style": "jacket", "top2": "1e3e2a", "bottom": "4a4438", "bottom_style": "pants", "belt": "2a2018",
		"shoes": "3a2a20", "carry": ["notebook"]},
	"stargazer_mom": {"skin": SKIN_FAIR, "hair": "6a4428", "hair_style": "long", "hat": "cap", "hat_color": "8a3a4a",
		"top": "c8a050", "top_style": "jacket", "top2": "9a7830", "bottom": "3a4a6a", "bottom_style": "pants", "shoes": "e8e4d8"},
	"stargazer_kid": {"skin": SKIN_FAIR, "hair": "a87a48", "hair_style": "short", "hat": "beanie", "hat_color": "e0602a",
		"top": "4a8ac8", "top_style": "jacket", "top2": "2e5e9a", "bottom": "5a5a62", "bottom_style": "pants", "shoes": "c8402e"},
	"stargazer_amateur": {"skin": SKIN_DEEP, "hair": "3a3a3a", "hair_style": "short", "beard": "short", "beard_color": "8a8a8a",
		"hat": "wide", "hat_color": "6a6a5a", "top": "5a5a4a", "top_style": "vest", "top2": "3a3a2e", "bottom": "4e463a",
		"bottom_style": "pants", "shoes": "3a2a20", "carry": ["map"]},
	"stargazer_honeymooner": {"skin": SKIN_TAN, "hair": "1a1410", "hair_style": "short", "hat": "headband", "hat_color": "c8c0b0",
		"top": "7a4a8a", "top_style": "sweater", "top2": "5a3268", "bottom": "3a3a42", "bottom_style": "pants", "shoes": "6a4a30"},
	"stargazer_retiree": {"skin": SKIN_LIGHT, "hair": "d8d4cc", "hair_style": "bun", "hat": "scarf", "hat_color": "4a7a8a",
		"top": "b85a3a", "top_style": "coat", "top2": "8a3e24", "bottom": "5a5244", "bottom_style": "pants", "shoes": "4a3020", "carry": ["cane"]},
	# The raft rental on the Merced (Rafting): Wade Linden keeps the stand at
	# Curry Village, Opal Teale comes along as a guide, and Rory Bell catches
	# the rafts at Sentinel Beach. All in the stand's teal.
	"raft_wade": {"skin": SKIN_TAN, "hair": "4a4440", "hair_style": "short", "beard": "mustache", "beard_color": "5a524c",
		"hat": "wide", "hat_color": "d8c48a", "top": "2f7f86", "top_style": "shirt", "top2": "f0e6cc", "bottom": "b8a06a", "belt": "4a3420",
		"shoes": "6a4a30", "carry": ["notebook"]},
	"raft_opal": {"skin": SKIN_DEEP, "hair": "2a1a14", "hair_style": "braid", "hat": "cap", "hat_color": "2f7f86",
		"top": "e2b23a", "top_style": "vest", "top2": "2f7f86", "bottom": "3a4a5a", "shoes": "5a6a70"},
	"raft_rory": {"skin": SKIN_LIGHT, "hair": "b8582a", "hair_style": "wild", "hat": "headband", "hat_color": "f0e6cc",
		"top": "2f7f86", "top_style": "shirt", "top2": "f0e6cc", "bottom": "6a5a3a", "shoes": "5a6a70", "carry": ["rope"]},
}

## Icons in assets/sprites/story_items.png, left to right.
const ITEMS := [
	"lamon_apple",
	"degnan_loaf",
	"pine_nuts",
	"model_a_axle",
	"anderson_eyebolt",
	"sourdough_starter",
	"rental_shoes",
]
