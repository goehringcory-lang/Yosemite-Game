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
const SLOTS := {"top": "Top", "hat": "Head", "eyes": "Eyes", "neck": "Neck", "pin": "Pinned on"}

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
	match str(w.get("from", "")):
		"gear":
			var gear: GearData = Gear.get_gear(id)
			return gear.icon if gear else null
		"keepsake":
			var path := Finds.ICONS % id
			return load(path) if ResourceLoader.exists(path) else null
	var item: ItemData = ItemDB.get_item(id)
	return item.icon if item else null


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
