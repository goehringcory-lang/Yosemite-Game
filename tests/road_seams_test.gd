extends Node
## Roads join smoothly where one map meets the next. At a seam the two maps
## overlap by two tiles (Seam.OVERLAP) and the ground blends from one picture
## to the other across that band, so a road must be painted in the same place
## in both pictures there, or its lines jump and the asphalt steps (Cory's
## report, 2026-12-02: Southside Drive into Housekeeping Camp, one lane wide
## against two). For every seam, along the middle of the band and near both
## of its edges, the double yellow line and the edges of the asphalt in one
## picture must lie within SLACK px of the same in the other.
## Fix with tools/art32/ground32/road_seams.py (and a repaint); see the note
## in tools/art32/ground32/roads.py.

## How far apart (px) the yellow lines, and the asphalt's edges, may lie.
const SLACK := [2.0, 6.0]
## Half the depth of the strip read across each line (px).
const STRIP := 12
## The painter's colours (tools/art32/ground32/ramps.py): the yellow line,
## and the asphalt ramp with the yellow and white lines painted on it.
const YELLOW := Color8(0xd8, 0xa6, 0x3b)
const ROAD_COLORS := [Color8(0x1d, 0x1e, 0x23), Color8(0x25, 0x27, 0x2c), Color8(0x2e, 0x30, 0x35),
	Color8(0x37, 0x3a, 0x3f), Color8(0x42, 0x45, 0x4a), Color8(0x4e, 0x51, 0x55), Color8(0x5c, 0x5e, 0x61),
	Color8(0x6b, 0x6c, 0x6d), Color8(0xd8, 0xa6, 0x3b), Color8(0xad, 0x7a, 0x22), Color8(0xe4, 0xdd, 0xcc),
	Color8(0xbd, 0xb8, 0xae)]

var failures := 0
var _regions := {}
var _images := {}


func check(cond: bool, what: String) -> void:
	if not cond:
		print("FAIL  " + what)
		failures += 1


func _ready() -> void:
	var seams := 0
	var roads := 0
	for file in DirAccess.get_files_at("res://scenes/regions/"):
		if not file.ends_with(".tscn"):
			continue
		var region := _region(file.get_basename())
		if region == null or region.indoors or _image(region) == null:
			continue
		for e in Seam.candidates(region):
			if e.target_region <= region.region_id:
				continue
			var other := _region(e.target_region)
			if other == null or other.indoors or _image(other) == null:
				continue
			var seam := Seam.make(region, e, other)
			if seam == null:
				continue
			seams += 1
			roads += _check_seam(region, other, seam, e.name)
	check(seams >= 40, "every seam was looked at (%d)" % seams)
	check(roads >= 15, "the roads crossing seams were found (%d)" % roads)
	print("PASS  %d seams, %d road crossings" % [seams, roads] if failures == 0 else "%d failure(s)" % failures)
	get_tree().quit(failures)


## Compares the lines of every road crossing one seam; returns how many
## roads cross it.
func _check_seam(a: Region, b: Region, seam: Seam, exit_name: String) -> int:
	var axis := 1 if seam.side.x != 0 else 0  # along the edge
	var across := 1 - axis
	var ba := a.get_bounds()
	var edge: float = ba.end[across] if seam.side[across] > 0 else ba.position[across]
	var inward := -float(seam.side[across])
	var lo: float = seam.span.x
	var hi: float = seam.span.y
	var found := 0
	# the band's inner edge in b, its middle, and its inner edge in a
	for depth: float in [Seam.OVERLAP - STRIP, Seam.OVERLAP / 2.0, STRIP]:
		var line_a: float = edge + inward * depth
		var line_b: float = line_a - seam.offset[across]
		var mine := _marks(a, axis, line_a, lo, hi, 0.0)
		var theirs := _marks(b, axis, line_b, lo - seam.offset[axis], hi - seam.offset[axis], seam.offset[axis])
		if depth == Seam.OVERLAP / 2.0:
			found = mine[0].size() / 2
		for k in 2:
			var what: String = ["yellow line", "edge of the asphalt"][k]
			for p: float in mine[k]:
				check(_near(p, theirs[k], SLACK[k]), "%s -> %s (%s): %s at %d px along the edge, %d px in, has none in %s's picture (nearest %s)" % [
					a.region_id, b.region_id, exit_name, what, int(p), int(depth), b.region_id, _nearest(p, theirs[k])])
			for p: float in theirs[k]:
				check(_near(p, mine[k], SLACK[k]), "%s -> %s (%s): %s at %d px along the edge, %d px in, has none in %s's picture (nearest %s)" % [
					a.region_id, b.region_id, exit_name, what, int(p), int(depth), a.region_id, _nearest(p, mine[k])])
	return found


func _nearest(p: float, others: Array) -> String:
	var best := INF
	for o: float in others:
		if absf(o - p) < absf(best - p):
			best = o
	return "none" if best == INF else "%d px off" % int(round(best - p))


func _near(p: float, others: Array, slack: float) -> bool:
	for o: float in others:
		if absf(o - p) <= slack:
			return true
	return false


## The roads crossing a line through [param r]'s picture ([param at] px
## across, from lo to hi along), shifted by [param shift] into the other
## map's frame: [the middles of the yellow lines, the edges of the asphalt
## round them].
func _marks(r: Region, axis: int, at: float, lo: float, hi: float, shift: float) -> Array:
	var img := _image(r)
	var size := Vector2(img.get_size())
	var b := r.get_bounds()
	var scale: float = size[axis] / b.size[axis]
	var start := int(maxf(lo, 0.0))
	var stop := int(minf(hi, b.size[axis]))
	# Each step along: is it yellow line, and is it road (asphalt or its
	# lines)? Read across a strip STRIP px deep, so a line runs on across it
	# (a fleck or a flower doesn't) and the worn fog lines don't break the
	# asphalt.
	var yellow := []
	var road := []
	for s in range(start, stop):
		var rows := 0
		var y := 0
		var a := 0
		for d in range(-STRIP, STRIP + 1, 2):
			rows += 1
			var got_y := false
			for ds in [-1, 0, 1]:
				var c := _pixel(img, size, axis, (s + ds) * scale, (at + d) * scale)
				if c.is_equal_approx(YELLOW):
					got_y = true
					break
			var c0 := _pixel(img, size, axis, s * scale, (at + d) * scale)
			y += int(got_y)
			a += int(_is_road(c0))
		yellow.append(y >= rows * 0.6)
		road.append(a >= rows * 0.5)
	var lines := _runs(yellow, start)
	var edges := []
	for run: Vector2 in _runs(road, start):
		if lines.any(func(l: Vector2) -> bool: return run.x <= l.x and l.y <= run.y):
			edges.append(run.x + shift)
			edges.append(run.y + shift)
	return [lines.map(func(l: Vector2) -> float: return (l.x + l.y) / 2.0 + shift), edges]


## The runs of true in [param on] (first and last step, offset by start).
func _runs(on: Array, start: int) -> Array:
	var out := []
	var from := -1
	for i in on.size() + 1:
		var v: bool = on[i] if i < on.size() else false
		if v and from < 0:
			from = i
		elif not v and from >= 0:
			out.append(Vector2(start + from, start + i - 1))
			from = -1
	return out


func _pixel(img: Image, size: Vector2, axis: int, along: float, across: float) -> Color:
	var px := Vector2.ZERO
	px[axis] = along
	px[1 - axis] = across
	if px.x < 0 or px.y < 0 or px.x >= size.x or px.y >= size.y:
		return Color(0, 0, 0, 0)
	return img.get_pixelv(Vector2i(px))


func _is_road(c: Color) -> bool:
	for k: Color in ROAD_COLORS:
		if c.is_equal_approx(k):
			return true
	return false


func _image(r: Region) -> Image:
	if _images.has(r.region_id):
		return _images[r.region_id]
	var art := r.get_node_or_null("GroundArt") as Sprite2D
	if art == null and r.map:
		art = r.map.get_node_or_null("GroundArt") as Sprite2D
	var img: Image = art.texture.get_image() if art and art.texture else null
	if img and img.is_compressed():
		img.decompress()
	_images[r.region_id] = img
	return img


func _region(id: String) -> Region:
	if _regions.has(id):
		return _regions[id]
	var scene := load("res://scenes/regions/%s.tscn" % id) as PackedScene
	var region := scene.instantiate() as Region if scene else null
	if region:
		region.process_mode = Node.PROCESS_MODE_DISABLED
		region.visible = false
		add_child(region)
	_regions[id] = region
	return region
