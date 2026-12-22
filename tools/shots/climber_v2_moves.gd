extends Node2D
## Films the v2 climber through set pieces the bots seldom climb, on a plain
## wall: a mantel, a dyno, a layback up a crack, hand jams, a wide stem, a
## shake-out. Each is a row of poses (metres, the way ClimberPoses writes them)
## played through ClimberArt the way the screen plays a real move, so it shows
## the animation and nothing else.
##   MOVES_ONLY  only these, "mantle,dyno" (default all)
##   MOVES_OUT   folder of numbered JPGs per piece (default user://moves)
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 \
##        res://tools/shots/climber_v2_moves.tscn

const ZOOM := 2.0

## Name -> [[hips, lh, rh, lf, rf, moving hand, tags, facing, seconds], ...];
## a limb is [x, y, hold kind] ("" a smear, "free" off the rock).
const PIECES := {
	"mantle": [
		[Vector2(0, 1.0), [-0.24, 2.1, "edge"], [0.26, 1.9, "edge"], [-0.22, 0.25, "edge"], [0.24, 0.35, "edge"], "", [], 0, 0.4],
		[Vector2(0, 1.35), [-0.24, 2.1, "edge"], [0.24, 2.55, "stance"], [-0.2, 0.6, "edge"], [0.24, 0.72, "edge"], "rh", [], 0, 1.0],
		[Vector2(0.05, 2.35), [-0.2, 2.55, "stance"], [0.24, 2.55, "stance"], [-0.2, 1.55, ""], [0.24, 1.75, "edge"], "lh", ["mantle", "highstep"], 0, 1.8]],
	"dyno": [
		[Vector2(0, 1.0), [-0.24, 1.9, "jug"], [0.24, 1.8, "edge"], [-0.2, 0.25, "edge"], [0.24, 0.4, "edge"], "", [], 0, 0.4],
		[Vector2(0.15, 1.95), [-0.24, 1.9, "jug"], [0.4, 3.25, "jug"], [-0.1, 1.15, "edge"], [0.4, 1.1, "edge"], "rh", ["dyno", "feetcut"], 0, 2.0]],
	"layback": [
		[Vector2(-0.25, 1.0), [0.24, 1.95, "sidepull"], [0.26, 1.6, "sidepull"], [0.12, 0.35, ""], [0.24, 0.55, ""], "", ["layback"], 1, 0.4],
		[Vector2(-0.25, 1.3), [0.24, 1.95, "sidepull"], [0.26, 2.3, "sidepull"], [0.12, 0.6, ""], [0.24, 0.85, ""], "rh", ["layback"], 1, 0.9],
		[Vector2(-0.25, 1.65), [0.24, 2.6, "sidepull"], [0.26, 2.3, "sidepull"], [0.12, 0.95, ""], [0.24, 1.2, ""], "lh", ["layback"], 1, 0.9],
		[Vector2(-0.25, 1.95), [0.24, 2.6, "sidepull"], [0.26, 2.95, "sidepull"], [0.12, 1.25, ""], [0.24, 1.5, ""], "rh", ["layback"], 1, 1.1]],
	"jams": [
		[Vector2(0, 1.0), [0.0, 1.8, "jam"], [0.02, 2.1, "jam"], [-0.02, 0.4, "jam"], [0.04, 0.2, "jam"], "", ["jam"], 0, 0.4],
		[Vector2(0, 1.35), [0.0, 2.45, "jam"], [0.02, 2.1, "jam"], [-0.02, 0.6, "jam"], [0.04, 0.8, "jam"], "lh", ["jam"], 0, 1.0],
		[Vector2(0, 1.7), [0.0, 2.45, "jam"], [0.02, 2.8, "jam"], [-0.02, 1.15, "jam"], [0.04, 0.95, "jam"], "rh", ["jam"], 0, 1.1]],
	"stem": [
		[Vector2(0, 1.0), [-0.4, 1.85, "gaston"], [0.4, 1.8, "gaston"], [-0.6, 0.6, ""], [0.6, 0.55, ""], "", ["stem"], 0, 0.4],
		[Vector2(0.03, 1.3), [-0.4, 1.85, "gaston"], [0.4, 2.35, "gaston"], [-0.6, 0.75, ""], [0.6, 0.95, ""], "rh", ["stem"], 0, 1.0],
		[Vector2(-0.03, 1.6), [-0.4, 2.6, "gaston"], [0.4, 2.35, "gaston"], [-0.6, 1.2, ""], [0.6, 1.05, ""], "lh", ["stem"], 0, 1.1]],
	"shake": [
		[Vector2(0, 1.0), [-0.24, 2.18, "jug"], [0.26, 2.14, "jug"], [-0.22, 0.26, "edge"], [0.24, 0.34, "edge"], "", [], 0, 0.4],
		[Vector2(0, 1.0), [-0.24, 2.18, "jug"], [0.26, 2.14, "jug"], [-0.22, 0.26, "edge"], [0.24, 0.34, "edge"], "rest", [], 0, 2.6]],
}

var _holds: Array = []


## Beat [param beat] of a piece as the pose a body system would hand over.
static func pose_of(piece: String, beat: int) -> V2Pose:
	var spec: Array = PIECES[piece][beat]
	var p := V2Pose.new()
	p.hip = spec[0] + Vector2(2, 0)
	for i in 4:
		var d: Array = spec[1 + i]
		var pos := Vector2(float(d[0]) + 2.0, float(d[1]))
		var kind: StringName = &"smear" if d[2] == "" else (&"free" if d[2] == "free" else &"hold")
		p.set_limb(V2Pose.LIMBS[i], V2Limb.make(kind, pos, "%s_%.2f_%.2f" % [d[2], d[0], d[1]] if kind == &"hold" else ""))
	p.facing = int(spec[7])
	p.tags = PackedStringArray(spec[6])
	return p


## The move into beat [param beat], as the director would commit it.
static func move_of(piece: String, beat: int) -> V2Move:
	var spec: Array = PIECES[piece][beat]
	var m := V2Move.new()
	m.hand = StringName(spec[5])
	m.from = pose_of(piece, beat - 1)
	m.to = pose_of(piece, beat)
	m.hip = m.to.hip
	m.hold_id = (m.to.limb(m.hand) as V2Limb).id
	m.tags = PackedStringArray(spec[6])
	m.reach = 1.3 if m.tags.has("dyno") else 0.7
	m.load = {&"lh": 0.25, &"rh": 0.25, &"lf": 0.25, &"rf": 0.25}
	return m


static func wall_of(piece: String) -> V2Wall:
	var holds := {}
	for spec: Array in PIECES[piece]:
		for i in 4:
			var d: Array = spec[1 + i]
			if d[2] in ["", "free"]:
				continue
			var id := "%s_%.2f_%.2f" % [d[2], d[0], d[1]]
			var pull: Array = [0, -1]
			if d[2] == "sidepull":
				pull = [-1, -0.2]
			elif d[2] == "gaston":
				pull = [signf(d[0]) * -0.6, -0.6]
			holds[id] = {"id": id, "pos": [float(d[0]) + 2.0, d[1]], "kind": d[2], "pull": pull, "size": 0.7, "hand": true, "foot": true}
	var wall := V2Wall.from_dict({"size": [5, 6], "start": [2, 0], "holds": holds.values()})
	wall._index()
	return wall


func _ready() -> void:
	var out := OS.get_environment("MOVES_OUT")
	if out == "":
		out = ProjectSettings.globalize_path("user://moves")
	var only := OS.get_environment("MOVES_ONLY").split(",", false)
	var view := get_viewport().get_visible_rect().size
	for piece: String in PIECES:
		if not only.is_empty() and not piece in only:
			continue
		var session := ClimbSession.new()
		session.wall = wall_of(piece)
		session.pose = pose_of(piece, 0)
		_holds = session.wall.holds.duplicate()
		var art: ClimberArt = load("res://scripts/climb/v2/art/climber.gd").new()
		art.bind(session)
		add_child(art)
		scale = Vector2.ONE * ZOOM
		position = Vector2(view.x * 0.5 - 2.0 * ClimbV2.PX_PER_M * ZOOM, view.y * 0.5 + 1.75 * ClimbV2.PX_PER_M * ZOOM)
		queue_redraw()
		var dir := "%s/%s" % [out, piece]
		DirAccess.make_dir_recursive_absolute(dir)
		var n := 0
		for beat in (PIECES[piece] as Array).size():
			var spec: Array = PIECES[piece][beat]
			if spec[5] == "rest":
				session.bus.send(&"rested", [&"jug"])
			elif spec[5] != "":
				var m := move_of(piece, beat)
				session.pose = m.to.copy()
				session.bus.send(&"move_committed", [m])
			for f in int(float(spec[8]) * 30.0):
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				var side := mini(img.get_height(), img.get_width())
				img.get_region(Rect2i((img.get_width() - side) / 2, 0, side, side)).save_jpg("%s/f%03d.jpg" % [dir, n], 0.92)
				n += 1
		print("%s: %d frames in %s" % [piece, n, dir])
		art.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _draw() -> void:
	draw_rect(Rect2(-2000, -2000, 5000, 5000), Color("9a8f80"))
	for h: V2Hold in _holds:
		var p := ClimberView.px(h.pos)
		if h.kind == &"jam":
			draw_rect(Rect2(p.x - 2, p.y - 12, 4, 24), Color("3a332e"))
		elif h.kind == &"stance":
			draw_rect(Rect2(p.x - 26, p.y, 52, 4), Color("d8cdb8"))
		elif h.kind == &"sidepull" or h.kind == &"gaston":
			draw_rect(Rect2(p.x - 1.5, p.y - 7, 3, 14), Color("d8cdb8"))
		else:
			draw_rect(Rect2(p.x - 7, p.y, 14, 3), Color("d8cdb8"))
