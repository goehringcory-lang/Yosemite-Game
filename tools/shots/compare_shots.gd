extends SceneTree
## Compares two folders of screenshots with the same names, pixel by pixel,
## and prints one line per picture: the share of pixels that differ by more
## than THRESHOLD in any channel, and the mean difference. Writes a picture
## of the differences beside each pair (red where they differ) into OUT_DIR.
## Exits 1 if any picture is missing or differs on more than MAX_SHARE of its
## pixels. Animated things (water, mist, swaying plants, critters) differ a
## little between any two runs, so with AGAIN_DIR (the BEFORE shots taken a
## second time) a picture passes if AFTER is as close to either BEFORE run as
## the two runs are to each other, plus MAX_SHARE (the run-to-run share itself
## wanders by most of a percent between hours of one area).
## Run: godot --headless --path . --script res://tools/shots/compare_shots.gd -- BEFORE_DIR AFTER_DIR OUT_DIR [MAX_SHARE] [AGAIN_DIR]

## Differences at or under this (out of 255) are noise: dithering, a
## shimmer's frame.
const THRESHOLD := 24


## The grid a failing picture's differences are told on (columns, rows).
const GRID_W := 8
const GRID_H := 4


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		printerr("usage: -- BEFORE_DIR AFTER_DIR OUT_DIR [MAX_SHARE]")
		quit(2)
		return
	var before_dir := args[0]
	var after_dir := args[1]
	var out_dir := args[2]
	var max_share := float(args[3]) if args.size() > 3 else 0.02
	var again_dir := args[4] if args.size() > 4 else ""
	DirAccess.make_dir_recursive_absolute(out_dir)
	var failed := 0
	var names := Array(DirAccess.get_files_at(before_dir)).filter(func(n: String) -> bool: return n.ends_with(".png"))
	names.sort()
	for file: String in names:
		var a := Image.load_from_file(before_dir.path_join(file))
		if not FileAccess.file_exists(after_dir.path_join(file)):
			print("MISSING  %s" % file)
			failed += 1
			continue
		var b := Image.load_from_file(after_dir.path_join(file))
		if a.get_size() != b.get_size():
			print("SIZE     %s  %s vs %s" % [file, a.get_size(), b.get_size()])
			failed += 1
			continue
		_prepare(a)
		_prepare(b)
		var noise := 0.0
		var to_again := 1.0
		if again_dir != "" and FileAccess.file_exists(again_dir.path_join(file)):
			var again := Image.load_from_file(again_dir.path_join(file))
			_prepare(again)
			noise = _share(a, again)
			to_again = _share(again, b)
		var w := a.get_width()
		var h := a.get_height()
		var da := a.get_data()
		var db := b.get_data()
		var diff := Image.create(w, h, false, Image.FORMAT_RGB8)
		var differing := 0
		var total := 0.0
		# where they differ, on a GRID_W x GRID_H grid, and the mean colour
		# of each picture there: told in the log, for when the pictures
		# can't be fetched
		var cells := PackedInt32Array()
		cells.resize(GRID_W * GRID_H)
		var sum_a := Vector3.ZERO
		var sum_b := Vector3.ZERO
		for y in h:
			for x in w:
				var i := (y * w + x) * 3
				var d := maxi(maxi(absi(da[i] - db[i]), absi(da[i + 1] - db[i + 1])), absi(da[i + 2] - db[i + 2]))
				total += d
				var grey := (da[i] + da[i + 1] + da[i + 2]) / 765.0 * 0.35
				if d > THRESHOLD:
					differing += 1
					cells[(y * GRID_H / h) * GRID_W + x * GRID_W / w] += 1
					sum_a += Vector3(da[i], da[i + 1], da[i + 2])
					sum_b += Vector3(db[i], db[i + 1], db[i + 2])
					diff.set_pixel(x, y, Color(1, 0.1, 0.1))
				else:
					diff.set_pixel(x, y, Color(grey, grey, grey))
		var share := float(differing) / float(w * h)
		var ok := minf(share, to_again) <= noise + max_share
		if not ok:
			failed += 1
		print("%s  %-40s %6.2f%% of pixels differ (%.2f%% between two runs), mean %.2f" % ["ok  " if ok else "DIFF", file, share * 100.0, noise * 100.0, total / float(w * h)])
		if not ok:
			_where(cells, w * h / (GRID_W * GRID_H), sum_a / differing, sum_b / differing)
		diff.save_png(out_dir.path_join(file.get_basename() + "_diff.png"))
	print("%d of %d pictures match" % [names.size() - failed, names.size()])
	quit(1 if failed > 0 or names.is_empty() else 0)


## Prints where two pictures differ: a row of percentages per grid row
## (share of each cell's pixels that differ), then the mean colour of the
## differing pixels in each picture (before, after).
func _where(cells: PackedInt32Array, per_cell: int, mean_a: Vector3, mean_b: Vector3) -> void:
	for row in GRID_H:
		var line := "      "
		for col in GRID_W:
			line += "%4d" % roundi(100.0 * cells[row * GRID_W + col] / per_cell)
		print(line)
	print("      differing pixels average rgb(%d, %d, %d) before, rgb(%d, %d, %d) after" % [mean_a.x, mean_a.y, mean_a.z, mean_b.x, mean_b.y, mean_b.z])


## RGB, one sample per game pixel: enough to compare, and quick.
func _prepare(image: Image) -> void:
	image.convert(Image.FORMAT_RGB8)
	while image.get_width() > 960:
		image.resize(image.get_width() / 2, image.get_height() / 2, Image.INTERPOLATE_NEAREST)


## The share of pixels that differ by more than THRESHOLD between two
## pictures of one size.
func _share(a: Image, b: Image) -> float:
	var da := a.get_data()
	var db := b.get_data()
	var differing := 0
	for i in range(0, da.size(), 3):
		if maxi(maxi(absi(da[i] - db[i]), absi(da[i + 1] - db[i + 1])), absi(da[i + 2] - db[i + 2])) > THRESHOLD:
			differing += 1
	return float(differing) / float(da.size() / 3)
