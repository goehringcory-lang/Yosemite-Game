class_name DayLog
extends Node
## What happened today, for the page shown when you go to sleep (DaySummary):
## what you found and were given, new gear, first ascents, finished quests,
## perks, recipes learned and dishes made. Starts over each morning. World
## adds one; it is saved with the game so a mid-day save keeps the page.

## item id -> count, gear id -> count.
var items: Dictionary = {}
var gear: Dictionary = {}
## Display names, in the order they happened.
var ticks: PackedStringArray = []
var quests: PackedStringArray = []
var perks: PackedStringArray = []
var recipes: PackedStringArray = []
## "Name (2 hearts)" for each heart gained today.
var friends: PackedStringArray = []
## Animals new to the field log today.
var animals: PackedStringArray = []
## Rescue calls you saw through today (Rescues), as "title (who)".
var rescues: PackedStringArray = []
var dishes := 0
## Photographs taken today, and the pictures on Ansel's list they were the
## first to answer (Photos).
var photos := 0
var shots: PackedStringArray = []


func _ready() -> void:
	name = "DayLog"
	add_to_group("persist")
	Inventory.added.connect(_on_item_added)
	Gear.added.connect(_on_gear_added)
	QuestLog.ticked.connect(_on_ticked)
	QuestLog.quest_completed.connect(_on_quest_completed)
	Perks.unlocked.connect(_on_perk_unlocked)
	Recipes.learned.connect(_on_recipe_learned)
	# dishes off the fire: a recipe cooked there, or whatever went in the pot
	Recipes.made.connect(_on_recipe_made)
	Cooking.cooked.connect(_on_cooked)
	Friendship.heart_gained.connect(_on_heart)
	Rescues.rescued.connect(_on_rescued)
	FieldLog.logged.connect(_on_animal_logged)
	Photos.taken.connect(_on_photo_taken)
	Photos.list_ticked.connect(_on_shot_ticked)
	GameClock.day_started.connect(_on_day_started.unbind(3))


func _on_item_added(id: String, amount: int) -> void:
	items[id] = int(items.get(id, 0)) + amount


func _on_gear_added(id: String, amount: int) -> void:
	gear[id] = int(gear.get(id, 0)) + amount


func _on_quest_completed(quest: QuestData) -> void:
	quests.append(quest.title)


func _on_perk_unlocked(perk: Dictionary) -> void:
	perks.append(str(perk.get("name", "")))


func _on_recipe_learned(recipe: RecipeData) -> void:
	recipes.append(recipe.display_name)


func _on_recipe_made(recipe: RecipeData) -> void:
	if recipe.station in ["campfire", "stove"]:
		dishes += 1


func _on_cooked(_meal: String) -> void:
	dishes += 1


func _on_rescued(call: Dictionary) -> void:
	rescues.append("%s (%s)" % [call.title, call.who])


func _on_animal_logged(id: String) -> void:
	animals.append(str(FieldLog.get_animal(id).get("name", id)))


func _on_photo_taken(_photo: Dictionary) -> void:
	photos += 1


func _on_shot_ticked(entry: Dictionary) -> void:
	shots.append(str(entry.get("name", "")))


func _on_ticked(route_id: String) -> void:
	for route: RouteData in Guidebook.routes():
		if route.id == route_id:
			ticks.append(route.display_name)
			return
	ticks.append(route_id)


func _on_heart(character_id: String, hearts: int) -> void:
	var character := QuestLog.get_character(character_id)
	var who := character.display_name if character else character_id
	for i in friends.size():
		if friends[i].begins_with(who + " ("):
			friends.remove_at(i)
			break
	friends.append("%s (%d heart%s)" % [who, hearts, "" if hearts == 1 else "s"])


## A new morning starts the page over. Nights on a wall turn the days over
## too, but they come as the climb ends, after its first ascent went on the
## page: that stays for the page at bedtime.
func _on_day_started() -> void:
	if not GameClock.on_the_wall:
		clear()


func clear() -> void:
	items = {}
	gear = {}
	ticks = []
	quests = []
	perks = []
	recipes = []
	friends = []
	animals = []
	rescues = []
	dishes = 0
	photos = 0
	shots = []


## True when nothing worth a line happened.
func is_empty() -> bool:
	return items.is_empty() and gear.is_empty() and ticks.is_empty() and quests.is_empty() \
		and perks.is_empty() and recipes.is_empty() and friends.is_empty() and animals.is_empty() and rescues.is_empty() and dishes == 0 \
		and photos == 0


func save_data() -> Dictionary:
	return {"items": items, "gear": gear, "ticks": ticks, "quests": quests, "perks": perks,
		"recipes": recipes, "friends": friends, "animals": animals, "rescues": rescues, "dishes": dishes,
		"photos": photos, "shots": shots}


func load_data(data: Dictionary) -> void:
	items = data.get("items", {})
	gear = data.get("gear", {})
	ticks = PackedStringArray(data.get("ticks", []))
	quests = PackedStringArray(data.get("quests", []))
	perks = PackedStringArray(data.get("perks", []))
	recipes = PackedStringArray(data.get("recipes", []))
	friends = PackedStringArray(data.get("friends", []))
	animals = PackedStringArray(data.get("animals", []))
	rescues = PackedStringArray(data.get("rescues", []))
	dishes = int(data.get("dishes", 0))
	photos = int(data.get("photos", 0))
	shots = PackedStringArray(data.get("shots", []))
