class_name RoomFixtures
extends RefCounted
## What a room has to look at and use beyond its signs, added when the room
## is first set up (StoryContent.attach):
##   - its dressing from data/park/room_dressing.json: flat pictures laid on
##     the floor or the wall ("decals"), and pieces that stand in the room
##     ("pieces"), each with a footprint, and maybe a light of its own or a
##     line to look at (a RoomFixture);
##   - a place to warm your hands at every hearth, stove and forge;
##   - a place to look out of every window the room's picture has
##     (data/park/room_windows.json);
##   - a tune on every piano.
## Dressing that lives here, rather than in the room builders, can be laid
## over a room without rebuilding it (the Guardian's cave, whose finale stands
## the whole cast on its floor, is dressed this way).

const DATA := "res://data/park/room_dressing.json"
## Art that is a fire to warm your hands at, by what it is.
const FIRES := {"hearth": "hearth", "stove": "stove", "forge": "forge"}

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(DATA):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if parsed is Dictionary:
			_data = parsed
	return _data


static func attach(region: Region) -> void:
	if region == null or not region.indoors or region.entities == null:
		return
	if region.has_meta("room_fixtures"):
		return
	region.set_meta("room_fixtures", true)
	_dress(region, data().get(region.region_id, {}))
	_fires_and_pianos(region)
	_windows(region)


## The room's dressing from the data file.
static func _dress(region: Region, spec: Dictionary) -> void:
	for d: Dictionary in spec.get("decals", []):
		var decal := Sprite2D.new()
		decal.name = "Decal_" + str(d.get("name", "x"))
		decal.texture = load(d.tex)
		decal.centered = false
		decal.position = Vector2(d.x, d.y)
		decal.z_index = int(d.get("z", -7))
		region.add_child(decal)
	for p: Dictionary in spec.get("pieces", []):
		region.entities.add_child(piece(p))


## One standing piece of dressing: {name, tex, x, y (its feet), foot: [w, h],
## frames, light: {head, radius, strength, flicker, color}, look: {thing, text},
## warm: "hearth"|"stove"}.
static func piece(p: Dictionary) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = str(p.get("name", "Piece"))
	body.collision_mask = 0
	body.position = Vector2(p.x, p.y)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load(p.tex)
	var frames := int(p.get("frames", 1))
	sprite.hframes = frames
	var h := sprite.texture.get_height()
	sprite.offset = Vector2(0, -h / 2.0)
	body.add_child(sprite)
	if frames > 1:
		_animate(sprite, frames)
	var foot: Array = p.get("foot", [])
	if foot.size() == 2:
		var shape := CollisionShape2D.new()
		shape.name = "Collision"
		var rect := RectangleShape2D.new()
		rect.size = Vector2(foot[0], foot[1])
		shape.shape = rect
		shape.position = Vector2(0, -float(foot[1]) / 2.0)
		body.add_child(shape)
	var light: Dictionary = p.get("light", {})
	if not light.is_empty():
		var lamp := NightLight.new()
		lamp.name = "NightLight"
		lamp.radius = float(light.get("radius", 70.0))
		lamp.strength = float(light.get("strength", 0.8))
		lamp.flicker = float(light.get("flicker", 0.0))
		lamp.position = Vector2(0, -h + float(light.get("head", 0)))
		body.add_child(lamp)
		lamp.color = Color(str(light.get("color", "ffc880")))
	var reach := Vector2(maxf(sprite.texture.get_width() / float(frames) + 12.0, 36.0), 36.0)
	var look: Dictionary = p.get("look", {})
	if not look.is_empty():
		var f := RoomFixture.make(RoomFixture.Kind.LOOK, Vector2.ZERO, reach)
		f.thing = str(look.get("thing", ""))
		f.text = str(look.get("text", ""))
		body.add_child(f)
	elif p.has("warm"):
		var w := RoomFixture.make(RoomFixture.Kind.WARM, Vector2.ZERO, reach)
		w.fire = str(p.warm)
		body.add_child(w)
	return body


## A sprite of [param frames] frames, cycling slowly (a candle's flame).
static func _animate(sprite: Sprite2D, frames: int) -> void:
	var timer := Timer.new()
	timer.wait_time = 0.35
	timer.autostart = true
	timer.timeout.connect(func() -> void: sprite.frame = (sprite.frame + 1) % frames)
	sprite.add_child(timer)


## A place to warm your hands at each fire, and a tune at each piano, unless
## the piece is already something you use (a sign).
static func _fires_and_pianos(region: Region) -> void:
	for sprite: Sprite2D in _sprites(region.entities):
		var holder := sprite.get_parent() as Node2D
		if holder == null or holder == region.entities or holder.get_node_or_null("Fixture") != null:
			continue
		var art := sprite.texture.resource_path.get_file().get_basename() if sprite.texture else ""
		if holder is InfoSign and art.begins_with("piano"):
			_playable_sign(holder as InfoSign, art)
			continue
		if holder.has_method("interact"):
			continue
		var w := sprite.get_rect().size.x
		var reach := Vector2(maxf(w + 16.0, 40.0), 40.0)
		var base := sprite.position + Vector2(0, sprite.get_rect().end.y)
		for fire: String in FIRES:
			if art.begins_with(fire) or art.ends_with("_" + fire):
				var f := RoomFixture.make(RoomFixture.Kind.WARM, base, reach)
				f.fire = FIRES[fire]
				holder.add_child(f)
				break
		if art.begins_with("piano") and holder.get_node_or_null("Fixture") == null:
			var piano := RoomFixture.make(RoomFixture.Kind.PIANO, base, reach)
			piano.thing = "organ" if art.contains("organ") else "piano"
			holder.add_child(piano)


## A piano that's also a sign: read it the first time, play it after.
static func _playable_sign(sign: InfoSign, art: String) -> void:
	var tune := RoomFixture.new()
	tune.kind = RoomFixture.Kind.PIANO
	tune.thing = "organ" if art.contains("organ") else "piano"
	sign.add_child(tune)
	sign.prompt_instead = func() -> String:
		return tune.get_prompt() if sign.has_meta("read") else "Read: %s" % sign.title
	sign.read_instead = func(s: InfoSign) -> bool:
		if not s.has_meta("read"):
			s.set_meta("read", true)
			return false
		tune.interact(null)
		return true


## A place to look out of each of the room's painted windows, standing at the
## foot of the wall under it.
static func _windows(region: Region) -> void:
	var spec: Dictionary = RoomWindows.data().get(region.region_id, {})
	var room := region.get_node_or_null("Room") as Node2D
	var origin := room.position if room else Vector2.ZERO
	var shafts: Array = spec.get("shafts", [])
	for i in spec.get("panes", []).size():
		var pane: Dictionary = spec.panes[i]
		var cx := float(pane.x) + float(pane.w) / 2.0
		var floor_y := float(pane.y) + float(pane.h) + 24.0
		for s: Dictionary in shafts:
			if absf(float(s.x) + float(s.w) / 2.0 - cx) < float(pane.w):
				floor_y = float(s.y) + 12.0
				break
		var f := RoomFixture.make(RoomFixture.Kind.WINDOW, origin + Vector2(cx, floor_y), Vector2(maxf(float(pane.w) * 0.8, 36.0), 28.0))
		f.name = "Window%d" % i
		region.entities.add_child(f)


static func _sprites(node: Node) -> Array[Sprite2D]:
	var out: Array[Sprite2D] = []
	for child in node.get_children():
		if child is Sprite2D:
			out.append(child)
		elif child is Node2D and not child is RoomFixture:
			out.append_array(_sprites(child))
	return out
