extends Node
## Pictures of the clothes you can wear (Wardrobe): a lineup of your figure
## (front, side, back) and portrait in each outfit, the Backpack's Clothes
## with the yellow SAR shirt on, and you wearing it at Camp 4's rescue site.
## Uses its own save. Needs a window (not --headless) for the last two.
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_SCALE  integer upscale of the screenshots (default 2)
## Run: SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/wardrobe_shot.tscn

## Each outfit: its caption and what's worn.
const OUTFITS := [
	["As you chose", []],
	["SAR shirt", ["sar_shirt"]],
	["Puffy", ["puffy_jacket", "tinfoil_crown"]],
	["Prom", ["prom_dress", "tinfoil_crown", "paper_corsage"]],
	["Trail", ["sar_shirt", "lost_sunglasses", "mono_trail_bandana"]],
	["Badge, patch", ["happy_isles_ranger_badge"]],
	["Patch", ["space_camp_patch"]],
	["Winter", ["pom_toboggan", "wool_scarf", "flannel_shirt"]],
	["Nordic", ["nordic_toboggan", "rain_shell"]],
	["Ski school", ["ski_sweater", "nics_aviators", "ski_school_pin"]],
	["Trapper", ["trapper_hat", "puffy_jacket"]],
	["Summer", ["tassel_cap", "binoculars"]],
	["Bandana", ["summer_bandana", "green_slippers"]],
	["Sun hat", ["straw_sun_hat", "sport_harness"]],
	["Wall", ["climbing_helmet", "big_wall_harness", "purple_velcros"]],
	["Swami", ["lightning_headband", "swami_belt", "blue_lace_ups"]],
	["Alpine", ["wool_beanie", "glacier_glasses", "alpine_harness"]],
	["Angler", ["bucket_hat"]],
	["Caps", ["curry_cap"]],
	["JMT", ["jmt_sun_cap", "high_trip_hat"]],
	["Shiny", ["golden_tassel_cap", "golden_slippers"]],
]
const ZOOM := 4
const CELL := Vector2i(32 * 3 + 80 + 24, 96)


func _ready() -> void:
	SaveManager.save_path = "user://wardrobe_shot_save.json"
	SaveManager.delete_save()
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var scale := int(OS.get_environment("SHOT_SCALE")) if OS.get_environment("SHOT_SCALE") != "" else 2
	NewGame.reset()
	PlayerLook.reset()
	_own_everything()
	_lineup(dir)
	await _in_world(dir, scale)
	SaveManager.delete_save()
	get_tree().quit()


func _own_everything() -> void:
	for id: String in Wardrobe.WEARABLES:
		match str(Wardrobe.WEARABLES[id].from):
			"item":
				Inventory.items[id] = 1
			"gear":
				Gear.owned[id] = 1
			"keepsake":
				Finds.found[id] = "1/0/1"


func _dress(ids: Array) -> void:
	Wardrobe.worn.clear()
	for id: String in ids:
		Wardrobe.wear(id)
	PlayerLook.version += 1


## Each outfit side by side: figure facing you, to the side and away, then
## the portrait, all at ZOOM.
func _lineup(dir: String) -> void:
	var out := Image.create_empty(CELL.x * ZOOM, CELL.y * OUTFITS.size() * ZOOM / 2 + 8, false, Image.FORMAT_RGBA8)
	out.fill(Color("efe6d2"))
	for i in OUTFITS.size():
		_dress(OUTFITS[i][1])
		var sheet := PlayerLook.sheet().get_image()
		var cell := Image.create_empty(CELL.x, CELL.y / 2, false, Image.FORMAT_RGBA8)
		cell.fill(Color(0, 0, 0, 0))
		for k in 3:
			var row: int = [0, 2, 1][k]
			cell.blend_rect(sheet, Rect2i(0, row * 48, 32, 48), Vector2i(k * 32, 0))
		var face: AtlasTexture = PlayerLook.face("happy")
		var portrait := face.atlas.get_image().get_region(face.region)
		portrait.resize(40, 40, Image.INTERPOLATE_NEAREST)
		cell.blend_rect(portrait, Rect2i(Vector2i.ZERO, portrait.get_size()), Vector2i(32 * 3 + 8, 4))
		cell.resize(cell.get_width() * ZOOM, cell.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
		out.blend_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(0, i * cell.get_height()))
	out.save_png("%s/wardrobe_lineup.png" % dir)
	print("wardrobe_lineup.png: ", ", ".join(OUTFITS.map(func(o: Array) -> String: return o[0])))
	_dress([])


func _snap(dir: String, scale: int, shot_name: String) -> void:
	for i in 12:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if scale > 1:
		image.resize(image.get_width() * scale, image.get_height() * scale, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/wardrobe_%s.png" % [dir, shot_name])


func _in_world(dir: String, scale: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	NewGame.reset()
	PlayerLook.reset()
	_own_everything()
	GameClock.minutes = 11 * 60
	GameClock.season = GameClock.Season.SUMMER
	GameClock.paused = true
	QuestLog.completed.append_array(["clark_register", "shop_guidebook", "shop_outfit", "partner_apron", "leonard_belay", Rescues.JOIN_QUEST])
	await world.go_to_region("yosemite_village", "sar_site")
	for i in 20:
		await get_tree().process_frame
	var journal := get_tree().get_first_node_in_group("journal")
	journal.open(journal.Tab.BACKPACK)
	journal._cursor = 0
	journal._refresh_cursor()
	await _snap(dir, scale, "backpack_before")
	journal.wear_chosen()
	await _snap(dir, scale, "backpack_worn")
	journal.close()
	var player: Player = world.player
	# out on the open ground in front of the shirts' line, clear of signs
	player.global_position += Vector2(-40, 70)
	player.facing = Vector2i.DOWN
	get_tree().call_group("hud", "hide")
	for node: Node in get_tree().get_nodes_in_group("first_day"):
		node.set("visible", false)
	await _snap(dir, scale, "sar_site")
