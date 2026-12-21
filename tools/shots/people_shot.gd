extends Node
## Screenshots of people (the player and a crowd of the cast) standing on the
## grass of Leidig Meadow at midday, facing different ways, for comparing how
## people's sprites look before and after a change to FigurePainter or
## PersonPass. Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/people_shot.tscn
## PEOPLE_DIR=<dir with assets/sprites/npcs/... in it, e.g. from git archive> lays its
## sheets over the game's for this run only.
## Writes people_crowd.png (the whole view) and people_crowd_zoom.png (the
## crowd, cropped and doubled).

const CAST := [
	["data/characters/staff/hsc_may_lake_cook.tres", Vector2(-96, -40), Vector2i.DOWN],
	["data/characters/royal_robbins.tres", Vector2(-56, -44), Vector2i.RIGHT],
	["data/characters/visitors/chongo.tres", Vector2(-16, -48), Vector2i.DOWN],
	["data/characters/clare_hodges.tres", Vector2(24, -44), Vector2i.LEFT],
	["data/characters/john_muir.tres", Vector2(64, -40), Vector2i.DOWN],
	["data/characters/maggie_howard.tres", Vector2(104, -36), Vector2i.DOWN],
	["data/characters/galen_clark.tres", Vector2(-112, 20), Vector2i.RIGHT],
	["data/characters/staff/wren_alvarez.tres", Vector2(-72, 24), Vector2i.DOWN],
	["data/characters/lucy_telles.tres", Vector2(40, 24), Vector2i.DOWN],
	["data/characters/beverly_johnson.tres", Vector2(80, 20), Vector2i.UP],
	["data/characters/ansel_adams.tres", Vector2(120, 24), Vector2i.LEFT],
]


## Acted poses for some of the crowd (by index into CAST).
const ACTING := {0: CharacterSheet.Col.STIR_A, 2: CharacterSheet.Col.SIT, 4: CharacterSheet.Col.WAVE_A,
	6: CharacterSheet.Col.STEP_A, 7: CharacterSheet.Col.COIL_A, 10: CharacterSheet.Col.STEP_B}

var _held: Array = []


## Lays each sheet in PEOPLE_DIR over the one the game loads.
func _swap_sheets() -> void:
	var dir := OS.get_environment("PEOPLE_DIR")
	if dir == "":
		return
	for sub: String in ["assets/sprites", "assets/sprites/npcs"]:
		for f in DirAccess.get_files_at(dir.path_join(sub)):
			var old := load("res://%s/%s" % [sub, f]) as Texture2D
			var fresh := ImageTexture.create_from_image(Image.load_from_file(dir.path_join(sub).path_join(f)))
			RenderingServer.texture_replace(old.get_rid(), fresh.get_rid())
			_held.append(old)


func _ready() -> void:
	_swap_sheets()
	SaveManager.save_path = "user://people_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	await world.go_to_region("yosemite_village", "degnans_bakery")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 12 * 60
	GameClock.paused = true
	GameClock.time_changed.emit(12, 0)
	var player: Player = world.player
	var at := player.global_position + Vector2(0, 120)
	# send the people already here home, so only the crowd shows
	for node in world.region.find_children("*", "NPC", true, false):
		(node as Node2D).visible = false
	player.global_position = at
	player.facing = Vector2i.DOWN
	var crowd: Array[NPC] = []
	for entry: Array in CAST:
		var npc := NPC.new()
		npc.character = load("res://" + entry[0])
		npc.stands_still = true
		world.region.add_child(npc)
		crowd.append(npc)
	await get_tree().process_frame
	for i in crowd.size():
		var npc := crowd[i]
		npc.global_position = at + CAST[i][1]
		npc._home = npc.global_position
		npc.facing = CAST[i][2]
		npc.set_process(false)
		npc.set_physics_process(false)
		npc._show_frame()
		if ACTING.has(i):
			npc._sprite.frame = CharacterSheet.frame(npc._sprite.texture, CAST[i][2], ACTING[i])
	world._camera().reset_smoothing()
	for layer in world.find_children("*", "CanvasLayer", true, false):
		if (layer as CanvasLayer).layer > 0 and layer.name != "ColorGrade":
			(layer as CanvasLayer).visible = false
	for i in 30:
		await get_tree().process_frame
	var shot := get_viewport().get_texture().get_image()
	shot.save_png("%s/people_crowd.png" % dir)
	var xf := get_viewport().get_canvas_transform()
	var scale := float(shot.get_width()) / get_viewport().get_visible_rect().size.x
	var centre := (xf * at) * scale
	var size := Vector2(300, 140) * scale
	var crop := shot.get_region(Rect2i(Vector2i(centre - Vector2(size.x / 2, size.y * 0.62)), Vector2i(size)))
	crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_NEAREST)
	crop.save_png("%s/people_crowd_zoom.png" % dir)
	get_tree().quit()
