extends Node
## Headless test of the Sign Raid (SignRaid): Michael Kochakji's dare from
## the Glen Aulin crew. The quest comes after Camp Mail, in summer; the
## Vogelsang sign comes off its posts only at supper or after dark; the
## crews, the packers and the other camps notice; it hangs over the Glen
## Aulin dining tent; Kochakji pays out; a few days on Vogelsang takes it
## home. Also the real regions: bare posts at Vogelsang, the board at Glen
## Aulin, and saving.
## Run: godot --headless --path . res://tests/sign_raid_test.tscn
## Exit code is the number of failed checks.

const KOCHAKJI := "michael_kochakji"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://sign_raid_test_save.json"
	SaveManager.delete_save()
	test_definitions()
	test_offered()
	test_lift_times()
	test_crews()
	test_hang_and_reward()
	test_goes_home()
	test_save()
	await test_regions()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func new_game(season := GameClock.Season.SUMMER) -> void:
	NewGame.reset()
	GameClock.season = season
	# every camp's open (they open one by one, the last on Summer 14)
	GameClock.day = 16
	GameClock.minutes = 10 * 60
	for id in ["harding_summit", "kochakji_general_delivery", "kochakji_camp_mail"]:
		QuestLog.completed.append(id)


func _texts(lines: Array) -> String:
	return "\n".join(lines.map(func(l: Dictionary) -> String: return l.text))


func _talk(id: String) -> String:
	return _texts(QuestLog.talk_to(id, QuestLog.get_character(id).display_name))


func _at(hour: int, minute := 0) -> void:
	GameClock.minutes = hour * 60 + minute


func _start() -> void:
	new_game()
	_talk(KOCHAKJI)


func test_definitions() -> void:
	var quest := QuestLog.get_quest(SignRaid.QUEST)
	check(quest != null and quest.giver == KOCHAKJI and quest.offered_in == 6 and "kochakji_camp_mail" in quest.requires,
		"The Sign Raid is a summer-and-fall quest from Kochakji, after Camp Mail")
	check(quest != null and quest.steps.size() == 1 and quest.steps[0].ability == SignRaid.HUNG, "its one step is the sign hung at Glen Aulin")
	var item := ItemDB.get_item(SignRaid.ITEM)
	check(item != null and item.icon != null, "the sign is an item, with an icon")
	check(TradeValues.base(SignRaid.ITEM) == 0.0, "and nobody will trade for it")
	check(HighSierraCamps.marker(SignRaid.TO_CAMP, "dining_tent") != "", "Glen Aulin has a dining tent to hang it over")


func test_offered() -> void:
	new_game(GameClock.Season.WINTER)
	check(not QuestLog.active.has(SignRaid.QUEST) and _talk(KOCHAKJI).contains("shut till summer"), "not in winter")
	new_game()
	QuestLog.completed.erase("kochakji_camp_mail")
	check(QuestLog.available_from(KOCHAKJI) == null or QuestLog.available_from(KOCHAKJI).id != SignRaid.QUEST, "not before Camp Mail")
	new_game()
	var said := _talk(KOCHAKJI)
	check(QuestLog.active.has(SignRaid.QUEST) and said.contains("Sign Committee"), "Kochakji hands over the Glen Aulin crew's letter")


func test_lift_times() -> void:
	new_game()
	_at(12)
	check(not SignRaid.can_lift() and SignRaid.try_lift() == "", "no lifting signs before the quest")
	_talk(KOCHAKJI)
	check(SignRaid.can_lift(), "with the quest on, the sign can come off")
	var said := SignRaid.try_lift()
	check(said.contains("kitchen door") and Inventory.count(SignRaid.ITEM) == 0, "at noon the cook is watching")
	_at(15)
	check(SignRaid.try_lift().contains("kitchen door"), "and in the afternoon")
	_at(18, 30)
	said = SignRaid.try_lift()
	check(Inventory.count(SignRaid.ITEM) == 1 and SignRaid.state == SignRaid.State.CARRIED, "at supper it comes off")
	check(said.contains("Mind the splinters") and QuestLog.is_unlocked(SignRaid.LIFTED), "with Walt's note behind it")
	check(not SignRaid.can_lift() and SignRaid.try_lift() == "", "and it can't come off twice")
	for hour in [22, 23, 0, 3, 4]:
		_at(hour)
		check(SignRaid.crew_busy(), "the crew's asleep at %d" % hour)
	for hour in [5, 7, 10, 16, 20, 21]:
		_at(hour)
		check(not SignRaid.crew_busy(), "someone's about at %d" % hour)


func test_crews() -> void:
	_start()
	check(SignRaid.line_for("hsc_glen_aulin_cook").contains("last summer"), "Ben tells you what Vogelsang did")
	check(SignRaid.line_for("hsc_vogelsang_manager").contains("supper"), "Nell has no idea (she says)")
	check(SignRaid.line_for("hsc_may_lake_cook") == "", "May Lake isn't in on it")
	check(SignRaid.line_for("tuolumne_packer_lead") == "", "and Hank sees nothing yet")
	check(SignRaid.line_for("galen_clark") == "", "nor anyone else in the park")
	_at(23)
	SignRaid.try_lift()
	check(SignRaid.line_for("hsc_vogelsang_housekeeper").contains("waterfall"), "Maya suspects Glen Aulin")
	check(SignRaid.line_for("hsc_vogelsang_cook").contains("stove"), "Walt saw nothing, he says")
	check(SignRaid.line_for("hsc_may_lake_cook").contains("May Lake"), "May Lake's crew didn't see anything either")
	check(SignRaid.line_for("hsc_sunrise_manager").contains("Sunrise"), "nor Sunrise's")
	check(SignRaid.line_for("tuolumne_packer_lead").contains("eggs"), "Hank never saw you")
	check(SignRaid.line_for("tuolumne_packer").contains("mule"), "June won't put it on a mule")
	var first := SignRaid.crew_line("hsc_vogelsang_manager")
	check(first != "" and SignRaid.crew_line("hsc_vogelsang_manager") == "", "a crew member brings it up once a day")
	GameClock.start_new_day()
	check(SignRaid.crew_line("hsc_vogelsang_manager") != "", "and again the next day")


func test_hang_and_reward() -> void:
	_start()
	_at(19)
	SignRaid.try_lift()
	check(not SignRaid.try_hang(false), "not hung away from the dining tent")
	check(SignRaid.try_hang(true), "hung over the Glen Aulin dining tent")
	check(Inventory.count(SignRaid.ITEM) == 0 and QuestLog.is_unlocked(SignRaid.HUNG) and SignRaid.state == SignRaid.State.HUNG, "it's out of your pack and up")
	check(SignRaid.line_for("hsc_glen_aulin_cook").contains("Supper tastes better"), "Ben's delighted")
	check(SignRaid.line_for("hsc_vogelsang_manager").contains("Revenge"), "Nell plans her revenge")
	check(SignRaid.line_for("hsc_may_lake_cook") == "", "the other camps keep out of it")
	check(QuestLog.marker_for(KOCHAKJI) == "?", "Kochakji wants to hear")
	var said := _talk(KOCHAKJI)
	check(QuestLog.is_completed(SignRaid.QUEST) and said.contains("HA"), "and the quest is done")
	check(Camp.has("homestead_sign"), "with a homestead sign for your cabin")


func test_goes_home() -> void:
	_start()
	_at(19)
	SignRaid.try_lift()
	SignRaid.try_hang(true)
	for i in SignRaid.HOME_AFTER - 1:
		GameClock.start_new_day()
	check(SignRaid.state == SignRaid.State.HUNG, "it hangs a few days")
	GameClock.start_new_day()
	check(SignRaid.state == SignRaid.State.RETURNED, "then Vogelsang takes it home")
	check(SignRaid.line_for("hsc_glen_aulin_cook").contains("Nice try"), "leaving Glen Aulin a note")
	check(SignRaid.line_for("hsc_vogelsang_manager").contains("back on its posts"), "and Nell is satisfied")
	for i in SignRaid.TALK_AFTER:
		GameClock.start_new_day()
	check(SignRaid.line_for("hsc_glen_aulin_cook") == "", "a week on, the crews have moved on")
	# hung at the end of the season: it goes home when the camps close
	_start()
	GameClock.season = GameClock.Season.FALL
	GameClock.day = HighSierraCamps.FALL_DAYS_OPEN
	_at(23)
	SignRaid.try_lift()
	SignRaid.try_hang(true)
	GameClock.start_new_day()
	check(SignRaid.state == SignRaid.State.RETURNED, "if the camps close, it goes home with the crew")


func test_save() -> void:
	_start()
	_at(19)
	SignRaid.try_lift()
	SignRaid.try_hang(true)
	var day := SignRaid.hung_day
	var data := SignRaid.save_data()
	SignRaid.start_new_game()
	check(SignRaid.state == SignRaid.State.HOME, "a new game puts the sign home")
	SignRaid.load_data(data)
	check(SignRaid.state == SignRaid.State.HUNG and SignRaid.hung_day == day, "saving keeps where the sign is")
	SignRaid.load_data({})
	check(SignRaid.state == SignRaid.State.HOME, "an old save has it home")


func _fake_world() -> Node:
	var world_script := GDScript.new()
	world_script.source_code = "extends Node\nvar region: Node\nvar player: Node2D\n"
	world_script.reload()
	var world := Node.new()
	world.set_script(world_script)
	add_child(world)
	world.player = Node2D.new()
	world.add_child(world.player)
	SignRaid.world_override = world
	return world


func test_regions() -> void:
	_start()
	var world := _fake_world()
	var vog: Region = (load("res://scenes/regions/vogelsang.tscn") as PackedScene).instantiate()
	add_child(vog)
	world.region = vog
	await get_tree().create_timer(0.5).timeout
	var sign := vog.entities.get_node(SignRaid.SIGN_NODE.vogelsang) as InfoSign
	var sprite := sign.get_node("Sprite") as Sprite2D
	var full := sprite.texture
	check(sign.get_prompt().begins_with("Lift"), "at Vogelsang the sign offers to come off")
	_at(12)
	sign.interact(null)
	check(Inventory.count(SignRaid.ITEM) == 0, "pressing it at noon doesn't take it")
	_at(23)
	sign.interact(null)
	check(Inventory.count(SignRaid.ITEM) == 1, "pressing it at night does")
	check(sprite.texture == SignRaid.POSTS_TEXTURE and sign.get_prompt().begins_with("Read"), "and leaves two bare posts")
	vog.queue_free()
	await get_tree().process_frame

	var glen: Region = (load("res://scenes/regions/glen_aulin.tscn") as PackedScene).instantiate()
	add_child(glen)
	world.region = glen
	var tent := glen.get_spawn(HighSierraCamps.marker(SignRaid.TO_CAMP, "dining_tent"))
	world.player.global_position = tent.global_position + Vector2(600, 0)
	await get_tree().create_timer(0.5).timeout
	check(SignRaid.state == SignRaid.State.CARRIED, "walking into Glen Aulin isn't hanging it")
	world.player.global_position = tent.global_position + Vector2(40, 30)
	await get_tree().create_timer(0.5).timeout
	check(SignRaid.state == SignRaid.State.HUNG, "walking up to the dining tent hangs it")
	var board := glen.entities.get_node_or_null("RaidBoard") as Sprite2D
	check(board != null and board.texture == SignRaid.BOARD_TEXTURE, "and there it is, over the dining tent")
	glen.queue_free()
	await get_tree().process_frame

	vog = (load("res://scenes/regions/vogelsang.tscn") as PackedScene).instantiate()
	add_child(vog)
	world.region = vog
	await get_tree().create_timer(0.5).timeout
	sign = vog.entities.get_node(SignRaid.SIGN_NODE.vogelsang) as InfoSign
	check((sign.get_node("Sprite") as Sprite2D).texture == SignRaid.POSTS_TEXTURE, "Vogelsang's posts stay bare while it hangs")
	SignRaid.go_home()
	await get_tree().create_timer(0.5).timeout
	check((sign.get_node("Sprite") as Sprite2D).texture == full, "and the sign's back on its posts when it goes home")
	check(not sign.read_instead.is_valid() and sign.get_prompt().begins_with("Read"), "where it reads as usual")
	SignRaid.world_override = null
	vog.queue_free()
	world.queue_free()
	await get_tree().process_frame
