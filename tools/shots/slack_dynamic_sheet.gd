extends Control
## A contact sheet of the dynamic slackline moves as poses: one row per move, 8
## beats each, the figure placed where the bounce would put it (lifted, or
## pressed into the line). Needs a window (not --headless).
##   SHEET_OUT   png path (default user://slack_dynamic_sheet.png)
## Run: xvfb-run godot --path . res://tools/shots/slack_dynamic_sheet.tscn

const SETS := {"a": ["bounce", "jump_turn", "butt_bounce"], "b": ["chest_bounce", "surf", "jump_mount"]}
var ROWS: Array = SETS[OS.get_environment("SHEET") if OS.get_environment("SHEET") != "" else "a"]
const BEATS := 8
const LINE_Y := 78.0
const CELL := Vector2(60, 88)

var _figs := {}
var _cells: Array = []


func _ready() -> void:
	for r in ROWS.size():
		for b in BEATS:
			var f := SlackFigure.new()
			add_child(f)
			_figs[Vector2i(b, r)] = f
	get_window().size = Vector2i(1920, 1080)
	get_window().content_scale_size = Vector2i(480, 270)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	await get_tree().process_frame
	await get_tree().process_frame
	for r in ROWS.size():
		for b in BEATS:
			var cell := _cell(ROWS[r], float(b) / float(BEATS - 1))
			_cells.append(cell)
			_figs[Vector2i(b, r)].show_pose(cell.pose)
	for i in 4:
		await get_tree().process_frame
	queue_redraw()
	for i in 3:
		await get_tree().process_frame
	var out := OS.get_environment("SHEET_OUT") if OS.get_environment("SHEET_OUT") != "" else "user://slack_dynamic_sheet.png"
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()


## The pose and body offset for beat [param u] (0..1) of [param move].
func _cell(move: String, u: float) -> Dictionary:
	var b := SlackBounce.new()
	b.active = true
	var base := SlackPose.make({"yaw": 0.75, "arm_l": 0.9, "arm_r": 0.9})
	var lift := 0.0
	var dip := 0.0
	match move:
		"bounce":
			# squat, spring up, peak, fall, land
			var h := sin(u * PI) * 11.0
			var rising := u < 0.5
			if u < 0.2:
				b.y = -5.5 * sin(u / 0.2 * PI * 0.5)
				b.vy = 0.0
				dip = -b.y
			elif u > 0.85:
				b.y = -4.0
				b.vy = -50.0
				dip = 4.0
			else:
				b.air = true
				b.y = h
				b.vy = 50.0 if rising else -50.0
				lift = h
		"jump_turn":
			b.air = true
			b.tuck = "jump_turn"
			b.stage = "turn"
			b.tuck_dur = 1.0
			b.tuck_t = u
			b.y = sin(u * PI) * 10.0 + 1.0
			b.vy = 40.0 if u < 0.5 else -40.0
			lift = b.y
		"butt_bounce":
			b.tuck = "butt_bounce"
			if u < 0.3:
				b.air = true
				b.stage = "tuck"
				b.tuck_dur = 0.4
				b.tuck_t = u / 0.3 * 0.3
				b.y = 10.0 * (1.0 - u / 0.3) + 1.0
				lift = b.y
			elif u < 0.55:
				b.stage = "seat"
				b.seat = true
				b.y = -6.0
				dip = 6.0
			elif u < 0.85:
				b.air = true
				b.stage = "up"
				b.tuck_t = (u - 0.55) / 0.3 * 0.35
				b.y = 9.0 * sin((u - 0.55) / 0.3 * PI) + 1.0
				lift = b.y
			else:
				b.tuck = ""
				b.y = -3.0
				dip = 3.0
		"chest_bounce":
			b.tuck = "chest_bounce"
			if u < 0.3:
				b.air = true
				b.stage = "tuck"
				b.tuck_dur = 0.4
				b.tuck_t = u / 0.3 * 0.34
				b.y = 10.0 * (1.0 - u / 0.3) + 1.0
				lift = b.y
			elif u < 0.55:
				b.stage = "seat"
				b.seat = true
				b.y = -6.0
				dip = 6.0
			elif u < 0.85:
				b.air = true
				b.stage = "up"
				b.tuck_t = (u - 0.55) / 0.3 * 0.35
				b.y = 9.0 * sin((u - 0.55) / 0.3 * PI) + 1.0
				lift = b.y
			else:
				b.tuck = ""
				b.y = -3.0
				dip = 3.0
		"surf":
			b.surf_t = u * SlackBounce.SURF_TIME * 0.9 + 0.5
			b.swing = SlackBounce.SURF_PX * sin(SlackBounce.SURF_W * b.surf_t)
			b.y = 0.0
		"jump_mount":
			b.mounting = true
			b.air = true
			b.y = 10.0 * (1.0 - u) + 1.0
			b.vy = -30.0
			lift = b.y
	return {"pose": SlackDynamicPoses.apply(base, b, 0.0), "lift": lift, "dip": dip, "swing": b.swing}


func _draw() -> void:
	if _cells.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, Vector2(480, 270)), Color("a8c6d8"))
	var n := 0
	for r in ROWS.size():
		var y0 := r * CELL.y
		draw_rect(Rect2(0, y0, 480, CELL.y), Color("a8c6d8") if r % 2 == 0 else Color("9fbdd0"))
		draw_string(ThemeDB.fallback_font, Vector2(2, y0 + 7), ROWS[r], HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color("1e2a38"))
		for b in BEATS:
			var cell: Dictionary = _cells[n]
			n += 1
			var x := 30.0 + b * CELL.x
			var ly := y0 + LINE_Y
			var dip: float = cell.dip
			# the webbing, pushed down under the body
			var pts := PackedVector2Array()
			for i in 13:
				var u := float(i) / 12.0
				pts.append(Vector2(x - 28.0 + u * 56.0, ly + dip * sin(u * PI) + float(cell.swing) * 0.0))
			draw_polyline(pts, Color("15141c"), 3.0)
			draw_polyline(pts, Color("d8a63b"), 1.5)
			_figs[Vector2i(b, r)].draw_at(self, Vector2(x, ly + dip - float(cell.lift)))
