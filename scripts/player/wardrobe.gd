class_name Wardrobe
extends RefCounted
## The clothes and keepsakes you can wear: the yellow team shirt Search and
## Rescue gives you, the Patagonia puffy, the Bracebridge gown, the tinfoil
## crown, and the small things that pin on or tie round your neck. Each goes
## on one part of you (SLOTS); putting one on takes off whatever was there.
## What you wear is painted over the look you chose (PlayerLook): your
## walking sheet, your portrait and the climbing screens all show it. Saved
## with the look; you change in the Backpack (Journal, Clothes).
##
##   Wardrobe.wear("sar_shirt")      # on (and off whatever shares its slot)
##   Wardrobe.take_off("sar_shirt")
##   Wardrobe.is_worn("sar_shirt")
##   Wardrobe.owned()                # the wearables you have, in WEARABLES order
##
## Something you no longer have (the gown handed back, the sunglasses
## traded) comes off by itself.

## Where each kind of wearable goes, and the word for that place.
const SLOTS := {"top": "Top", "harness": "Harness", "feet": "Feet", "hat": "Head", "eyes": "Eyes",
	"neck": "Neck", "pin": "Pinned on"}

## Where the clothes that are items (and not gear or keepsakes) keep their
## icons, drawn by tools/npcgen/wardrobe_catalog_icons.gd. ItemDB makes the
## item for every WEARABLES entry with a "name" and from "item".
const ICONS := "res://assets/sprites/wardrobe/%s.png"

## What the perks of the few clothes that have one do. A perk works while
## you wear the thing, except "far_sight" (the binoculars), which works
## while you carry them.
const PERKS := {
	"smear": "Perk: slab and friction moves cost 1 less on the wall.",
	"stride": "Perk: you walk a little faster outdoors.",
	"far_sight": "Perk: you spot wildlife from much farther away, worn or in your pack.",
}
## How much farther you spot animals with the binoculars.
const FAR_SIGHT := 1.6
## How much faster you walk outdoors with a "stride" perk on.
const STRIDE := 1.08

## Every wearable: what it is ("item" in the Inventory, "gear" you own, or a
## "keepsake" find on the curio shelf), its slot, and the look keys it sets
## (as tools/npcgen/looks.gd names them; FigurePainter and PortraitPainter
## read them). A keepsake has its own name and line here, since it's a find
## and not an item.
const WEARABLES := {
	"sar_shirt": {"from": "item", "slot": "top",
		"look": {"top": "e8b820", "top_style": "shirt", "top2": "b88a10"}},
	"puffy_jacket": {"from": "gear", "slot": "top",
		"look": {"top": "d0482c", "top_style": "puffy", "top2": "9a3020"}},
	"prom_dress": {"from": "item", "slot": "top",
		"look": {"top": "437f45", "top_style": "blouse", "top2": "f5eee0", "bottom": "437f45", "bottom_style": "dress"}},
	"tinfoil_crown": {"from": "item", "slot": "hat",
		"look": {"hat": "crown", "hat_color": "c4c8cc", "hat_band": "8a9098"}},
	"lost_sunglasses": {"from": "item", "slot": "eyes",
		"look": {"glasses": true, "shades": "2b2a30"}},
	"mono_trail_bandana": {"from": "keepsake", "slot": "neck", "name": "Trail Crew Bandana",
		"text": "A red bandana stitched TRAIL CREW in one corner, off a whitebark pine on Mono Pass.",
		"look": {"bandana": "b3362b"}},
	"happy_isles_ranger_badge": {"from": "keepsake", "slot": "pin", "name": "Junior Ranger Badge",
		"text": "Maya's wooden Junior Ranger badge, on its cord. I PROMISE TO PROTECT THE PARK.",
		"look": {"badge": "c8905e"}},
	"paper_corsage": {"from": "item", "slot": "pin",
		"look": {"corsage": "e8e0d0"}},
	"space_camp_patch": {"from": "item", "slot": "pin",
		"look": {"patch": "235679"}},
	"trail_crew_patch": {"from": "item", "slot": "pin",
		"look": {"patch": "5e4a38"}},
	"dewey_snowshoe_patch": {"from": "keepsake", "slot": "pin", "name": "Snowshoe Patch",
		"text": "A cloth patch, a snowshoe crossed with a pine bough, from the snowshoe walks to Dewey Point.",
		"look": {"patch": "2c5c37"}},
	# ---- climbing shoes (Feet): worn on the walk and on the wall
	"green_slippers": {"from": "item", "slot": "feet", "name": "Green Slippers",
		"text": "Soft, laceless climbing slippers, green as a June meadow. Good for feeling every crystal on a slab. The Mountain Shop sells them.",
		"look": {"shoes": "5c8f3c", "climb_shoe": "5c8f3c"}},
	"blue_lace_ups": {"from": "item", "slot": "feet", "name": "Blue Lace-Up Edgers",
		"text": "Stiff lace-up climbing shoes in river blue, made to stand on a dime-thin edge all day. From the Mountain Shop.",
		"look": {"shoes": "235679", "climb_shoe": "3a86a8"}},
	"purple_velcros": {"from": "item", "slot": "feet", "name": "Purple Downturns",
		"text": "Hooked, downturned velcro shoes for steep rock, the color of lupine. They hurt to walk in. From the Mountain Shop.",
		"look": {"shoes": "6f5aa6", "climb_shoe": "6f5aa6"}},
	"golden_slippers": {"from": "item", "slot": "feet", "name": "Golden Slippers", "shiny": true, "perk": "smear",
		"text": "Climbing slippers that shine like the granite at sunset, stashed on a boulder above Snow Creek. Nobody sells these. Nobody knows who made them.",
		"look": {"shoes": "f1cf6a", "climb_shoe": "d8a63b"}},
	# ---- the Yosemite Museum's pin, for a full Museum card (Museum)
	"museum_pin": {"from": "item", "slot": "pin", "name": "Museum Pin",
		"text": "An enamel pin of the Yosemite Museum, granite below and dark timber above. For reading every exhibit in the place.",
		"look": {"patch": "8a5a36"}},
	# ---- Nic Fiore's, one for each thing he teaches you at Badger Pass
	"ski_school_pin": {"from": "item", "slot": "pin", "name": "Ski School Pin",
		"text": "An enamel pin of the Yosemite Ski School, skis crossed on snow, from Nic Fiore. For passing the children slowly.",
		"look": {"patch": "d8a63b"}},
	"nics_aviators": {"from": "item", "slot": "eyes", "name": "Nic's Spare Aviators",
		"text": "Nic Fiore's second-best sunglasses, green glass in a gold frame. He has squinted at half the skiers in California through them.",
		"look": {"glasses": true, "shades": "3c4a3a"}},
	"ski_sweater": {"from": "item", "slot": "top", "name": "Ski Sweater",
		"text": "A thick red ski sweater with white at the neck and cuffs, from Nic Fiore, for skiing in to Tuolumne Meadows. It is older than the chairlift.",
		"look": {"top": "b3362b", "top_style": "sweater", "top2": "f5eee0"}},
	# ---- harnesses: a belt on the walk, the harness on the wall
	"alpine_harness": {"from": "item", "slot": "harness", "name": "Alpine Harness",
		"text": "A light orange harness with skinny leg loops, made to fold into a fist. From the Mountain Shop.",
		"look": {"harness": "d9772a"}},
	"sport_harness": {"from": "item", "slot": "harness", "name": "Rose Sport Harness",
		"text": "A pink sport harness, faded from a season in the Camp 4 sun. From the Mountain Shop.",
		"look": {"harness": "d47a9b"}},
	"big_wall_harness": {"from": "item", "slot": "harness", "name": "Big-Wall Harness",
		"text": "Beverly Johnson's padded big-wall harness, blue, with gear loops all the way round. Ten days on El Cap and still holding.",
		"look": {"harness": "3a86a8"}},
	"swami_belt": {"from": "item", "slot": "harness", "name": "Swami Belt",
		"text": "A swami belt from Royal Robbins: red nylon webbing wrapped four times round the waist and tied off, the way everybody climbed before harnesses.",
		"look": {"harness": "b3362b"}},
	# ---- hats for the seasons
	"wool_beanie": {"from": "item", "slot": "hat", "name": "Wool Beanie",
		"text": "A plain gray wool beanie. Every climber in the Valley owns one by November. The Mountain Shop has them in fall and winter.",
		"look": {"hat": "beanie", "hat_color": "47464d"}},
	"pom_toboggan": {"from": "item", "slot": "hat", "name": "Pom-Pom Toboggan",
		"text": "A red knit toboggan with a fat white pom-pom on top. The Village Store stocks them in fall and winter.",
		"look": {"hat": "toboggan", "hat_color": "b3362b", "hat_band": "f5eee0"}},
	"santa_hat": {"from": "item", "slot": "hat", "name": "Santa Hat",
		"text": "A red wool hat with a white cuff and a pom-pom, from High Camp Christmas. Snow not included.",
		"look": {"hat": "toboggan", "hat_color": "c0302a", "hat_band": "f5eee0"}},
	"nordic_toboggan": {"from": "item", "slot": "hat", "name": "Nordic Toboggan",
		"text": "Marit Solberg's blue knit cap from the Nordic Center, with a white pom-pom. For anybody who has learned to kick and glide.",
		"look": {"hat": "toboggan", "hat_color": "235679", "hat_band": "f5eee0"}},
	"survey_beanie": {"from": "item", "slot": "hat", "name": "Snow Survey Beanie",
		"text": "An orange wool beanie, the same orange as the snow course signs, from Laura Pilewski. Easy to find in a whiteout, along with whoever's under it.",
		"look": {"hat": "beanie", "hat_color": "d9772a"}},
	"trapper_hat": {"from": "item", "slot": "hat", "name": "Trapper Hat",
		"text": "A brown wool trapper hat with fleece ear flaps, from Bridget Degnan, for fetching flour from El Portal in the snow. It smells faintly of bread.",
		"look": {"hat": "trapper", "hat_color": "6b4829", "hat_band": "d6bd88"}},
	"tassel_cap": {"from": "item", "slot": "hat", "name": "Tassel Cap",
		"text": "A light cotton cap in summer gold with a tassel that swings when you walk. The Camp Curry Store sells them in spring and summer.",
		"look": {"hat": "tassel", "hat_color": "d8a63b", "hat_band": "b3362b"}},
	"summer_bandana": {"from": "item", "slot": "hat", "name": "Summer Bandana",
		"text": "A blue bandana tied over your head, to keep the sun off and the sweat out of your eyes. From the Camp Curry Store in spring and summer.",
		"look": {"hat": "scarf", "hat_color": "3a86a8"}},
	"straw_sun_hat": {"from": "item", "slot": "hat", "name": "Straw Sun Hat",
		"text": "A wide straw hat with a red band, for long days in the meadows. From the Camp Curry Store in spring and summer.",
		"look": {"hat": "wide", "hat_color": "d6bd88", "hat_band": "b3362b"}},
	"curry_cap": {"from": "item", "slot": "hat", "name": "Camp Curry Cap",
		"text": "An orange cap from the Camp Curry Store, with the bill already bent the way you like it.",
		"look": {"hat": "cap", "hat_color": "d9772a"}},
	"raft_crew_cap": {"from": "item", "slot": "hat", "name": "River Crew Cap",
		"text": "The raft crew's cap, the color of the river, for punching every hole on the River Card. The bill has been in the Merced at least once.",
		"look": {"hat": "cap", "hat_color": "2f7f86"}},
	"climbing_helmet": {"from": "item", "slot": "hat", "name": "Climbing Helmet",
		"text": "A white climbing helmet. Rocks fall off these walls every day, and heads are hard to replace. From the Mountain Shop.",
		"look": {"hat": "helmet", "hat_color": "e4ddcc"}},
	"lightning_headband": {"from": "item", "slot": "hat", "name": "Lightning Headband",
		"text": "A gold headband with a bolt stitched on it, from Wren, for sending Midnight Lightning. Chongo says it adds two grades.",
		"look": {"hat": "headband", "hat_color": "d8a63b"}},
	"high_trip_hat": {"from": "item", "slot": "hat", "name": "High Trip Felt Hat",
		"text": "A gray felt hat with a wide brim, the kind the Sierra Club wore on the High Trip. Ansel had a spare.",
		"look": {"hat": "fedora", "hat_color": "6a6a70", "hat_band": "2b2a30"}},
	"jmt_sun_cap": {"from": "item", "slot": "hat", "name": "JMT Sun Cap",
		"text": "A sun-bleached cream cap from Clare Hodges, for walking Happy Isles to Donohue Pass. Thirty-seven miles of sun on it already.",
		"look": {"hat": "cap", "hat_color": "e4ddcc"}},
	"bike_share_cap": {"from": "item", "slot": "hat", "name": "Bike Share Cap",
		"text": "A blue cotton riding cap with a short bill, from Tina. It folds up small, and it fits under a helmet.",
		"look": {"hat": "cap", "hat_color": "3a76b0"}},
	"bucket_hat": {"from": "item", "slot": "hat", "name": "Angler's Bucket Hat",
		"text": "Greg's spare bucket hat, khaki, with three flies hooked in the band. Once he's traded you all his flies, he'll swap it for a couple of good trout.",
		"look": {"hat": "bucket", "hat_color": "b0925f", "hat_band": "5e4a38"}},
	"golden_tassel_cap": {"from": "item", "slot": "hat", "name": "Golden Tassel Cap", "shiny": true, "perk": "stride",
		"text": "A cap of gold thread with a tassel like a flame, caught on a whitebark pine below Donohue Pass. It feels lighter than air. You walk as if the trail tilted downhill.",
		"look": {"hat": "tassel", "hat_color": "f1cf6a", "hat_band": "ffd48a"}},
	# ---- eyes, neck and tops
	"glacier_glasses": {"from": "item", "slot": "eyes", "name": "Glacier Glasses",
		"text": "Dark round glasses with leather side shields, from Francois Matthes, for snow and sun at ten thousand feet.",
		"look": {"glasses": true, "shades": "2b2a30"}},
	"binoculars": {"from": "item", "slot": "neck", "name": "Binoculars", "perk": "far_sight",
		"text": "Joseph Grinnell's old field binoculars, scuffed brass and black leather. With them, you can log an animal from across a meadow.",
		"look": {"binoculars": "2b2a30"}},
	"wool_scarf": {"from": "item", "slot": "neck", "name": "Wool Scarf",
		"text": "A lupine-purple wool scarf, knit thick. The Village Store sells them in fall and winter.",
		"look": {"bandana": "6f5aa6"}},
	"hut_scarf": {"from": "item", "slot": "neck", "name": "Hut Scarf",
		"text": "A pine-green wool scarf with four stripes at each end, one for every ski hut in the park. From Rob Pilewski. It has already been dried over a stove or two.",
		"look": {"bandana": "2c5c37"}},
	"flannel_shirt": {"from": "item", "slot": "top", "name": "Flannel Shirt",
		"text": "A red and black flannel shirt, soft from washing in the river. The Village Store's best seller.",
		"look": {"top": "b3362b", "top_style": "plaid", "top2": "2b2a30"}},
	"rain_shell": {"from": "item", "slot": "top", "name": "Rain Shell",
		"text": "A blue rain shell that packs into its own pocket, for afternoon storms in the high country. From the Mountain Shop.",
		"look": {"top": "3a86a8", "top_style": "jacket", "top2": "235679"}},
}

## Slot -> the wearable on it.
static var worn: Dictionary = {}
## True while the character screen is open: it shows the look underneath.
static var hidden := false


static func is_wearable(id: String) -> bool:
	return WEARABLES.has(id)


## Do you have [param id] (in your pack, among your gear, or on the shelf)?
static func has(id: String) -> bool:
	if not WEARABLES.has(id):
		return false
	match str(WEARABLES[id].from):
		"item":
			return Inventory.count(id) > 0
		"gear":
			return Gear.count(id) > 0
		"keepsake":
			return Finds.is_found(id)
	return false


## The wearables you have, in WEARABLES order.
static func owned() -> Array[String]:
	var out: Array[String] = []
	for id: String in WEARABLES:
		if has(id):
			out.append(id)
	return out


static func is_worn(id: String) -> bool:
	return WEARABLES.has(id) and worn.get(WEARABLES[id].slot, "") == id


## Puts [param id] on, taking off whatever shares its slot. False if it
## isn't a wearable or you haven't got it.
static func wear(id: String) -> bool:
	if not has(id):
		return false
	if is_worn(id):
		return true
	worn[WEARABLES[id].slot] = id
	PlayerLook.version += 1
	return true


static func take_off(id: String) -> void:
	if is_worn(id):
		worn.erase(WEARABLES[id].slot)
		PlayerLook.version += 1


## On if it's off, off if it's on. True if it's on afterwards.
static func toggle(id: String) -> bool:
	if is_worn(id):
		take_off(id)
		return false
	return wear(id)


## Takes off anything of kind [param from] ("item", "gear", "keepsake"; ""
## for every kind) that you no longer have. Each kind is checked when its
## own list changes, so a game part way through loading doesn't strip off
## gear that hasn't loaded yet. True if anything came off.
static func settle(from := "") -> bool:
	var dropped := false
	for slot: String in worn.keys():
		var id := str(worn[slot])
		if not WEARABLES.has(id):
			worn.erase(slot)
			dropped = true
		elif (from == "" or WEARABLES[id].from == from) and not has(id):
			worn.erase(slot)
			dropped = true
	if dropped:
		PlayerLook.version += 1
	return dropped


## The look keys everything you wear sets ({} while [member hidden]).
static func look() -> Dictionary:
	var out := {}
	if hidden:
		return out
	for slot: String in SLOTS:
		var id := str(worn.get(slot, ""))
		if WEARABLES.has(id):
			out.merge(WEARABLES[id].look, true)
	return out


## True while anything is on.
static func dressed() -> bool:
	return not hidden and not worn.is_empty()


## What the Backpack and the HUD call [param id].
static func display_name(id: String) -> String:
	var w: Dictionary = WEARABLES.get(id, {})
	if w.has("name"):
		return str(w.name)
	if w.get("from", "") == "gear":
		var gear: GearData = Gear.get_gear(id)
		return gear.display_name if gear else id
	var item: ItemData = ItemDB.get_item(id)
	return item.display_name if item else id


static func description(id: String) -> String:
	var w: Dictionary = WEARABLES.get(id, {})
	if w.has("text"):
		return str(w.text)
	if w.get("from", "") == "gear":
		var gear: GearData = Gear.get_gear(id)
		return gear.description if gear else ""
	var item: ItemData = ItemDB.get_item(id)
	return item.description if item else ""


static func icon(id: String) -> Texture2D:
	var w: Dictionary = WEARABLES.get(id, {})
	if w.get("from", "") == "item" and w.has("name"):
		var own := ICONS % id
		return ItemArt.menu(load(own)) if ResourceLoader.exists(own) else null
	match str(w.get("from", "")):
		"gear":
			var gear: GearData = Gear.get_gear(id)
			return gear.icon if gear else null
		"keepsake":
			var path := Finds.ICONS % id
			return ItemArt.menu(load(path)) if ResourceLoader.exists(path) else null
	var item: ItemData = ItemDB.get_item(id)
	return item.icon if item else null


## Is [param id] one of the rare shiny things you can only find?
static func is_shiny(id: String) -> bool:
	return bool(WEARABLES.get(id, {}).get("shiny", false))


## The line saying what [param id]'s perk does, or "".
static func perk_text(id: String) -> String:
	return str(PERKS.get(str(WEARABLES.get(id, {}).get("perk", "")), ""))


## Is something with perk [param perk] on you right now? ("far_sight"
## only needs carrying.)
static func perk(name: String) -> bool:
	for id: String in WEARABLES:
		if str(WEARABLES[id].get("perk", "")) != name:
			continue
		if is_worn(id) or (name == "far_sight" and has(id)):
			return true
	return false


## How much farther than usual you spot animals (the binoculars).
static func spot_reach() -> float:
	return FAR_SIGHT if perk("far_sight") else 1.0


## Walking speed from what you wear (1 for most things).
static func speed_factor() -> float:
	return STRIDE if Warmth.outdoors and perk("stride") else 1.0


## The ItemData for every wearable item that's described here and not in a
## data file (ItemDB adds them at start).
static func make_items() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for id: String in WEARABLES:
		var w: Dictionary = WEARABLES[id]
		if str(w.from) != "item" or not w.has("name"):
			continue
		var item := ItemData.new()
		item.id = id
		item.display_name = str(w.name)
		item.description = str(w.text)
		var path := ICONS % id
		if ResourceLoader.exists(path):
			item.icon = load(path)
		out.append(item)
	return out


## A game saved before a quest handed out clothes: whatever wearable a quest
## you've already finished gives, and you don't have, goes in your pack.
## Returns the ids handed over.
static func grant_missing() -> Array[String]:
	var given: Array[String] = []
	for quest_id: String in QuestLog.completed:
		var quest := QuestLog.get_quest(quest_id)
		if quest == null:
			continue
		for id: String in quest.reward_items:
			# (one put away in the camp chest is still yours)
			if is_wearable(id) and str(WEARABLES[id].from) == "item" and Inventory.count(id) == 0 \
					and Camp.chest_count(id) == 0:
				Inventory.items[id] = 1
				given.append(id)
	return given


static func reset() -> void:
	worn.clear()
	hidden = false


static func save_data() -> Dictionary:
	return worn.duplicate()


static func load_data(data: Variant) -> void:
	worn.clear()
	if typeof(data) != TYPE_DICTIONARY:
		return
	for slot: String in data:
		var id := str(data[slot])
		if SLOTS.has(slot) and WEARABLES.has(id) and WEARABLES[id].slot == slot:
			worn[slot] = id
