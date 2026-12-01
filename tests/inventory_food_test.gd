extends Node
## Headless test of what you carry and what it's worth to eat: Inventory
## (scripts/autoload/inventory.gd: add, remove, signals, save round trip,
## dropping items that no longer exist), ItemDB (the registry and the
## plural names in messages) and FoodDB (energy, shelf life, meals from the
## pot, Lamon's Cellar). It also checks the data hangs together: every item
## has a unique id and a name, and every food in FoodDB is a real item.
## The world isn't loaded.
## Run: godot --headless --path . res://tests/inventory_food_test.tscn
## Exit code is the number of failed checks.

var failures := 0
var changes := 0
var added := []


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	Inventory.changed.connect(func(): changes += 1)
	Inventory.added.connect(func(id, n): added.append([id, n]))
	test_inventory()
	test_inventory_save()
	test_registry()
	test_names()
	test_food()
	test_meals()
	test_cellar()
	Inventory.start_new_game()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_inventory() -> void:
	Inventory.start_new_game()
	check(Inventory.count("wild_strawberry") == 0, "an unknown item counts 0")
	changes = 0
	added.clear()
	Inventory.add("wild_strawberry")
	check(Inventory.count("wild_strawberry") == 1, "add defaults to one")
	Inventory.add("wild_strawberry", 4)
	check(Inventory.count("wild_strawberry") == 5, "adds stack")
	check(changes == 2 and added == [["wild_strawberry", 1], ["wild_strawberry", 4]], "each add signals changed and added with the amount")
	check(not Inventory.remove("wild_strawberry", 6), "you can't remove more than you have")
	check(Inventory.count("wild_strawberry") == 5, "and a failed remove takes nothing")
	check(Inventory.remove("wild_strawberry", 2) and Inventory.count("wild_strawberry") == 3, "remove takes some")
	check(Inventory.remove("wild_strawberry", 3), "remove takes the last")
	check(not Inventory.items.has("wild_strawberry"), "an emptied stack is erased, not left at zero")
	check(Inventory.remove("wild_strawberry", 0) and Inventory.remove("miners_lettuce", 0), "removing zero always succeeds")
	check(Inventory.remove("miners_lettuce", -2), "so does a negative amount (a no-op)")
	check(not Inventory.remove("miners_lettuce"), "removing something you don't have fails")
	changes = 0
	Inventory.start_new_game()
	check(Inventory.items.is_empty() and changes == 1, "a new game empties the pack and signals")


func test_inventory_save() -> void:
	Inventory.start_new_game()
	Inventory.add("wild_strawberry", 3)
	Inventory.add("miners_lettuce", 1)
	var through_json: Dictionary = JSON.parse_string(JSON.stringify(Inventory.save_data()))
	Inventory.start_new_game()
	Inventory.load_data(through_json)
	check(Inventory.count("wild_strawberry") == 3 and Inventory.count("miners_lettuce") == 1, "the pack comes back through JSON")
	check(Inventory.items.wild_strawberry is int, "counts are ints after loading (JSON gives floats)")
	Inventory.load_data({"items": {"corn_seed_packet": 2, "wild_strawberry": 1}})
	check(not Inventory.items.has("corn_seed_packet") and Inventory.count("wild_strawberry") == 1, "an item that no longer exists is dropped; loading replaces the old pack")
	Inventory.load_data({})
	check(Inventory.items.is_empty(), "no data loads an empty pack")
	changes = 0
	Inventory.load_data({"items": {}})
	check(changes == 1, "loading signals changed so the HUD redraws")


func test_registry() -> void:
	var seen := {}
	var all_ok := true
	for item: ItemData in ItemDB.ITEMS:
		if item.id == "" or item.display_name == "" or seen.has(item.id):
			all_ok = false
			print("      bad or duplicate item: '%s' / '%s'" % [item.id, item.display_name])
		seen[item.id] = true
	check(all_ok, "all %d items have an id and a name, and no id is used twice" % ItemDB.ITEMS.size())
	check(ItemDB.get_item("wild_strawberry") != null and ItemDB.get_item("wild_strawberry").display_name == "Wild Strawberry", "get_item finds an item by id")
	check(ItemDB.get_item("not_a_thing") == null and ItemDB.get_item("") == null, "an unknown or empty id gives null")
	var foragers := ItemDB.forage_items()
	check(not foragers.is_empty() and foragers.all(func(i: ItemData) -> bool: return i.forage_per_day > 0), "forage_items lists only things that grow back")
	check(foragers.has(ItemDB.get_item("wild_strawberry")), "wild strawberries are forage")
	var orphans := []
	for id: String in FoodDB.FOODS:
		if ItemDB.get_item(id) == null:
			orphans.append(id)
	check(orphans.is_empty(), "every food in FoodDB is a real item %s" % str(orphans))
	var bad := []
	for id: String in FoodDB.FOODS:
		var f: Dictionary = FoodDB.FOODS[id]
		if int(f.energy) < 0 or int(f.shelf_life) < 0:
			bad.append(id)
	check(bad.is_empty(), "no food has negative energy or shelf life %s" % str(bad))


func test_names() -> void:
	check(ItemDB.count_name(1, "Cam") == "1 Cam", "one of something")
	check(ItemDB.count_name(2, "Cam") == "2 Cams", "plain plural")
	check(ItemDB.count_name(3, "Wild Strawberry") == "3 Wild Strawberries", "-y becomes -ies")
	check(ItemDB.count_name(2, "Monkey") == "2 Monkeys", "-ey just takes an s")
	check(ItemDB.count_name(2, "Pine Nuts") == "2 Pine Nuts", "names already plural stay put")
	check(ItemDB.count_name(3, "Trail Mix") == "3 Trail Mix", "mass nouns stay put")
	check(ItemDB.count_name(2, "Pilot Bread") == "2 Pilot Bread", "so does Pilot Bread")
	check(ItemDB.count_name(2, "Box") == "2 Boxes" and ItemDB.count_name(2, "Brush") == "2 Brushes" and ItemDB.count_name(2, "Moss") == "2 Moss", "-x and -sh take -es; -ss already ends in s")
	check(ItemDB.count_name(2, "Degnan's Bread") == "2 loaves of Degnan's Bread", "Degnan's Bread has its own plural")
	check(ItemDB.count_name(1, "Degnan's Bread") == "1 Degnan's Bread", "but only when there are several")
	check(ItemDB.count_name(0, "Cam") == "0 Cams", "zero is plural")


func test_food() -> void:
	check(FoodDB.energy("wild_strawberry") == 10 and FoodDB.shelf_life("wild_strawberry") == 2, "strawberries: 10 energy, keep 2 days")
	check(FoodDB.is_food("wild_strawberry") and FoodDB.is_edible("wild_strawberry"), "and are edible food")
	check(FoodDB.is_food("morel_mushroom") and not FoodDB.is_edible("morel_mushroom"), "a raw morel is food but can't be eaten until cooked")
	check(FoodDB.energy("not_a_thing") == 0 and FoodDB.shelf_life("not_a_thing") == 0 and not FoodDB.is_food("not_a_thing"), "unknown ids are worth nothing and never spoil")
	Inventory.start_new_game()
	check(FoodDB.edible_in_inventory().is_empty() and FoodDB.carried_energy() == 0, "an empty pack has no food energy")
	Inventory.add("wild_strawberry", 3)
	Inventory.add("yampah", 2)
	Inventory.add("morel_mushroom", 5)
	Inventory.add("rental_shoes", 1)
	var edible := FoodDB.edible_in_inventory()
	check(edible == ["yampah", "wild_strawberry"], "edible food is listed best energy first, without raw or non-food items %s" % str(edible))
	check(FoodDB.carried_energy() == 12 * 2 + 10 * 3, "carried energy adds up count times energy (54)")
	Inventory.remove("yampah", 2)
	check(FoodDB.carried_energy() == 30, "and follows what you eat")


func test_meals() -> void:
	var id := Cooking.meal_id({"dish": "simmered_berries", "energy": 18, "effect": "", "moves": 0})
	check(id == "meal.simmered_berries.18.none.0", "a meal's id holds its dish, energy, effect and moves (%s)" % id)
	check(Cooking.is_meal(id) and FoodDB.is_food(id), "a cooked meal is food")
	check(FoodDB.energy(id) == 18, "its energy comes from the id")
	check(FoodDB.shelf_life(id) == int(Cooking.DISHES.simmered_berries.keeps) + int(Perks.bonus("lamons_cellar")), "its shelf life comes from the dish")
	check(ItemDB.get_item(id) != null, "ItemDB makes an item for it")
	var effect_id := Cooking.meal_id({"dish": "simmered_berries", "energy": 22, "effect": Cooking.EFFECTS.keys()[0], "moves": 6})
	check(Cooking.parse(effect_id).moves == 6 and Cooking.parse(effect_id).effect == Cooking.EFFECTS.keys()[0], "a meal with an effect parses back")
	for bad in ["meal.", "meal.simmered_berries", "meal.no_such_dish.5.none.0", "meal.simmered_berries.5.no_effect.0", "meal.simmered_berries.5.none.0.9"]:
		check(not Cooking.is_meal(bad) and FoodDB.energy(bad) == 0 and FoodDB.shelf_life(bad) == 0 and not FoodDB.is_food(bad), "'%s' isn't a meal and is worth nothing" % bad)


func test_cellar() -> void:
	var saved: Dictionary = Perks.save_data()
	Perks.start_new_game()
	var base := FoodDB.shelf_life("wild_strawberry")
	check(base == 2, "without the perk strawberries keep 2 days")
	check(FoodDB.shelf_life("king_cobra") == 90, "long-lasting food has its own life")
	Perks.earned.append("lamons_cellar")
	check(FoodDB.shelf_life("wild_strawberry") == 3, "Lamon's Cellar adds a day to spoiling food")
	check(FoodDB.shelf_life("not_a_thing") == 0, "but never to something that doesn't keep")
	Perks.load_data(saved)
