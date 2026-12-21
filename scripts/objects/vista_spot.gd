class_name VistaSpot
extends Node2D
## A vista (Vistas): where you stop and take in the view. It looks like what
## really stands at the spot: a stretch of railing ("railing"), a survey
## benchmark set in a granite knob with a little cairn ("benchmark"), or the
## foot of a fire lookout's stairs with its sign ("lookout"). Until you've
## taken in the view it catches the light now and then (Glint).
##
## Interact: the panorama (VistaView) sweeps across what you can see and
## names it; the areas below go on the area map and the landmarks in the
## log; then the peak-finder asks which one the arrow is on.

const INK := Color("2a1b14")
const WOOD := Color("7a5636")
const WOOD_LIT := Color("a87a4e")
const WOOD_DK := Color("4f3622")
const IRON := Color("3d3f44")
const IRON_LIT := Color("6b6f78")
const GRANITE := Color("a9a39a")
const GRANITE_LIT := Color("cfc9bd")
const GRANITE_DK := Color("7b766e")
const BRONZE := Color("b0823e")
const BRONZE_LIT := Color("e0b468")

## Its id in data/park/vistas.json.
var vista_id := ""

var _hitbox: Area2D
var _glint: Glint
var _busy := false


func _ready() -> void:
	add_to_group("vista_spot")
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(88, 48)
	shape.shape = rect
	shape.position = Vector2(0, -18)
	_hitbox.add_child(shape)
	add_child(_hitbox)
	_refresh_glint()
	Vistas.changed.connect(_refresh_glint)


func _refresh_glint() -> void:
	var want := not Vistas.is_surveyed(vista_id) and not Settings.low()
	if want and _glint == null:
		_glint = Glint.new()
		_glint.position = Vector2(20, -40)
		add_child(_glint)
	elif not want and _glint:
		_glint.queue_free()
		_glint = null


func stand() -> String:
	return str(Vistas.get_vista(vista_id).get("stand", "railing"))


func get_prompt() -> String:
	return "Take in the view: %s" % Vistas.get_vista(vista_id).get("title", "View")


func interact(player: Player) -> void:
	if _busy or not is_inside_tree():
		return
	_busy = true
	player.can_act = false
	var was_paused := GameClock.paused
	GameClock.paused = true
	var vista := Vistas.get_vista(vista_id)
	var view := VistaView.new()
	view.setup_vista(vista)
	get_tree().root.add_child(view)
	Sound.play("story_sting", -8.0, 0.0)
	await view.swept
	var result := Vistas.survey(vista_id)
	if is_instance_valid(view) and not view._closing and not Vistas.is_named(vista_id):
		await _peak_finder(player, view)
	if is_instance_valid(view) and view.is_inside_tree():
		await view.finished
	GameClock.paused = was_paused
	if is_instance_valid(player):
		player.can_act = true
	_tell(result)
	_busy = false


## Which one is that? The arrow swings to a landmark and three names are
## offered. Right earns the vista's stamp; wrong says which it was (and
## you can try again another time).
func _peak_finder(player: Player, view: VistaView) -> void:
	var quiz := Vistas.quiz(vista_id)
	if quiz.is_empty():
		return
	var vista := Vistas.get_vista(vista_id)
	view.holding = true
	view.point_at(str(vista.get("quiz_target", "")))
	var names: Array[String] = []
	for id: String in quiz.options:
		names.append(str(Landmarks.get_landmark(id).get("name", id.capitalize())))
	var box := DialogueBox.open(player)
	var picked := await box.choose("Peak-finder: which one is under the arrow?", names)
	var answer_name := str(Landmarks.get_landmark(quiz.answer).get("name", quiz.answer))
	if picked >= 0 and Vistas.answer(vista_id, quiz.options[picked]):
		Sound.play("item_get", -2.0, 0.0)
		await box.say([{"text": "That's %s. You mark it on your sketch of the skyline." % answer_name}])
	elif picked >= 0:
		await box.say([{"text": "Not quite: that's %s. Next time you're up here, you'll know it." % answer_name}])
	box.close()
	if is_instance_valid(view):
		view.point_at("")
		view.holding = false


## What the view gave, on the HUD: areas on the map, landmarks in the log,
## and the glint below (the cache's line, in the Logbook too).
func _tell(result: Dictionary) -> void:
	if not result.get("first", false):
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null:
		return
	var parts := PackedStringArray()
	var landmarks: Array = result.get("landmarks", [])
	if not landmarks.is_empty():
		parts.append("%d landmark%s in your log" % [landmarks.size(), "" if landmarks.size() == 1 else "s"])
	if int(result.get("places", 0)) > 0:
		parts.append("the places below on your area map")
	var cache := ""
	for find: Dictionary in Finds.all():
		if Finds.is_cache(find) and str(find.vista) == vista_id and not Finds.is_found(find.id):
			cache = str(find.rumor)
	var text := ("Seen from here: %s." % " and ".join(parts)) if not parts.is_empty() else ""
	if cache != "":
		text += ("\n\n" if text != "" else "") + cache
	if text != "" and hud.has_method("show_info"):
		hud.show_info(str(Vistas.get_vista(vista_id).get("title", "")), text)


func _draw() -> void:
	match stand():
		"benchmark":
			_draw_benchmark()
		"lookout":
			_draw_lookout()
		_:
			_draw_railing()


func _box(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)


## A block with a 1 px ink edge and its corners knocked off.
func _inked(x: float, y: float, w: float, h: float, c: Color) -> void:
	_box(x + 1, y - 1, w - 2, h + 2, INK)
	_box(x - 1, y + 1, w + 2, h - 2, INK)
	_box(x, y, w, h, c)


## A knob of granite or a cairn's stone: lit on top, shaded below, flecked.
func _stone(x: float, y: float, w: float, h: float, salt: int) -> void:
	_inked(x, y, w, h, GRANITE)
	_box(x + 1, y, w - 4, 1, GRANITE_LIT)
	_box(x, y + 1, w * 0.5, 1, GRANITE_LIT)
	_box(x + 1, y + h - 2, w - 2, 1, GRANITE_DK)
	_box(x + 2, y + h - 1, w - 3, 1, GRANITE_DK.darkened(0.2))
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	for i in int(w * h / 14.0):
		var at := Vector2(x + rng.randi_range(1, int(w) - 2), y + rng.randi_range(2, maxi(2, int(h) - 3)))
		draw_rect(Rect2(at, Vector2.ONE), GRANITE_DK if i % 3 else GRANITE_LIT)


## A stretch of wooden railing on iron posts, with a brass plaque.
func _draw_railing() -> void:
	_box(-46, -2, 92, 3, Color(0, 0, 0, 0.14))
	_box(-48, 1, 96, 2, Color(0, 0, 0, 0.14))
	for x in [-44, 0, 40]:
		_box(x - 1, -35, 6, 36, INK)
		_box(x, -34, 4, 34, IRON)
		_box(x, -34, 1, 34, IRON_LIT)
		_box(x - 2, -2, 8, 3, INK)
		_box(x - 1, -2, 6, 1, IRON_LIT)
	# the two rails, the top one with its grain and bolt heads
	_inked(-48, -39, 96, 6, WOOD)
	_box(-47, -39, 94, 1, WOOD_LIT)
	_box(-47, -35, 94, 2, WOOD_DK)
	_inked(-46, -22, 92, 3, WOOD_DK)
	_box(-45, -22, 90, 1, WOOD)
	for i in 9:
		_box(-42 + i * 10 + (i * 3) % 5, -37 + i % 2, 4, 1, WOOD_DK)
		_box(-38 + i * 10, -38 + (i * 2) % 3, 2, 1, WOOD_LIT)
	for x in [-43, 1, 41]:
		_box(x, -37, 2, 2, IRON)
		_box(x, -37, 1, 1, IRON_LIT)
	# the plaque, on the middle post
	_inked(-9, -30, 22, 13, BRONZE)
	_box(-9, -30, 22, 1, BRONZE_LIT)
	_box(-9, -30, 1, 12, BRONZE_LIT)
	_box(-8, -18, 21, 1, BRONZE.darkened(0.3))
	for row in [[-6, 12], [-6, 15], [-4, 9]].size():
		var y := -27 + row * 3
		_box(-6, y, 7 - row, 1, WOOD_DK)
		_box(3 - row, y, 7, 1, WOOD_DK)


## A bronze survey disk set in a knob of granite, and a little cairn.
func _draw_benchmark() -> void:
	_box(-30, -2, 62, 3, Color(0, 0, 0, 0.14))
	_box(-32, 1, 66, 2, Color(0, 0, 0, 0.14))
	_stone(-27, -15, 50, 15, 3)
	_box(-21, -17, 36, 2, GRANITE_LIT)
	_box(-20, -18, 34, 1, INK)
	# the disk, stamped with its cross
	_inked(-9, -15, 12, 7, BRONZE)
	_box(-8, -15, 9, 1, BRONZE_LIT)
	_box(-9, -14, 1, 4, BRONZE_LIT)
	_box(-6, -12, 6, 1, WOOD_DK)
	_box(-4, -14, 1, 5, WOOD_DK)
	# the cairn
	_stone(14, -23, 17, 8, 5)
	_stone(16, -31, 13, 7, 7)
	_stone(18, -38, 9, 6, 11)


## The foot of a fire lookout's stairs: a signpost with the lookout's name
## board and a pair of field glasses burned into it.
func _draw_lookout() -> void:
	_box(-26, -2, 52, 3, Color(0, 0, 0, 0.14))
	_box(-28, 1, 56, 2, Color(0, 0, 0, 0.14))
	_box(-4, -52, 8, 53, INK)
	_box(-3, -51, 6, 51, WOOD)
	_box(-3, -51, 1, 51, WOOD_LIT)
	_box(2, -51, 1, 51, WOOD_DK)
	for y in [-32, -22, -11]:
		_box(-1, y, 1, 6, WOOD_DK)
	_inked(-27, -59, 54, 22, WOOD_LIT)
	_box(-26, -59, 52, 1, WOOD_LIT.lightened(0.25))
	_box(-27, -41, 54, 4, WOOD)
	_box(-27, -38, 54, 1, WOOD_DK)
	for i in 8:
		_box(-24 + i * 6 + i % 3, -56 + (i * 5) % 15, 5, 1, WOOD)
	for x in [-24, 22]:
		_box(x, -56, 2, 2, IRON)
		_box(x, -56, 1, 1, IRON_LIT)
	# field glasses: two round eyepieces, a bridge and their lenses
	for x in [-12, 3]:
		_box(x + 2, -54, 5, 1, WOOD_DK)
		_box(x + 1, -53, 7, 1, WOOD_DK)
		_box(x, -52, 9, 7, WOOD_DK)
		_box(x + 1, -45, 7, 1, WOOD_DK)
		_box(x + 2, -44, 5, 1, WOOD_DK)
		_box(x + 2, -51, 5, 5, INK)
		_box(x + 3, -50, 2, 1, IRON_LIT)
	_box(-3, -51, 6, 3, WOOD_DK)
