extends Node
## Headless test of the wider wardrobe: climbing shoes, harnesses, seasonal
## hats and the rest (Wardrobe.WEARABLES with a "name"). Each is an item with
## an icon; the Mountain Shop and the stores sell some (winter hats only in
## fall and winter, sun hats only in spring and summer); harder side quests
## hand out others; two shiny ones lie hidden in the park and only there;
## the binoculars let you log animals from farther off; the Golden Slippers
## make friction moves cheaper and the Golden Tassel Cap quickens your walk;
## shoes and harnesses show on the walk and on the wall, and every new hat
## paints; an old save with a quest done gets that quest's clothes.
## Run: godot --headless --path . res://tests/closet_test.tscn
## Exit code is the number of failed checks.

const SHOPS := ["res://data/shops/curry_mountain_shop.tres", "res://data/shops/curry_store.tres",
	"res://data/shops/village_store.tres", "res://data/shops/greg_flies.tres"]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://closet_test_save.json"
	SaveManager.delete_save()
	test_catalog()
	test_sources()
	test_seasons_in_shops()
	test_quest_rewards()
	test_shiny_finds()
	test_binoculars()
	test_golden_slippers()
	test_stride()
	test_painting()
	test_old_save()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _fresh() -> void:
	NewGame.reset()
	PlayerLook.reset()


func _catalog() -> Array[String]:
	var out: Array[String] = []
	for id: String in Wardrobe.WEARABLES:
		if Wardrobe.WEARABLES[id].has("name") and str(Wardrobe.WEARABLES[id].from) == "item":
			out.append(id)
	return out


func _offers() -> Dictionary:
	var out := {}
	for path: String in SHOPS:
		var shop: ShopData = load(path)
		for offer: ShopOffer in shop.offers:
			out[offer.id] = offer
	return out


func _quest_rewards() -> Dictionary:
	var out := {}
	for quest_id: String in QuestLog._quests_by_id:
		var quest: QuestData = QuestLog.get_quest(quest_id)
		for id: String in quest.reward_items:
			if Wardrobe.is_wearable(id):
				out[id] = quest
	return out


func _find_rewards() -> Dictionary:
	var out := {}
	for find: Dictionary in Finds.all():
		for id: String in find.get("reward", {}):
			if Wardrobe.is_wearable(id):
				out[id] = find
	return out


func test_catalog() -> void:
	var ids := _catalog()
	check(ids.size() >= 25, "%d new things to wear" % ids.size())
	var slots := {}
	for id in ids:
		var item := ItemDB.get_item(id)
		check(item != null and item.display_name != "" and item.description != "" and item.icon != null,
			"%s is an item with a name, a line and an icon" % id)
		check(not TradeValues.tradeable(id), "%s isn't taken as payment" % id)
		slots[Wardrobe.WEARABLES[id].slot] = int(slots.get(Wardrobe.WEARABLES[id].slot, 0)) + 1
	check(int(slots.get("feet", 0)) >= 3, "several climbing shoes (%d)" % int(slots.get("feet", 0)))
	check(int(slots.get("harness", 0)) >= 3, "several harnesses (%d)" % int(slots.get("harness", 0)))
	check(int(slots.get("hat", 0)) >= 8, "lots of hats (%d)" % int(slots.get("hat", 0)))
	var shiny := ids.filter(func(id: String) -> bool: return Wardrobe.is_shiny(id))
	check(shiny.size() >= 1 and shiny.size() <= 2, "one or two shiny ones: %s" % [shiny])
	for id: String in shiny:
		check(Wardrobe.perk_text(id) != "", "shiny %s has a perk" % id)


func test_sources() -> void:
	var offers := _offers()
	var quests := _quest_rewards()
	var finds := _find_rewards()
	for id in _catalog():
		var from := int(offers.has(id)) + int(quests.has(id)) + int(finds.has(id)) + int(id == Rafting.CAP) \
			+ int(id == Museum.reward_item()) + int(id == Festivals.SANTA_HAT)
		check(from >= 1, "%s can be had (shop, quest, find, a full River Card, a full Museum card or High Camp Christmas)" % id)
		if Wardrobe.is_shiny(id):
			check(finds.has(id) and not offers.has(id) and not quests.has(id), "shiny %s is only found, never bought or given" % id)
	check(offers.size() > 0 and quests.size() >= 6, "%d quests give clothes" % quests.size())
	for id: String in quests:
		var quest: QuestData = quests[id]
		check(not quest.main_line, "%s comes from a side quest (%s), not the main story" % [id, quest.id])


func test_seasons_in_shops() -> void:
	_fresh()
	var shop: ShopData = load("res://data/shops/village_store.tres")
	var ids := func() -> Array:
		return Vendor.offers_open(shop).map(func(o: ShopOffer) -> String: return o.id)
	GameClock.season = GameClock.Season.WINTER
	check("pom_toboggan" in ids.call(), "the Village Store has toboggans in winter")
	GameClock.season = GameClock.Season.SUMMER
	check(not "pom_toboggan" in ids.call() and "flannel_shirt" in ids.call(), "but not in summer (flannel all year)")
	var curry: ShopData = load("res://data/shops/curry_store.tres")
	var curry_ids := Vendor.offers_open(curry).map(func(o: ShopOffer) -> String: return o.id)
	check("tassel_cap" in curry_ids and "summer_bandana" in curry_ids, "tassel caps and bandanas in summer at Curry")
	GameClock.season = GameClock.Season.WINTER
	curry_ids = Vendor.offers_open(curry).map(func(o: ShopOffer) -> String: return o.id)
	check(not "tassel_cap" in curry_ids, "and no tassel caps in winter")
	# buying one: paid in goods, then it's off the shelf
	GameClock.season = GameClock.Season.SUMMER
	var offer: ShopOffer = Vendor.offers_open(curry).filter(func(o: ShopOffer) -> bool: return o.id == "tassel_cap")[0]
	Inventory.add("chocolate_bar", 4)
	var paid := Vendor.trade_for(offer, curry)
	check(not paid.is_empty() and Inventory.count("tassel_cap") == 1, "you can trade for a tassel cap: %s" % [paid])
	check(not offer in Vendor.offers_open(curry), "one is enough: it's off the shelf")
	check(Wardrobe.wear("tassel_cap"), "and you can wear it")


func test_quest_rewards() -> void:
	_fresh()
	var quests := _quest_rewards()
	check(quests.has("binoculars") and quests.binoculars.id == "grinnell_field_notes", "Grinnell gives you binoculars")
	for id: String in ["big_wall_harness", "swami_belt", "lightning_headband", "trapper_hat", "nordic_toboggan", "glacier_glasses"]:
		check(quests.has(id), "a side quest gives the %s" % id)


func test_shiny_finds() -> void:
	_fresh()
	var finds := _find_rewards()
	for id: String in ["golden_slippers", "golden_tassel_cap"]:
		var find: Dictionary = finds.get(id, {})
		check(not find.is_empty() and find.get("shiny", false) and find.has("pos"), "%s lies somewhere, shiny" % id)
		if find.is_empty():
			continue
		check(Finds.take(find.id) and Inventory.count(id) == 1, "finding it puts %s in your pack" % id)
		check(Finds.reward_text(find).contains(Wardrobe.display_name(id)), "the find card names it")
	var spot := FindSpot.new()
	spot.find_id = str(finds.golden_slippers.id)
	Finds.found.erase(spot.find_id)
	add_child(spot)
	check(spot._twinkle == null or spot._twinkle.shiny, "its twinkle is the shiny gold one")
	spot.queue_free()


func test_binoculars() -> void:
	_fresh()
	var plain := Critters.spot_distance()
	check(is_equal_approx(Wardrobe.spot_reach(), 1.0), "no binoculars, the usual reach")
	Inventory.add("binoculars")
	check(Wardrobe.spot_reach() > 1.4 and Critters.spot_distance() > plain * 1.4,
		"with binoculars in your pack, you spot birds from %d px, not %d" % [Critters.spot_distance(), plain])
	Wardrobe.wear("binoculars")
	check(Wardrobe.is_worn("binoculars") and Wardrobe.spot_reach() > 1.4, "worn round your neck, the same")
	var sheet := PlayerLook.sheet()
	check(sheet != null, "and they show on your walking sheet")


func test_golden_slippers() -> void:
	_fresh()
	# the Apron is all slab: friction moves from the first pitch
	var route: RouteData = load("res://data/routes/glacier_point_apron.tres")
	var plain := ClimbState.new(route, 4, 7, {"climbing_shoes": 1})
	var slick := ClimbState.new(route, 4, 7, {"climbing_shoes": 1, "smear": true})
	var cheaper := 0
	var dearer := 0
	for r: int in plain.holds:
		for c: int in plain.holds[r]:
			var a := plain.move_cost(r, c)
			var b := slick.move_cost(r, c)
			cheaper += int(b < a)
			dearer += int(b > a)
	check(dearer == 0, "the Golden Slippers never make a move dearer")
	check(cheaper > 0 or not plain.style() in ClimbState.FRICTION_STYLES, "and friction moves on %s cost less (%d cheaper)" % [route.id, cheaper])
	Inventory.add("golden_slippers")
	check(not Wardrobe.perk("smear"), "carried isn't enough: you wear them")
	Wardrobe.wear("golden_slippers")
	check(Wardrobe.perk("smear"), "worn, the perk is on")


func test_stride() -> void:
	_fresh()
	Inventory.add("golden_tassel_cap")
	Warmth.outdoors = true
	check(is_equal_approx(Wardrobe.speed_factor(), 1.0), "the cap in your pack doesn't speed you")
	Wardrobe.wear("golden_tassel_cap")
	check(Wardrobe.speed_factor() > 1.0, "worn, you walk faster outdoors (x%.2f)" % Wardrobe.speed_factor())
	Warmth.outdoors = false
	check(is_equal_approx(Wardrobe.speed_factor(), 1.0), "but not indoors")
	Warmth.outdoors = true


func test_painting() -> void:
	_fresh()
	var plain := PlayerLook.sheet().get_image()
	for id in _catalog():
		Inventory.add(id)
	var looked := {}
	for id in _catalog():
		Wardrobe.wear(id)
		var img := PlayerLook.sheet().get_image()
		var face := PlayerLook.face("happy")
		check(img != null and face != null, "%s paints a sheet and a portrait" % id)
		if Wardrobe.WEARABLES[id].slot in ["feet", "harness", "hat"]:
			check(img.get_data() != plain.get_data(), "%s shows on your walking sheet" % id)
		Wardrobe.take_off(id)
		looked[id] = true
	# on the wall: the shoes and harness you wear
	Wardrobe.wear("purple_velcros")
	Wardrobe.wear("alpine_harness")
	ClimbSprites._wear()
	check(ClimbSprites.SHOE.is_equal_approx(Palette32.nearest(Color("6f5aa6"))), "the climber's shoes are the purple ones")
	check(ClimbSprites.HARNESS.is_equal_approx(Palette32.nearest(Color("d9772a"))), "and the harness is orange")
	check(ClimberStyle.current().shoe == ClimberStyle.ramp(Color("6f5aa6")), "the v2 climber too")
	var tex := ClimbSprites.climber(ClimbSprites.stance(0), {"climbing_shoes": 1, "harness": 1})
	check(tex != null, "the climber paints in them")
	Wardrobe.take_off("purple_velcros")
	Wardrobe.take_off("alpine_harness")
	ClimbSprites._wear()
	check(ClimbSprites.SHOE.is_equal_approx(ClimbSprites.DEFAULT_SHOE) and ClimbSprites.HARNESS.is_equal_approx(ClimbSprites.DEFAULT_HARNESS), "off again, the red shoes and the gold harness")


func test_old_save() -> void:
	_fresh()
	QuestLog.completed.append("grinnell_field_notes")
	SaveManager.save_game()
	_fresh()
	SaveManager.load_game()
	check(Inventory.count("binoculars") == 1, "an old save with Grinnell's notebook done gets the binoculars")
