extends Node
## Headless test of the clothes you can wear (Wardrobe): the yellow team
## shirt Mateo hands you when you join Search and Rescue lands in your pack;
## from the Backpack you put it on and take it off, and it shows on your
## walking sheet, your portrait and the climbing screens. One thing per slot;
## gear (the puffy) and keepsakes off the curio shelf can be worn too; what
## you no longer have comes off; the character screen shows the look under
## your clothes; a save keeps what you chose under what you wear; an old
## save with the team joined gets its shirt; and the prom puts the gown and
## the crown on you.
## Run: godot --headless --path . res://tests/wardrobe_test.tscn
## Exit code is the number of failed checks.

const SAR_YELLOW := Color("e8b820")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://wardrobe_test_save.json"
	SaveManager.delete_save()
	test_definitions()
	test_shirt_from_mateo()
	test_wear_and_look()
	test_slots_and_sources()
	test_comes_off()
	test_character_screen()
	test_save_and_load()
	test_old_save_gets_shirt()
	await test_backpack()
	test_prom()
	test_small_talk()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _fresh() -> void:
	NewGame.reset()
	PlayerLook.reset()


## How many pixels of the sheet's first frame (standing, facing you) are
## close to [param c].
func _pixels_like(tex: Texture2D, c: Color, region := Rect2i(0, 0, 32, 48)) -> int:
	c = Palette32.nearest(c)
	var img := tex.get_image()
	var n := 0
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			var p := img.get_pixel(x, y)
			if p.a > 0.5 and absf(p.r - c.r) + absf(p.g - c.g) + absf(p.b - c.b) < 0.18:
				n += 1
	return n


func test_definitions() -> void:
	for id: String in Wardrobe.WEARABLES:
		var w: Dictionary = Wardrobe.WEARABLES[id]
		check(Wardrobe.SLOTS.has(w.slot), "%s goes on a known slot" % id)
		match str(w.from):
			"item":
				check(ItemDB.get_item(id) != null, "%s is an item" % id)
			"gear":
				check(Gear.get_gear(id) != null, "%s is gear" % id)
			"keepsake":
				check(Finds.is_keepsake(Finds._by_id.get(id, {})), "%s is a keepsake find" % id)
		check(Wardrobe.icon(id) != null and Wardrobe.display_name(id) != id and Wardrobe.description(id) != "", "%s has an icon, a name and a line" % id)
	check(not TradeValues.tradeable("sar_shirt"), "the team shirt isn't for trade")


func test_shirt_from_mateo() -> void:
	_fresh()
	var quest := QuestLog.get_quest(Rescues.JOIN_QUEST)
	check(quest.reward_items.get("sar_shirt", 0) == 1, "joining Search and Rescue gives the yellow shirt")
	QuestLog.completed.append_array(["clark_register", "shop_guidebook", "shop_outfit", "partner_apron", "leonard_belay"])
	Rescues.talk_to("jo_tolliver")
	QuestLog.talk_to("jo_tolliver")
	check(QuestLog.active.has(Rescues.JOIN_QUEST), "Jo signs you up and sends you to Mateo")
	var lines := QuestLog.talk_to("mateo_reyes")
	check(QuestLog.is_completed(Rescues.JOIN_QUEST), "Mateo's step finishes the join quest")
	check(Inventory.count("sar_shirt") == 1, "the yellow shirt is in your pack")
	var told := false
	for line in lines:
		told = told or str(line.get("text", "")).contains("pack")
	check(told, "Mateo tells you it's in your pack to put on")


func test_wear_and_look() -> void:
	_fresh()
	var plain := PlayerLook.sheet()
	check(_pixels_like(plain, SAR_YELLOW) < 4, "the shipped look wears no yellow")
	check(not Wardrobe.wear("sar_shirt"), "you can't wear a shirt you haven't got")
	Inventory.add("sar_shirt")
	var before := PlayerLook.version
	check(Wardrobe.wear("sar_shirt") and Wardrobe.is_worn("sar_shirt"), "with it in your pack, it goes on")
	check(PlayerLook.version != before and not PlayerLook.is_default(), "putting it on changes your look")
	check(str(PlayerLook.chosen_value("top")) == "e8b820" and PlayerLook.look().top == "e8b820", "your top is the team's yellow")
	var dressed := PlayerLook.sheet()
	if OS.has_environment("WARDROBE_SHEET"):
		dressed.get_image().save_png(OS.get_environment("WARDROBE_SHEET"))
	check(dressed != plain and _pixels_like(dressed, SAR_YELLOW) >= 24, "your walking sheet shows the yellow shirt (%d px)" % _pixels_like(dressed, SAR_YELLOW))
	var face: AtlasTexture = PlayerLook.face("happy")
	var face_img: Image = face.atlas.get_image().get_region(face.region)
	var yellow := 0
	for y in range(face_img.get_height() - 16, face_img.get_height()):
		for x in face_img.get_width():
			var p := face_img.get_pixel(x, y)
			if p.a > 0.5 and p.r > 0.7 and p.g > 0.55 and p.b < 0.35:
				yellow += 1
	check(yellow > 40, "your portrait's shoulders are yellow (%d px)" % yellow)
	var climb := PlayerLook.climb_colors()
	check(climb.shirt.is_equal_approx(Palette32.nearest(SAR_YELLOW)), "the climbing screen's shirt is yellow")
	check(ClimberStyle.current().shirt[ClimberStyle.BASE].is_equal_approx(Palette32.nearest(SAR_YELLOW)), "the v2 climber's shirt is yellow")
	check(PlayerLook.belayer_look({"top": "6a8a4a"}).top == "e8b820", "you belay in the yellow shirt")
	check(PlayerLook.tint("top", "6a8a4a").is_equal_approx(Palette32.nearest(SAR_YELLOW)), "the small figures drawn in code wear it too")
	Wardrobe.take_off("sar_shirt")
	check(not Wardrobe.is_worn("sar_shirt") and PlayerLook.is_default() and Inventory.count("sar_shirt") == 1, "taken off, it's back in your pack and you're as you were")


func test_slots_and_sources() -> void:
	_fresh()
	Inventory.add("sar_shirt")
	Inventory.add("tinfoil_crown")
	Inventory.add("lost_sunglasses")
	Gear.add("puffy_jacket")
	Finds.found["mono_trail_bandana"] = "1/0/1"
	check(Wardrobe.owned().size() == 5, "five wearables to choose from: %s" % [Wardrobe.owned()])
	Wardrobe.wear("sar_shirt")
	Wardrobe.wear("tinfoil_crown")
	Wardrobe.wear("lost_sunglasses")
	Wardrobe.wear("mono_trail_bandana")
	check(Wardrobe.worn.size() == 4, "a shirt, a crown, sunglasses and a bandana at once")
	Wardrobe.wear("puffy_jacket")
	check(Wardrobe.is_worn("puffy_jacket") and not Wardrobe.is_worn("sar_shirt"), "the puffy goes on over the shirt's place: one top at a time")
	var look := PlayerLook.look()
	check(look.top_style == "puffy" and look.hat == "crown" and look.has("shades") and look.bandana == "b3362b", "the look has the puffy, the crown, the shades and the bandana")
	check(ClimberStyle.current().top_style == "jacket" and ClimberStyle.current().hat_kind == "beanie", "the v2 climber draws them as kinds it knows")
	check(PlayerLook.climb_colors().hat_kind == "dome", "the climbing screen gives the crown a dome")
	var sheet := PlayerLook.sheet()
	check(sheet.get_width() == CharacterSheet.columns(sheet) * 32, "the dressed sheet keeps every column (%d)" % CharacterSheet.columns(sheet))


func test_comes_off() -> void:
	_fresh()
	Inventory.add("lost_sunglasses")
	Gear.add("puffy_jacket")
	Wardrobe.wear("lost_sunglasses")
	Wardrobe.wear("puffy_jacket")
	Inventory.remove("lost_sunglasses")
	check(not Wardrobe.settle("gear") and Wardrobe.is_worn("lost_sunglasses"), "gear changing doesn't touch what's from your pack")
	check(Wardrobe.settle("item") and not Wardrobe.is_worn("lost_sunglasses"), "traded away, the sunglasses come off")
	check(Wardrobe.is_worn("puffy_jacket"), "the puffy stays on")


func test_character_screen() -> void:
	_fresh()
	Inventory.add("sar_shirt")
	Wardrobe.wear("sar_shirt")
	Wardrobe.hidden = true
	check(str(PlayerLook.chosen_value("top")) != "e8b820" and _pixels_like(PlayerLook.sheet(), SAR_YELLOW) < 4, "the character screen shows the look under the shirt")
	Wardrobe.hidden = false
	check(_pixels_like(PlayerLook.sheet(), SAR_YELLOW) >= 24, "and closing it puts the shirt back")


func test_save_and_load() -> void:
	_fresh()
	PlayerLook.set_choice("top", 4) # Deep blue
	Inventory.add("sar_shirt")
	Wardrobe.wear("sar_shirt")
	SaveManager.save_game()
	_fresh()
	check(not Wardrobe.is_worn("sar_shirt"), "a new game wears nothing")
	SaveManager.load_game()
	check(Wardrobe.is_worn("sar_shirt"), "the shirt is still on after a load")
	check(PlayerLook.chosen("top") == 4 and str(PlayerLook.base_value("top")) == "235679", "the shirt color you chose is kept under it")
	Wardrobe.take_off("sar_shirt")
	check(str(PlayerLook.chosen_value("top")) == "235679", "and shows again when it comes off")


func test_old_save_gets_shirt() -> void:
	_fresh()
	QuestLog.completed.append(Rescues.JOIN_QUEST)
	SaveManager.save_game()
	var text := FileAccess.get_file_as_string(SaveManager.save_path)
	var data: Dictionary = JSON.parse_string(text)
	data.inventory.items.erase("sar_shirt")
	data.player.erase("worn")
	var file := FileAccess.open(SaveManager.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	_fresh()
	SaveManager.load_game()
	check(Inventory.count("sar_shirt") == 1 and Wardrobe.worn.is_empty(), "a volunteer's old save gets the shirt in the pack, not on")


func test_backpack() -> void:
	_fresh()
	Inventory.add("sar_shirt")
	var journal := Journal.new()
	add_child(journal)
	await get_tree().process_frame
	journal.open(Journal.Tab.BACKPACK)
	await get_tree().process_frame
	check(journal._slot_items.size() > 0 and journal._slot_items[0].get("wear", "") == "sar_shirt", "the Backpack shows the shirt first, under Clothes")
	journal._cursor = 0
	journal._refresh_cursor()
	check(journal._footer.text.contains("Wear"), "its hint says Wear: %s" % journal._footer.text)
	journal.wear_chosen()
	check(Wardrobe.is_worn("sar_shirt") and journal._slot_items[0].worn, "choosing it puts it on, marked on")
	check(journal._footer.text.contains("Take off") and journal._detail_name.text.contains("wearing"), "then it says Take off, and wearing it")
	journal.wear_chosen()
	check(not Wardrobe.is_worn("sar_shirt"), "and again takes it off")
	journal.close()
	journal.queue_free()


func test_prom() -> void:
	_fresh()
	var prom: Dictionary = {}
	for festival: Dictionary in Festivals.CAMP_FESTIVALS:
		if festival.id == "sunrise_prom":
			prom = festival
	Festivals._give(prom)
	check(Inventory.count("tinfoil_crown") == 1 and Wardrobe.is_worn("tinfoil_crown"), "Prom Royalty: the tinfoil crown goes on your head")
	check(PlayerLook.look().hat == "crown", "and you wear it")


func test_small_talk() -> void:
	_fresh()
	var mateo := QuestLog.get_character("mateo_reyes")
	var shirt_line: String = SmallTalk.LINES.mateo_reyes.wearing.sar_shirt
	var has := func() -> bool:
		for option: Array in SmallTalk.choices(mateo):
			if option[0] == shirt_line:
				return true
		return false
	check(not has.call(), "Mateo says nothing of a shirt you aren't wearing")
	Inventory.add("sar_shirt")
	Wardrobe.wear("sar_shirt")
	check(has.call(), "in the yellow shirt, Mateo notices")
