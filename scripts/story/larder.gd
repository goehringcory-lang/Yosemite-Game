extends Node
## Tracks how fresh each perishable item in the Inventory is, and spoils it
## overnight when its shelf life runs out.
##
## The Inventory only stores counts, so the Larder watches it and keeps a
## matching list of "days left" per unit. New items arrive fresh; when items
## are used, the oldest go first.

## Item id -> Array of days left for each unit, oldest (smallest) first.
var batches: Dictionary = {}
## What spoiled in the most recent night ("Spoiled overnight: ..."), or "".
## World adds it to the wake-up message, since the screen is black when it happens.
var last_spoiled := ""


func _ready() -> void:
	add_to_group("persist")
	Inventory.changed.connect(_reconcile)
	GameClock.day_started.connect(_on_day_started.unbind(3))


func days_left(id: String) -> int:
	var list: Array = batches.get(id, [])
	return list[0] if not list.is_empty() else 0


## Items in the pack that will spoil at the end of today (days left <= 1),
## as item id -> count.
func spoiling_tonight() -> Dictionary:
	var out := {}
	for id: String in batches:
		var list: Array = batches[id]
		var n := 0
		for days in list:
			if int(days) <= 1:
				n += 1
		if n > 0:
			out[id] = n
	return out


## "3 Wild Strawberries and 1 Miner's Lettuce", or "" when nothing spoils tonight.
func spoiling_summary() -> String:
	var soon := spoiling_tonight()
	if soon.is_empty():
		return ""
	var ids := soon.keys()
	ids.sort()
	var parts := PackedStringArray()
	for id: String in ids:
		var item := ItemDB.get_item(id)
		parts.append(ItemDB.count_name(int(soon[id]), item.display_name if item else id))
	if parts.size() == 1:
		return parts[0]
	return ", ".join(parts.slice(0, parts.size() - 1)) + " and " + parts[-1]


## True while the night's spoiled food comes out of the pack: the batches
## already lost those units, so reconciling after the first removal would
## refill the next kind's list with fresh ones (and then drop its oldest).
var _spoiling := false
## True while SaveManager.load_game() is restoring autoloads: wait until
## Perks, Cooking, Lessons and Larder have all loaded before reconciling.
var _loading := false


## Brings the batches back in line with the Inventory's counts.
func _reconcile(quiet := false) -> void:
	if _spoiling or _loading:
		return
	for id: String in batches.keys():
		if not Inventory.items.has(id):
			batches.erase(id)
	for id: String in Inventory.items:
		var life := FoodDB.shelf_life(id)
		if life <= 0:
			continue
		var list: Array = batches.get(id, [])
		var have := Inventory.count(id)
		if not quiet and list.size() < have and life <= TEACH_LIFE:
			teach_spoiling() # something that won't keep has come into the pack
		while list.size() < have:
			list.append(life) # fresh items are the newest, so they go last
		if not quiet and list.size() > have:
			Lessons.did("spoil", "use") # eaten, cooked, traded or given away first
		while list.size() > have:
			list.pop_front() # the oldest get used first
		batches[id] = list


## Reconciles batches after SaveManager finishes loading all autoloads, so
## Perks (lamons_cellar) are in place and loading never pops the spoil tip.
func reconcile_after_load() -> void:
	_reconcile(true)


## Foods that keep this many days or fewer start the first-time spoiling tip.
const TEACH_LIFE := 4
## Dishes cooked, or nights food has spoiled, that mean you know about it.
const VETERAN_DISHES := 3
const VETERAN_SPOILS := 2


## The first-time tip about food spoiling (Lessons "spoil"): a card says to
## look at how long it keeps and to use it first. Someone who has cooked a
## few dishes or lost food already (an old save too) never sees it.
func teach_spoiling() -> void:
	if Lessons.knows("spoil"):
		return
	if Cooking.discovered.size() >= VETERAN_DISHES or Perks.stat("food_spoiled") >= VETERAN_SPOILS:
		Lessons.learn("spoil")
		return
	Lessons.begin("spoil")


func _on_day_started() -> void:
	last_spoiled = ""
	var spoiled := {}
	for id: String in batches:
		var list: Array = batches[id]
		for i in list.size():
			list[i] -= 1
		while not list.is_empty() and list[0] <= 0:
			list.pop_front()
			spoiled[id] = spoiled.get(id, 0) + 1
	if spoiled.is_empty():
		return
	var names := PackedStringArray()
	_spoiling = true
	for id: String in spoiled:
		Inventory.remove(id, spoiled[id])
		var item := ItemDB.get_item(id)
		names.append(ItemDB.count_name(spoiled[id], item.display_name if item else id))
	_spoiling = false
	_reconcile()
	Perks.note("food_spoiled")
	teach_spoiling() # the first loss: a card on how to keep food
	last_spoiled = "Spoiled overnight: %s." % ", ".join(names)


## Gives back the days left of [param days] units of [param id] that just
## came into the pack from the camp chest, in place of the fresh ones
## Inventory.add assumed, so a trip through the chest never freshens food.
func receive(id: String, days: Array) -> void:
	var list: Array = batches.get(id, [])
	if list.is_empty() or days.is_empty():
		return
	for i in mini(days.size(), list.size()):
		list.pop_back() # the newest: the ones that just arrived
	list.append_array(days)
	list.sort()
	batches[id] = list


func save_data() -> Dictionary:
	return {"batches": batches}


func load_data(data: Dictionary) -> void:
	batches = {}
	var saved: Dictionary = data.get("batches", {})
	for id in saved:
		var list: Array = []
		for days in saved[id]:
			list.append(int(days))
		batches[str(id)] = list
	_reconcile()
