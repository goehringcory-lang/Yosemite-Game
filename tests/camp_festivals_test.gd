extends Node
## Headless test of the High Sierra Camps' festivals (Festivals.CAMP_FESTIVALS):
## Sunrise Prom, the Merced Lake Beach Party, Space Camp at Vogelsang and
## Megatron at Glen Aulin. Covers their dates (open season, no clashes),
## each one's lead-up quest from the Valley (Megatron's cardboard from the
## recycling cages, the prom gown from the Ahwahnee's costume trunk, the
## Space Camp scope, the Beach Party ball) and its delivery to the camp,
## each host's part (ready or not, the choice, the reward, once a year), the
## crew's lines on the day, talk points staying single, the calendar, saving,
## and how each camp is dressed (CampFestivalSite.state_for, and room for it
## by the dining tent).
## Run: godot --headless --path . res://tests/camp_festivals_test.tscn
## Exit code is the number of failed checks.

var failures := 0


## Stands in for the dialogue box: keeps what's said, picks [member pick].
class FakeBox extends DialogueBox:
	var said: Array = []
	var asked: Array = []
	var pick := 0

	func say(lines: Array) -> void:
		said.append_array(lines)

	func choose(prompt: String, options: Array, _speaker := "", _icons := [], _details := [], _cursor := 0, _first_row := 0) -> int:
		asked.append([prompt, options])
		return pick

	func text() -> String:
		return "\n".join(said.map(func(l: Dictionary) -> String: return l.text))


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://camp_festivals_test_save.json"
	SaveManager.delete_save()
	test_definitions()
	test_quests()
	test_cages()
	await test_deliveries()
	await test_megatron()
	await test_cobble()
	await test_prom()
	await test_beach_and_space()
	await test_christmas()
	test_save()
	test_dressing()
	await test_room()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _on(id: String, hour := -1) -> Dictionary:
	var festival := Festivals.get_festival(id)
	GameClock.year = 1
	GameClock.season = festival.season
	GameClock.day = festival.day
	GameClock.minutes = (festival.hours[0] + 1 if hour < 0 else hour) * 60
	return festival


func _talk(id: String, pick := 0) -> FakeBox:
	var box := FakeBox.new()
	box.pick = pick
	await Festivals.camp_talk(box, id)
	return box


func test_definitions() -> void:
	var dates := {}
	for festival: Dictionary in Festivals.FESTIVALS:
		dates["%d-%d" % [festival.season, festival.day]] = festival.id
	check(Festivals.CAMP_FESTIVALS.size() == 4, "four camp festivals")
	for festival: Dictionary in Festivals.CAMP_FESTIVALS:
		var host := Festivals.host_of(festival)
		var ok: bool = HighSierraCamps.has_camp(festival.camp) and HighSierraCamps.is_built(festival.camp)
		ok = ok and host != null and festival.host == "hsc_%s_manager" % festival.camp
		ok = ok and HighSierraCamps.is_open_on(festival.season, festival.day) and festival.hours[0] < festival.hours[1]
		ok = ok and festival.hours[1] <= 21 and festival.reward.size() >= 3 and not festival.lines.is_empty()
		for id: String in festival.reward:
			ok = ok and ItemDB.get_item(id) != null
		for id: String in festival.get("needs", []):
			ok = ok and ItemDB.get_item(id) != null
		var key := "%d-%d" % [festival.season, festival.day]
		check(ok and not dates.has(key), "%s: a built camp, its manager hosts, open season, done by quiet hours, real items, its own day" % festival.name)
		dates[key] = festival.id
	check(Festivals.get_festival("megatron").season == GameClock.Season.FALL, "Megatron is the last, the night before the camps close")
	check(not dates.has("%d-%d" % [Festivals.CHRISTMAS.season, Festivals.CHRISTMAS.day]), "High Camp Christmas has a day of its own")
	check(Festivals.all().size() == Festivals.FESTIVALS.size() + 5, "the calendar has the Valley's, the camps' and High Camp Christmas")


## Each festival's lead-up quest: given in the Valley, in summer, by
## someone who's there, for real things, and handed over at the camp.
func test_quests() -> void:
	NewGame.reset()
	for festival: Dictionary in Festivals.CAMP_FESTIVALS:
		var quest := QuestLog.get_quest(festival.get("quest", ""))
		var ok := quest != null and QuestLog.get_character(quest.giver) != null and quest.offered_in & 2 != 0
		if festival.has("deliver"):
			for id: String in festival.deliver.items:
				ok = ok and ItemDB.get_item(id) != null
			ok = ok and quest.steps.any(func(st: Dictionary) -> bool: return st.get("ability", "") == festival.ready)
		else:
			ok = ok and ItemDB.get_item(festival.ready_item) != null \
				and quest.steps.any(func(st: Dictionary) -> bool: return st.get("item", "") == festival.ready_item) \
				and quest.steps.any(func(st: Dictionary) -> bool: return st.get("ability", "") == festival.sets)
		check(ok, "%s has its quest (%s), from someone in the Valley, in summer" % [festival.name, quest.title if quest else "none"])
	check(QuestLog.get_character("scope_regular") == null and QuestLog.ONE_OFF.any(func(c: CharacterData) -> bool: return c.id == "scope_regular"),
		"Dot Pemberton, who has the scope, is a one-off")


func _start(quest_id: String) -> void:
	var quest := QuestLog.get_quest(quest_id)
	QuestLog.active[quest_id] = 0
	for id: String in quest.start_items:
		Inventory.add(id, int(quest.start_items[id]))


## Megatron's boxes come from the Valley's recycling cages: two each, once a
## year, only while the quest wants them.
func test_cages() -> void:
	NewGame.reset()
	GameClock.year = 1
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 6
	check(Festivals.cage_boxes("village_store") == 0, "no boxes before Marty asks")
	_start("kessler_megatron_cardboard")
	check(Festivals.wants_boxes() and Festivals.take_cage_boxes("village_store") == 2 and Inventory.count(Festivals.BOX) == 2, "a cage hands over two flattened boxes")
	check(Festivals.take_cage_boxes("village_store") == 0, "...once a year")
	var cage := FestivalStash.new()
	cage.stash_id = "curry_store"
	cage.store = "Curry Village Store"
	check(cage.take().contains("4 of 6") and Inventory.count(Festivals.BOX) == 4, "the Curry Village cage, looked in, says how many so far")
	check(cage.take().contains("another store"), "...and points you on once it's given")
	cage.free()
	Festivals.take_cage_boxes("housekeeping_store")
	check(Inventory.count(Festivals.BOX) == 6 and not Festivals.wants_boxes(), "three cages, six boxes: enough for his head")
	var trunk := FestivalStash.new()
	trunk.kind = "trunk"
	check(not trunk.take().contains("Borrowed") and Inventory.count("prom_dress") == 0, "the costume trunk keeps its gown till Lucien asks")
	_start("marchand_prom_gown")
	check(trunk.take().contains("Borrowed") and Inventory.count("prom_dress") == 1, "...then you borrow it")
	check(not trunk.take().contains("Borrowed") and Inventory.count("prom_dress") == 1, "...just the one")
	trunk.free()


## Carrying the thing up: the manager takes it any day the camps are open,
## and the festival's ready.
func test_deliveries() -> void:
	NewGame.reset()
	GameClock.year = 1
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 16
	GameClock.minutes = 12 * 60
	check(not Festivals.has_camp_talk("hsc_merced_lake_manager"), "nothing to hand over yet")
	_start("greg_beach_ball")
	check(Inventory.count("beach_volleyball") == 1 and Festivals.has_camp_talk("hsc_merced_lake_manager"), "Greg's ball in your pack: Merced Lake's manager wants it")
	check(not Festivals.has_camp_talk("hsc_vogelsang_manager"), "...not Vogelsang's")
	var box := await _talk("hsc_merced_lake_manager")
	check(QuestLog.is_unlocked("hsc_ball_delivered") and Inventory.count("beach_volleyball") == 0 and box.text().contains("Delivered for The Merced Lake Beach Party"),
		"the ball's handed over and the Beach Party's ready")
	check(not Festivals.has_camp_talk("hsc_merced_lake_manager"), "...once")
	_start("reyes_space_scope")
	Inventory.add("spotting_scope", 1)
	await _talk("hsc_vogelsang_manager")
	check(QuestLog.is_unlocked("hsc_scope_delivered") and Festivals.is_ready(Festivals.get_festival("space_camp")), "the scope goes up to Vogelsang")
	_start("kessler_megatron_cardboard")
	Inventory.add(Festivals.BOX, 5)
	check(not Festivals.has_camp_talk("hsc_glen_aulin_manager"), "five boxes aren't a head")
	Inventory.add(Festivals.BOX, 1)
	box = await _talk("hsc_glen_aulin_manager")
	check(QuestLog.is_unlocked("hsc_megatron_cardboard") and Inventory.count(Festivals.BOX) == 0 and box.text().contains("Marty Kessler"),
		"six boxes go to Glen Aulin, and Marty will want to hear")
	GameClock.season = GameClock.Season.WINTER
	_start("greg_beach_ball")
	QuestLog.unlocks.erase("hsc_ball_delivered")
	Inventory.add("beach_volleyball", 1)
	check(not Festivals.has_camp_talk("hsc_merced_lake_manager"), "nobody takes deliveries while the camps are shut")


func test_megatron() -> void:
	NewGame.reset()
	var festival := _on("megatron")
	check(Festivals.has_camp_talk("hsc_glen_aulin_manager"), "Megatron's on: the Glen Aulin manager hosts")
	var box := await _talk("hsc_glen_aulin_manager")
	check(box.text().contains("Marty") and box.text().contains("A Head for Megatron") and not Festivals.went_this_year("megatron"),
		"no head yet: she sends you to Marty for the cardboard")
	_start("kessler_megatron_cardboard")
	Inventory.add(Festivals.BOX, 6)
	box = await _talk("hsc_glen_aulin_manager")
	check(Festivals.went_this_year("megatron") and Inventory.count(Festivals.BOX) == 0 and Inventory.count("megatron_ear") == 1,
		"on the night, six boxes become his head: the boxes go, Megatron's Ear comes")
	check(box.text().contains("You beautiful pack mule") and box.text().contains("Pack it in, pack it out"), "...handed over and the party, in one talk")
	check(box.text().contains("Cobble from the trail crew steps up with a torch") and box.asked.is_empty() and not QuestLog.is_unlocked(Festivals.LIT_BY_YOU),
		"without his torch, Cobble lights Megatron, the same as every year")
	check(not Festivals.has_camp_talk("hsc_glen_aulin_manager"), "once a year")
	check(Festivals.has_camp_talk("hsc_glen_aulin_cook") and not Festivals.wants_boxes(), "the crew still has a word, but wants no more boxes")
	check(Festivals.talk_points(10) == 10, "a camp festival doesn't double talk round the park")
	GameClock.minutes = (festival.hours[1]) * 60
	Festivals.attended.erase("megatron")
	check(not Festivals.has_camp_talk("hsc_glen_aulin_manager"), "after the night, no party")


## Cobble at Glen Aulin: twelve cans of King Cobra and a bottle of whiskey
## from the Camp Curry Store, and on Megatron night you light him.
func test_cobble() -> void:
	NewGame.reset()
	var cobble := QuestLog.get_character("cobble")
	var quest := QuestLog.get_quest("cobble_megatron_match")
	check(cobble != null and cobble.staff and quest != null and quest.giver == "cobble" and quest.camps_open, "Cobble is staff at Glen Aulin, and gives Megatron's Match while the camps are open")
	var store: ShopData = load("res://data/shops/village_store.tres")
	check(store.offers.any(func(o: ShopOffer) -> bool: return o.id == "whiskey") and ItemDB.get_item("whiskey") != null,
		"the Village Store sells a bottle of whiskey")
	var curry: ShopData = load("res://data/shops/curry_store.tres")
	check(curry.offers.any(func(o: ShopOffer) -> bool: return o.id == "king_cobra"), "...and the Camp Curry Store the King Cobra")
	check(Vendor.offers_open(curry).any(func(o: ShopOffer) -> bool: return o.id == "whiskey"), "...and the whiskey too, so it's all one stop")
	var have := quest.steps.map(func(st: Dictionary) -> String: return "%s x%d" % [st.get("item", ""), int(st.get("count", 1))])
	check("king_cobra x12" in have and "whiskey x1" in have and quest.reward_unlocks.has(Festivals.LIGHTER), "he wants twelve cans and a bottle, for the torch")
	# the quest, from Cobble
	GameClock.year = 1
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 10
	QuestLog.completed.append("partner_apron")
	QuestLog.talk_to("cobble")
	check(QuestLog.active.has(quest.id), "Cobble offers it in summer")
	Inventory.add("king_cobra", 11)
	Inventory.add("whiskey", 1)
	QuestLog.talk_to("cobble")
	check(QuestLog.active.has(quest.id) and Inventory.count("king_cobra") == 11, "eleven cans won't do")
	Inventory.add("king_cobra", 1)
	var lines := QuestLog.talk_to("cobble")
	check(QuestLog.is_completed(quest.id) and Festivals.has_torch() and Inventory.count("whiskey") == 0 and Inventory.count("king_cobra") == 1,
		"twelve and the bottle: the torch is yours (and one can back)")
	check(lines.any(func(l: Dictionary) -> bool: return l.text.contains("you're the one with the torch")), "...he says so")
	# Megatron night, with his head on, and the torch
	var festival := _on("megatron")
	QuestLog.unlocks.append(festival.ready)
	var box := await _talk("hsc_glen_aulin_manager", 1)
	check(box.asked.size() == 1 and box.asked[0][1].size() == 2 and box.text().contains("puts it in your hand"),
		"on the night, Cobble hands you the torch, and you choose when")
	check(box.text().contains("Forty people and one mule count down") and box.text().contains("Megatron goes up all at once")
		and QuestLog.is_unlocked(Festivals.LIT_BY_YOU) and Festivals.went_this_year("megatron") and Inventory.count("megatron_ear") == 1,
		"...you light him on the countdown, he burns, and the party's reward still comes")
	check(not box.text().contains("Cobble from the trail crew steps up"), "...and Cobble doesn't light him himself")
	check(CampFestivalSite.state_for("glen_aulin") == "megatron:burning:on", "he burns while the party's on")
	GameClock.minutes = 22 * 60
	check(CampFestivalSite.state_for("glen_aulin") == "megatron:embers", "...and after it he's a heap of embers")


func test_prom() -> void:
	NewGame.reset()
	_on("sunrise_prom")
	var box := await _talk("hsc_sunrise_manager")
	check(box.text().contains("No gown") and box.text().contains("Lucien Marchand") and not Festivals.went_this_year("sunrise_prom"), "no gown, no prom: ask the Ahwahnee's chef")
	box = await _talk("hsc_sunrise_housekeeper")
	check(Inventory.count(Festivals.CORSAGE) == 1, "the housekeeper pins a paper corsage on you")
	_start("marchand_prom_gown")
	Inventory.add("prom_dress", 1)
	box = await _talk("hsc_sunrise_manager", 1)
	var partner := Festivals.host_of({"host": "hsc_sunrise_cook"}).display_name
	check(box.asked.size() == 1 and box.asked[0][1].size() == 4 and box.text().contains("slow-dance with %s" % partner),
		"in the gown, you choose a partner from the crew (%s)" % partner)
	check(Inventory.count("tinfoil_crown") == 1 and Inventory.count("prom_dress") == 1 and Festivals.went_this_year("sunrise_prom") and QuestLog.is_unlocked("hsc_prom_danced"),
		"...get crowned in tinfoil, keep the gown, and Lucien's quest can end")
	GameClock.minutes = 12 * 60
	Festivals.attended.erase("sunrise_prom")
	check(not Festivals.has_camp_talk("hsc_sunrise_manager") and Festivals.today().id == "sunrise_prom", "before the hours, the day's on but the party isn't")


func test_beach_and_space() -> void:
	NewGame.reset()
	_on("beach_party")
	var box := await _talk("hsc_merced_lake_manager", 1)
	check(box.text().contains("Greg") and Inventory.count("golden_spatula") == 0, "no ball, no final: Greg might have one")
	QuestLog.unlocks.append("hsc_ball_delivered")
	box = await _talk("hsc_merced_lake_manager", 1)
	check(box.text().contains("Crew wins") and Inventory.count("golden_spatula") == 1, "with the ball, the volleyball final, for the crew, wins the Golden Spatula")
	_on("space_camp")
	box = await _talk("hsc_vogelsang_manager", 2)
	check(box.text().contains("Mateo Reyes") and Inventory.count("space_camp_patch") == 0, "no telescope, no Space Camp: Mateo might know of one")
	QuestLog.unlocks.append("hsc_scope_delivered")
	box = await _talk("hsc_vogelsang_manager", 0)
	check(box.text().contains("Saturn! The rings") and Inventory.count("space_camp_patch") == 1, "Space Camp: the scope on Saturn, and the patch")
	box = await _talk("hsc_vogelsang_cook")
	check(box.text().contains("freeze-dried"), "the cook has a line for the night")
	check(not Festivals.has_camp_talk("hsc_may_lake_manager"), "May Lake has no party tonight")


## High Camp Christmas (July 31): all five camps on the one day, a present
## in and a present out at each.
func test_christmas() -> void:
	NewGame.reset()
	var christmas := _on(Festivals.CHRISTMAS_ID, 12)
	var camps: Array = christmas.camps.keys()
	var all_camps := HighSierraCamps.all()
	check(camps.size() == 5 and all_camps.size() == 5 and all_camps.all(func(c: String) -> bool: return camps.has(c)), "all five camps keep Christmas")
	check(Festivals.today().id == Festivals.CHRISTMAS_ID and Festivals.is_on() and christmas.date == "July 31" and christmas.day == roundi(61.0 / 92.0 * 28.0),
		"July 31 is Summer 19: 61 days into a 92-day summer")
	check(Festivals.hours_text(christmas) == "7 AM to 9 PM, at every High Sierra Camp", "the morning's word says where: %s" % Festivals.hours_text(christmas))
	check(Festivals.talk_points(10) == 10 and Festivals.talk_to("").is_empty(), "it's the camps' own, not the Valley's")
	for camp: String in camps:
		var part := Festivals.christmas_at(camp)
		var ok: bool = HighSierraCamps.is_open(camp) and Festivals.host_of(part) != null and ItemDB.get_item(part.ornament) != null
		ok = ok and part.treat.keys().all(func(id: String) -> bool: return ItemDB.get_item(id) != null)
		ok = ok and CampFestivalSite.state_for(camp) == "camp_christmas:day:on"
		ok = ok and Festivals.has_camp_talk("hsc_%s_manager" % camp) and Festivals.has_camp_talk("hsc_%s_cook" % camp) and Festivals.has_camp_talk("hsc_%s_housekeeper" % camp)
		check(ok, "%s is open, dressed, and its crew has something to say" % camp)
	# a present from your pack
	Inventory.add("bread_pudding", 2)
	Inventory.add("lamon_apple", 1)
	check(Festivals.presents_to_give() == PackedStringArray(["bread_pudding"]), "you can wrap food, not story things")
	var box := await _talk("hsc_glen_aulin_manager", -1)
	check(Inventory.count("bread_pudding") == 2 and not Festivals.went_this_year("camp_christmas:glen_aulin") and box.text().contains("till nine"), "backing out keeps the swap for later")
	box = await _talk("hsc_glen_aulin_manager")
	# (one given, one in the parcel)
	check(Inventory.count("bread_pudding") == 2 and Inventory.count("ornament_glen_aulin") == 1 and box.asked[0][1].size() == 2, "Glen Aulin: a bread pudding in, the Pie-Tin Star and a bread pudding out")
	check(Inventory.count(Festivals.SANTA_HAT) == 1 and Wardrobe.is_worn(Festivals.SANTA_HAT), "...and a Santa hat, on your head")
	check(not Festivals.has_camp_talk("hsc_glen_aulin_manager") and Festivals.has_camp_talk("hsc_glen_aulin_cook") and Festivals.has_camp_talk("hsc_may_lake_manager"),
		"once at each camp: May Lake still has one for you")
	# empty-handed
	Inventory.remove("bread_pudding", 2)
	box = await _talk("hsc_may_lake_manager")
	check(box.text().contains("one hour of dishes") and Inventory.count("ornament_may_lake") == 1 and Inventory.count(Festivals.SANTA_HAT) == 1, "with nothing to wrap, an IOU for the dishes will do (and one hat's enough)")
	for camp: String in ["sunrise", "merced_lake", "vogelsang"]:
		box = await _talk("hsc_%s_manager" % camp, 99)
	check(Festivals.christmas_camps().size() == 5 and box.text().contains("All five camps") and Festivals.went_this_year(Festivals.CHRISTMAS_ID), "all five in one day gets a word")
	# next year
	GameClock.year = 2
	var bars := Inventory.count("chocolate_bar")
	check(Festivals.christmas_camps().is_empty() and Festivals.has_camp_talk("hsc_glen_aulin_manager"), "it comes round again next year")
	await _talk("hsc_glen_aulin_manager", 99)
	check(Inventory.count("ornament_glen_aulin") == 1 and Inventory.count("chocolate_bar") == bars + 1, "...with chocolate, since you have the ornament")
	var saved := Festivals.save_data()
	Festivals.start_new_game()
	Festivals.load_data(saved)
	check(Festivals.christmas_camps() == PackedStringArray(["glen_aulin"]), "which camps you've been to survives a save")
	GameClock.minutes = 21 * 60
	check(not Festivals.has_camp_talk("hsc_may_lake_manager") and CampFestivalSite.state_for("may_lake") == "camp_christmas:day", "at nine it's over, the tree still up")
	GameClock.day += 1
	check(CampFestivalSite.state_for("may_lake") == "" and not Festivals.has_camp_talk("hsc_may_lake_cook"), "...and gone the next day")


func test_save() -> void:
	NewGame.reset()
	GameClock.year = 1
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 6
	QuestLog.active["kessler_megatron_cardboard"] = 0
	Festivals.take_cage_boxes("village_store")
	Festivals.attended["sunrise_prom"] = 1
	var saved := Festivals.save_data()
	Festivals.start_new_game()
	Festivals.load_data(saved)
	check(Festivals.went_this_year("sunrise_prom") and Festivals.cage_boxes("village_store") == 0 and Festivals.cage_boxes("curry_store") == 2,
		"the prom and this year's emptied cage survive a save")


func test_dressing() -> void:
	NewGame.reset()
	GameClock.season = GameClock.Season.FALL
	GameClock.day = 4
	GameClock.minutes = 12 * 60
	check(CampFestivalSite.state_for("glen_aulin") == "megatron:building", "early fall, Megatron is going up")
	_on("megatron", 12)
	check(CampFestivalSite.state_for("glen_aulin") == "megatron:headless", "on the day he waits for his head")
	_on("megatron")
	Festivals.attended["megatron"] = 1
	check(CampFestivalSite.state_for("glen_aulin") == "megatron:burning:on", "after you bring it and the party's had, he burns while it's on")
	GameClock.minutes = 21 * 60 + 30
	check(CampFestivalSite.state_for("glen_aulin") == "megatron:embers", "...then he's embers")
	GameClock.day = 10
	check(CampFestivalSite.state_for("glen_aulin") == "", "the next day his ash is gone out on the mules")
	_on("sunrise_prom", 10)
	check(CampFestivalSite.state_for("sunrise") == "sunrise_prom:day" and CampFestivalSite.state_for("vogelsang") == "", "the prom banner's up all day, only at Sunrise")
	_on("space_camp")
	check(CampFestivalSite.state_for("vogelsang") == "space_camp:day:on", "Space Camp is on at night")


## Each camp has open ground by its dining tent for its festival.
func test_room() -> void:
	for festival: Dictionary in Festivals.CAMP_FESTIVALS:
		var region: Region = load("res://scenes/regions/%s.tscn" % HighSierraCamps.region_of(festival.camp)).instantiate()
		add_child(region)
		for i in 3:
			await get_tree().physics_frame
		var at := CampFestivalField.spot(region, festival.camp, festival.id)
		var room := at != Vector2.INF and CampFestivalField._room(WalkGrid.of(region), at, CampFestivalField.FOOTPRINTS[festival.id])
		check(room, "%s has room at %s" % [festival.name, HighSierraCamps.info(festival.camp).short])
		if festival.camp == "merced_lake":
			var court: Rect2 = CampFestivalField.KEEP_CLEAR_AT.merced_lake
			var foot: Rect2 = CampFestivalField.FOOTPRINTS[festival.id]
			check(not court.intersects(Rect2(region.to_local(at) + foot.position, foot.size)), "...clear of the volleyball court")
		if festival.id == "space_camp" or festival.id == "megatron":
			var state := "%s:day:on" % festival.id if festival.id != "megatron" else "megatron:burning:on"
			var site := CampFestivalSite.new()
			region.entities.add_child(site)
			site.setup(region, region.to_local(at), state)
			check(site.guests.size() == CampFestivalSite.LAYOUTS[festival.id].guests.size() and site.get_node_or_null("Megatron" if festival.id == "megatron" else "Rocket") != null,
				"%s is dressed: the big piece and its guests" % festival.name)
			if festival.id == "megatron":
				check(site.burn != null and not site.burn.embers, "...Megatron on fire")
				var embers := CampFestivalSite.new()
				region.entities.add_child(embers)
				embers.setup(region, region.to_local(at), "megatron:embers")
				check(embers.burn != null and embers.burn.embers and embers.get_node_or_null("Megatron") == null and embers.guests.is_empty(),
					"...and after the party, just his embers")
				embers.free()
			if festival.id == "space_camp":
				check(site.get_node_or_null("Scope") == null, "...no scope on the tripod till you bring it")
				site.free()
				QuestLog.unlocks.append("hsc_scope_delivered")
				site = CampFestivalSite.new()
				region.entities.add_child(site)
				site.setup(region, region.to_local(at), state)
				check(site.get_node_or_null("Scope") != null, "...and once it's up there, it's on its tripod by the rocket")
				QuestLog.unlocks.erase("hsc_scope_delivered")
		region.queue_free()
		await get_tree().process_frame
	# High Camp Christmas, at each of the five
	for camp: String in Festivals.CHRISTMAS.camps:
		var region: Region = load("res://scenes/regions/%s.tscn" % HighSierraCamps.region_of(camp)).instantiate()
		add_child(region)
		for i in 3:
			await get_tree().physics_frame
		var id := Festivals.CHRISTMAS_ID
		var at := CampFestivalField.spot(region, camp, id)
		check(at != Vector2.INF and CampFestivalField._room(WalkGrid.of(region), at, CampFestivalField.FOOTPRINTS[id]), "the Christmas tree has room at %s" % camp)
		var tent := region.get_spawn(HighSierraCamps.marker(camp, "dining_tent")).global_position
		check(at.distance_to(tent) < 200.0 and at.y > tent.y, "...down in camp, in front of the dining tent (%s from it)" % (at - tent))
		var site := CampFestivalSite.new()
		region.entities.add_child(site)
		site.setup(region, region.to_local(at), "%s:day:on" % id)
		check(site.get_node_or_null("ChristmasTree") != null and site.get_node_or_null("Presents") != null and site.guests.size() == CampFestivalSite.LAYOUTS[id].guests.size(),
			"...with presents under it and people swapping them")
		region.queue_free()
		await get_tree().process_frame
