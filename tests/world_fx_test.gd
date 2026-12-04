extends Node
## Headless test of the small moving details in the world: smoke on every
## fire and chimney (Hearths, AmbientFx), bits falling from the trees
## (CanopyFall), the wind leaning smoke (Wind.gust_at), people brushing past
## plants (Rustle), grass flattened underfoot (Footprints.trample) and step
## dust (Footfall).
## Run: godot --headless --path . res://tests/world_fx_test.tscn
## Exit code is the number of failed checks. Uses its own save.

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.save_path = "user://world_fx_test_save.json"
	SaveManager.delete_save()
	GameClock.year = 1
	test_tables()
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	await test_hearths()
	await test_canopy()
	await test_dust()
	world.queue_free()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _set_day(season: int, day: int, hour: float) -> void:
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = int(hour * 60.0)


func _fx_in(node: Node) -> Array:
	return node.find_children("*", "CPUParticles2D", true, false).filter(func(n: Node) -> bool: return n is AmbientFx)


func test_tables() -> void:
	var table := Hearths.chimneys()
	check(table.size() >= 40, "the chimney table lists the buildings' stovepipes (%d)" % table.size())
	var missing := 0
	for path: String in table:
		if not ResourceLoader.exists(path):
			missing += 1
	check(missing == 0, "every chimney's art exists (%d missing)" % missing)
	check(Hearths.is_fire_art("camp4_fire_ring.png") and not Hearths.is_fire_art("camp4_fire_ring_cold.png"), "a cold ring is no fire")
	var g := Wind.gust_at(Vector2(100, 200))
	check(g >= 0.0 and g <= 1.0, "a gust is between lull and crest")


func test_hearths() -> void:
	_set_day(GameClock.Season.SUMMER, 16, 21)
	await world.go_to_region("glen_aulin", "arrival")
	for i in 3:
		await get_tree().process_frame
	var fx := _fx_in(world.region)
	var chimneys := fx.filter(func(f: AmbientFx) -> bool: return f.name == "Hearth_smoke")
	check(chimneys.size() >= 8, "Glen Aulin's tent cabins and dining hall get chimney smoke (%d)" % chimneys.size())
	var ring: Node = world.region.find_child("BeachFireRing", true, false)
	var ring_fx := _fx_in(ring) if ring else []
	var campfire := ring_fx.filter(func(f: AmbientFx) -> bool: return f.effect == "campfire")
	check(campfire.size() == 1, "the camp's fire ring gets campfire smoke")
	check(world.region.get_node_or_null("BeachFireSmoke") == null, "the old all-day chimney smoke by the ring is gone")
	if campfire.size() == 1:
		var smoke: AmbientFx = campfire[0]
		check(smoke.fire != null, "the smoke burns with the camp's fire")
		smoke._check()
		check(smoke.emitting == smoke.fire.is_lit(), "it smokes while the fire is lit")
		GameClock.minutes = 12 * 60
		smoke._check()
		check(not smoke.emitting, "and not at noon, with the fire out")
	# a row of tents isn't all lit on the same day
	var on := 0
	for c: AmbientFx in chimneys:
		GameClock.minutes = 7 * 60
		c._check()
		if c.emitting:
			on += 1
	check(on > 0 and on < chimneys.size(), "some chimneys smoke on a cold morning, not all (%d of %d)" % [on, chimneys.size()])
	# a second visit adds nothing more
	check(Hearths.attach(world.region) == 0, "attaching again adds nothing")
	# sparks glow
	var sparks := ring_fx.filter(func(f: AmbientFx) -> bool: return f.effect == "sparks")
	check(sparks.size() >= 1 and sparks[0].material is CanvasItemMaterial and (sparks[0].material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "sparks glow against the night")


func test_canopy() -> void:
	var fall := world.get_node_or_null("CanopyFall") as CanopyFall
	check(fall != null, "World has falling needles and leaves")
	if fall == null:
		return
	_set_day(GameClock.Season.FALL, 3, 11)
	await world.go_to_region("glen_aulin", "arrival")
	for i in 3:
		await get_tree().process_frame
	check(fall.tree_count() > 0, "Glen Aulin's trees can drop things (%d)" % fall.tree_count())
	var was := Wind.enabled
	Wind.enabled = true
	for i in 40:
		fall._drop(fall._view_centre())
	check(fall.bit_count() > 0 and fall.bit_count() <= CanopyFall.MAX_BITS, "needles drop near the view, a few at a time (%d)" % fall.bit_count())
	for i in 400:
		fall._wait = 1000.0
		fall._process(0.1)
	check(fall.bit_count() == 0, "they land, lie a moment and are gone")
	Wind.enabled = false
	fall._process(0.1)
	check(fall.bit_count() == 0 and not fall.visible, "still air drops nothing")
	Wind.enabled = was


func test_dust() -> void:
	_set_day(GameClock.Season.SUMMER, 5, 11)
	var feet: Footfall = null
	for child in world.player.get_children():
		if child is Footfall:
			feet = child
	check(feet != null, "the player has footfalls")
	if feet == null:
		return
	feet._puffs.clear()
	feet.land(1.0)
	var landed: bool = feet._puffs.size() == 1 and feet._puffs[0][2] == 5
	check(landed or feet._ground_color(feet.surface_at(world.player.global_position)).a == 0.0, "a landing throws a ring of dust")
	var tracks := world.get_node_or_null("Footprints") as Footprints
	check(tracks != null and tracks.has_method("trample"), "grass can be flattened underfoot")
	var rustle: Node = null
	for child in world.get_children():
		if child is Rustle:
			rustle = child
	check(rustle != null and rustle.has_method("_brush_others"), "others brush past plants too")
