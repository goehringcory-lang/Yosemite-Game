extends Node
## Dumps what every quest asks for and gives, the routes' gear and the shops'
## offers, as JSON, for the pacing model (tools/pacing/pacing_model.py).
##   godot --headless --path . res://tools/pacing/pacing_dump.tscn
## Writes user://pacing_dump.json (and prints its path).

const SHOP_DIR := "res://data/shops/"


func _ready() -> void:
	await get_tree().process_frame
	var out := {"quests": [], "routes": [], "shops": {}, "gear": {}, "home": [], "residency": Camp.RESIDENCY}
	for quest: QuestData in QuestLog.QUESTS:
		var steps := []
		for step: Dictionary in quest.steps:
			var s := {}
			for key in step:
				if not key in ["objective", "reminder", "done"]:
					s[key] = step[key]
			steps.append(s)
		var items := {}
		for id: String in quest.reward_items:
			items[id] = {"count": quest.reward_items[id], "value": TradeValues.base(id) if TradeValues.tradeable(id) else 0.0,
				"food": FoodDB.is_food(id), "energy": FoodDB.energy(id) if FoodDB.is_food(id) else 0}
		out.quests.append({
			"id": quest.id, "title": quest.title, "giver": quest.giver, "main": quest.main_line,
			"press": quest.press_line, "guardian": quest.guardian_line, "unhurried": quest.unhurried,
			"yearly": quest.yearly,
			"requires": Array(quest.requires), "offered_in": quest.offered_in, "camps_open": quest.camps_open,
			"start_items": quest.start_items, "start_unlocks": Array(quest.start_unlocks), "steps": steps,
			"reward_gear": quest.reward_gear, "reward_items": items,
			"reward_recipes": Array(quest.reward_recipes), "reward_unlocks": Array(quest.reward_unlocks),
			"intro_lines": quest.intro.size(), "outro_lines": quest.outro.size(),
		})
	for thing: Dictionary in Camp.home_things():
		out.home.append({"id": thing.id, "quest": thing.quest, "yield": thing.get("yield", {})})
	for k: Dictionary in Camp.KEEPSAKES:
		out.home.append({"id": "keepsake:" + str(k.quest), "quest": k.quest, "keepsake": true})
	for route: RouteData in Guidebook.routes():
		out.routes.append({"id": route.id, "grade": route.grade, "gear": route.required_gear, "nights": route.nights,
			"pitches": route.pitches.size(), "hub": route.destination_hub, "partner": route.partner_quest,
			"boulder": route.boulder, "food": ClimbProfiles.recommended_food(route)})
	out["forage"] = {}
	for item: ItemData in ItemDB.forage_items():
		out.forage[item.id] = {"seasons": item.forage_seasons, "lean": item.lean_seasons, "per_day": item.forage_per_day,
			"energy": FoodDB.energy(item.id) if FoodDB.is_food(item.id) else 0, "value": TradeValues.base(item.id)}
	for file in DirAccess.get_files_at(SHOP_DIR):
		if not file.ends_with(".tres"):
			continue
		var shop: ShopData = load(SHOP_DIR + file)
		var offers := []
		for o: ShopOffer in shop.offers:
			offers.append({"kind": o.kind, "id": o.id, "amount": o.amount, "price": o.price, "trade": o.trade,
				"requires": o.requires, "max": o.max_owned, "quest": o.requires_quest})
		out.shops[file.get_basename()] = {"keeper": shop.keeper, "tastes": shop.tastes, "offers": offers}
	var f := FileAccess.open("user://pacing_dump.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	print("WROTE " + ProjectSettings.globalize_path("user://pacing_dump.json"))
	get_tree().quit()
