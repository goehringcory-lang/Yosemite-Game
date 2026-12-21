class_name ClimbSummitView
extends Control
## The view from the top of a climb: the panorama painted from the real
## summit (tools/vistas, assets/vistas/topout_<route>), with you and your
## partner on the rock you topped out on. The camera starts on the two of you
## and tilts up and across to the country, slowing as it goes.
##
## Nobody stands in the air: it looks for summit rock wide enough for two near
## the best framing of the first landmark, and shifts the framing a little to
## have it. Where the rock is further off, the shot starts there and leaves you.
##
## Laid out on the 480 x 270 menu grid (UiScale), like the picture itself.

## A moment on the two of you, the tilt up, and the slower swing across that
## carries on after it (seconds).
const HOLD_TIME := 1.3
const RISE_TIME := 3.0
const DRIFT_TIME := 5.5
## How far down it starts, and the furthest across when you stay in the shot
## (screen pixels of the 480 x 270 grid, as all of these).
const RISE_PX := 74.0
const DRIFT_PX := 52.0
## Your feet, up from the footer; the rock two people need; and the most the
## framing tilts down from its best to find it.
const FEET_Y := 248.0
## As low as they may stand when the rock is only down in the corner (behind
## the top of the footer).
const FEET_LOW := 262.0
const ROOM_PX := 48.0
const TILT_MAX := 40.0
const ROPE := Color("c8452f")
const SHADE := Color(0.082, 0.078, 0.11, 0.35)
## Rock this near on the picture's distance channel (about 100 m) is the
## summit you stand on, not the drop past it.
const NEAR := 0.03

## False (Camera moves off) shows the finished framing from the start.
var moving := true
var age := 0.0

var _route: RouteData
var _belayer := {}
var _kit := {}
var _pic := VistaPicture.new()
var _front := Control.new()
## The panorama's top left on screen, as the shot starts and as it ends.
var _start := Vector2.ZERO
var _end := Vector2.ZERO
## Where the two of you stand, in panorama art pixels.
var _you := Vector2.ZERO
var _mate := Vector2.ZERO
var _people := false


## True when [param route]'s top has been painted.
static func has_view(route: RouteData) -> bool:
	return route != null and not route.boulder and VistaPicture.has_view("topout_" + route.id)


func setup(route: RouteData, hour: float, season: int, weather: Dictionary) -> void:
	_route = route
	_belayer = ClimbProfiles.belayer_look(route)
	_kit = Gear.carried_all()
	name = "SummitPicture"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scale = Vector2.ONE * UiScale.FACTOR
	UiScale.fit(self)
	UiScale.fit(_pic)
	add_child(_pic)
	_pic.show_view("topout_" + route.id)
	_pic.set_light(fposmod(hour, 24.0), season, weather)
	UiScale.fit(_front)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_people)
	add_child(_front)
	_plan_shot()
	step(0.0)


func _zoom() -> float:
	return maxf(1.0, UiScale.SCREEN.y / VistaPicture.size_of(_pic.meta).y)


## Where the panorama's top left sits on screen [param at] seconds in.
func camera_at(at: float) -> Vector2:
	if not moving:
		return _end
	at -= HOLD_TIME
	return Vector2(lerpf(_start.x, _end.x, smoothstep(0.0, 1.0, at / DRIFT_TIME)),
		lerpf(_start.y, _end.y, smoothstep(0.0, 1.0, at / RISE_TIME)))


## Works out where the two of you stand and how the shot runs. The best
## framing has the first landmark a third of the way down, a little right of
## the middle.
func _plan_shot() -> void:
	var meta := _pic.meta
	var z := _zoom()
	var span := VistaPicture.size_of(meta) * z
	var mid := span.x * 0.5
	var peak := VistaPicture.horizon_of(meta) * z
	var anchors: Dictionary = meta.get("anchors", {})
	for key: String in anchors:
		var at: Array = anchors[key]
		if at.size() >= 5 and int(at[4]) == 0:
			mid = float(at[0]) / VistaPicture.TEXELS * z
			peak = minf(peak, float(at[1]) / VistaPicture.TEXELS * z)
			break
	var left := minf(UiScale.SCREEN.x - span.x, 0.0)
	var lowest := minf(UiScale.SCREEN.y - span.y, 0.0)
	_end = Vector2(clampf(UiScale.SCREEN.x * 0.55 - mid, left, 0.0), clampf(UiScale.SCREEN.y * 0.32 - peak, lowest, 0.0))
	_start = Vector2(_end.x, maxf(_end.y - RISE_PX, lowest))
	var tex: Texture2D = load(VistaPicture.DIR + _pic.view_id + "/terrain.webp")
	var far := tex.get_image() if tex else null
	if far == null:
		return
	if far.is_compressed():
		far.decompress()
	# Rock in the shot: the nearest framing to the best one that has it.
	var ideal := _end
	var best := INF
	var tilt := 0.0
	while tilt <= TILT_MAX:
		var y := maxf(ideal.y - tilt, lowest)
		for rock: Vector2 in _ledges(far, FEET_Y - y):
			# Slide the framing just enough to hold two people clear of the edges.
			var room := minf(rock.y - rock.x, 120.0)
			var x := clampf(ideal.x, maxf(left, 16.0 - rock.x - (rock.y - rock.x - room)), minf(0.0, UiScale.SCREEN.x - 16.0 - rock.x - room))
			var cost := absf(x - ideal.x) * 0.4 + tilt * 1.5
			if cost >= best or mid + x < 60.0 or mid + x > UiScale.SCREEN.x - 60.0 or x < left or x > 0.0:
				continue
			best = cost
			_end = Vector2(x, y)
			var lo := maxf(rock.x, 16.0 - x)
			var hi := minf(rock.y, UiScale.SCREEN.x - 16.0 - x)
			_place(clampf(UiScale.SCREEN.x * 0.36 - x, lo + 11.0, hi - 37.0), FEET_Y - y)
		tilt += 5.0
	if _people:
		_start.x = clampf(UiScale.SCREEN.x * 0.5 - _you.x * z, maxf(left, _end.x - DRIFT_PX), minf(0.0, _end.x + DRIFT_PX))
		_start.y = maxf(_end.y - RISE_PX, lowest)
		return
	# None near it: start on you, wherever the rock is, and swing to the view.
	best = INF
	var feet := FEET_Y
	while feet <= FEET_LOW and not _people:
		for rock: Vector2 in _ledges(far, feet - lowest):
			var want := UiScale.SCREEN.x * 0.5 - ideal.x
			var at := clampf(want, rock.x + 11.0, rock.y - 37.0)
			if absf(at - want) < best:
				best = absf(at - want)
				_place(at, feet - lowest)
				_start = Vector2(clampf(UiScale.SCREEN.x * 0.4 - at, left, 0.0), lowest)
		feet += 4.0


## The stretches of summit rock wide enough for two along the panorama at
## height [param y]: (from, to) in screen pixels from the panorama's left.
func _ledges(far: Image, y: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var to_px := VistaPicture.TEXELS / _zoom()
	var row := int(y * to_px)
	if row < 0 or row >= far.get_height():
		return out
	var from := -1.0
	var width := far.get_width() / to_px
	var x := 0.0
	# One step past the edge, to close the last stretch.
	while x < width + 4.0:
		var near := x < width and far.get_pixel(mini(int(x * to_px), far.get_width() - 1), row).g < NEAR
		if near and from < 0.0:
			from = x
		elif not near and from >= 0.0:
			if x - from >= ROOM_PX:
				out.append(Vector2(from, minf(x, width)))
			from = -1.0
		x += 4.0
	return out


## Stands your partner at [param x] and you beside them.
func _place(x: float, y: float) -> void:
	_people = true
	_mate = (Vector2(x, y) / _zoom()).round()
	_you = (Vector2(x + 26.0, y) / _zoom()).round()


func step(delta: float) -> void:
	age += delta
	# Whole window pixels, so the picture glides without shimmering.
	_pic.set_camera(_cam(), _zoom())
	_front.queue_redraw()


func _cam() -> Vector2:
	var pixel := 1.0
	if is_inside_tree():
		pixel = 1.0 / maxf(get_viewport().get_final_transform().get_scale().x * UiScale.FACTOR, 1.0)
	return camera_at(age).snappedf(pixel)


func _on_screen(spot: Vector2) -> Vector2:
	return spot * _zoom() + _cam()


## You with your arms up, and your partner cheering by the anchor.
func _draw_people() -> void:
	if not _people:
		return
	var you := _on_screen(_you)
	if not _route.top_rope:
		var mate := _on_screen(_mate)
		var tex := ClimbSprites.belayer(_belayer, "cheer", int(age * 2.0) % 3)
		var size_px := tex.get_size()
		_front.draw_rect(Rect2(mate + Vector2(-10, -2), Vector2(20, 2)), SHADE)
		_front.draw_line(mate + Vector2(4, -14), you + Vector2(0, -30), ROPE, 1.0)
		_front.draw_texture(tex, mate - Vector2(roundf(size_px.x * 0.5), size_px.y - 2))
	var me := ClimbSprites.climber(ClimbSprites.cheer_pose(), _kit, {})
	var bob := 1.0 if fmod(age, 0.8) < 0.4 else 0.0
	_front.draw_rect(Rect2(you + Vector2(-9, -2), Vector2(18, 2)), SHADE)
	_front.draw_texture(me, you - ClimbSprites.ORIGIN - Vector2(0, 22 + bob))
