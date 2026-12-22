class_name ClimbHiRes
extends RefCounted
## Scale2x for pictures still painted on the 480 x 270 menu grid (climbing
## v2's far backdrop): it doubles them with the stair-stepped edges one screen
## pixel smoother and flat areas left flat. The climbing screen's own wall,
## view and climber are painted at full size and don't need it (ClimbWall,
## ClimbVista, ClimberHD).

## Pictures this big or bigger are scaled in bands on the worker threads.
const PARALLEL_PIXELS := 20000
const BANDS := 8


## [param im] at twice the size. The engine doubles every pixel (nearest), and
## only the pixels Scale2x would round off are looked at in script. A pixel
## whose neighbours above and below match, or left and right, stays a plain
## 2x2 block, so a row whose rows above and below are the same (most of a sky,
## a cloud or a far ridge) is done already.
static func scale2x(im: Image, allow_parallel := true) -> Image:
	var src := _rgba(im)
	var w := src.get_width()
	var h := src.get_height()
	var data := src.get_data().to_int32_array()
	var doubled := src.duplicate() as Image
	doubled.resize(w * 2, h * 2, Image.INTERPOLATE_NEAREST)
	var base := doubled.get_data().to_int32_array()
	var w2 := w * 2
	var out := _bands(h, allow_parallel and w * h >= PARALLEL_PIXELS, func(y0: int, y1: int) -> PackedInt32Array:
		var rows := base.slice(y0 * 2 * w2, y1 * 2 * w2)
		var wm1 := w - 1
		for y in range(y0, y1):
			var row := y * w
			var up := row - w if y > 0 else row
			var dn := row + w if y < h - 1 else row
			if data.slice(up, up + w) == data.slice(dn, dn + w):
				continue
			var o0 := (y - y0) * 2 * w2
			var o1 := o0 + w2
			for x in w:
				var a := data[up + x]
				var d := data[dn + x]
				if a == d:
					continue
				var rx := row + x
				var p := data[rx]
				var c := data[rx - 1] if x > 0 else p
				var b := data[rx + 1] if x < wm1 else p
				if c == b:
					continue
				var ox0 := o0 + (x << 1)
				var ox1 := o1 + (x << 1)
				if c == a:
					rows[ox0] = a
				if a == b:
					rows[ox0 + 1] = b
				if d == c:
					rows[ox1] = c
				if b == d:
					rows[ox1 + 1] = d
		return rows)
	return Image.create_from_data(w2, h * 2, false, Image.FORMAT_RGBA8, out.to_byte_array())


static func _rgba(im: Image) -> Image:
	if im.get_format() == Image.FORMAT_RGBA8:
		return im
	var copy := im.duplicate() as Image
	copy.convert(Image.FORMAT_RGBA8)
	return copy


## Runs [param work] (rows y0..y1 -> their pixels) over [param h] rows, in
## bands on the worker threads when [param parallel], and joins the bands.
static func _bands(h: int, parallel: bool, work: Callable) -> PackedInt32Array:
	if not parallel or h < BANDS * 2:
		return work.call(0, h)
	var rows := ceili(h / float(BANDS))
	var parts := []
	parts.resize(BANDS)
	var task := WorkerThreadPool.add_group_task(func(b: int) -> void:
		parts[b] = work.call(mini(b * rows, h), mini((b + 1) * rows, h)), BANDS)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var out := PackedInt32Array()
	for part: PackedInt32Array in parts:
		out.append_array(part)
	return out


static func _color(v: int) -> Color:
	return Color8(v & 255, (v >> 8) & 255, (v >> 16) & 255, (v >> 24) & 255)


static func _int(col: Color) -> int:
	return col.r8 | (col.g8 << 8) | (col.b8 << 16) | (col.a8 << 24)
