extends Node2D
## A sheet of the v2 climber (scripts/climb/v2/art) for judging the art: every
## body position in ClimberPoses, or one position in many looks. Needs a
## window (not --headless). Environment:
##   SHEET      poses (default) | looks | ice (the poses on a glacier) | closet
##              (what only the Wardrobe has) | heads (the head turning)
##   SHOT_OUT   the PNG (default user://climber_v2_sheet.png)
## Run: SHEET=looks godot --path . res://tools/shots/climber_v2_sheet.tscn

const COLS := 7
## The wearables on the closet sheet, one or more to a figure.
const CLOSET := ["climbing_helmet", "pom_toboggan puffy_jacket", "trapper_hat wool_scarf", "tassel_cap flannel_shirt",
	"summer_bandana sport_harness", "bucket_hat rain_shell", "tinfoil_crown prom_dress", "wool_beanie sar_shirt trail_crew_patch",
	"curry_cap purple_velcros", "straw_sun_hat mono_trail_bandana", "high_trip_hat big_wall_harness", "nordic_toboggan green_slippers",
	"lightning_headband golden_slippers", "jmt_sun_cap glacier_glasses"]
const CELL := Vector2(960.0 / COLS, 270)


func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color("7d786c")
	back.size = Vector2(960, 540)
	add_child(back)
	var sheet := OS.get_environment("SHEET") if OS.get_environment("SHEET") != "" else "poses"
	var names: Array = ClimberPoses.names()
	var count := mini(names.size(), COLS * 2)
	var looks := sheet == "looks"
	if looks or sheet in ["closet", "heads"]:
		count = COLS * 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in count:
		var pose_name: String = "rest on jugs" if sheet in ["closet", "heads"] else "flag" if looks and i % 2 == 1 else ("rest on jugs" if looks else names[i])
		var session := ClimberPoses.session_for([pose_name])
		session.pose = ClimberPoses.pose(pose_name, Vector2(1.5, 2.0))
		session.effort.pump = ClimberPoses.pump(pose_name)
		if pose_name == "clipping":
			session.rope.slack_m = 1.4
		var art: ClimberArt = load("res://scripts/climb/v2/art/climber.gd").new()
		if sheet == "ice":
			session.wall.style = &"ice"
			for h in session.wall.holds:
				h.tags.append("axe")
		if sheet == "closet":
			_dress(CLOSET[i])
			art.painter.style = ClimberStyle.make()
			art.style_locked = true
		if sheet == "heads":
			PlayerLook.set_choice("beard", i % 5 if i >= COLS else 0)
			PlayerLook.set_choice("glasses", int(i % 3 == 2))
			PlayerLook.set_choice("hat", 6 if i % 2 else i % 6)
			PlayerLook.set_choice("hair_style", i % 6)
			art.painter.style = ClimberStyle.make()
			art.style_locked = true
			art.set_meta("yaw", (i % COLS) / float(COLS - 1) * (1.0 if i < COLS else -1.0))
		if looks:
			if i > 0:
				PlayerLook.randomize_look(rng)
			art.painter.style = ClimberStyle.make()
			art.style_locked = true
		art.bind(session)
		var col := i % COLS
		var row := i / COLS
		var hip_local := ClimberView.px(session.pose.hip)
		art.position = Vector2(CELL.x * (col + 0.5), CELL.y * row + 150) - hip_local
		add_child(art)
		var label := Label.new()
		label.text = PlayerLook.chosen_name("top_style") + ", " + PlayerLook.chosen_name("hat") if looks else CLOSET[i] if sheet == "closet" else pose_name
		label.position = Vector2(CELL.x * col + 4, CELL.y * row + 250)
		label.add_theme_font_size_override("font_size", 10)
		label.add_theme_color_override("font_color", Color("f2e6c8"))
		add_child(label)
	PlayerLook.reset()
	for i in 50:
		await get_tree().process_frame
	for art in get_children():
		if art.has_meta("yaw"):
			art.set_process(false)
			art.rig.head_yaw = art.get_meta("yaw")
			art._canvas.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var path := OS.get_environment("SHOT_OUT") if OS.get_environment("SHOT_OUT") != "" else "user://climber_v2_sheet.png"
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
	get_tree().quit()


## Puts on [param ids] (space separated), whether or not you own them.
func _dress(ids: String) -> void:
	Wardrobe.worn.clear()
	for id in ids.split(" "):
		Wardrobe.worn[Wardrobe.WEARABLES[id].slot] = id
	PlayerLook.version += 1
