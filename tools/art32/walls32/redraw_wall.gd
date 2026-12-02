extends SceneTree
## Draws a stand-in cliff wall picture (valley_land_art.gd's village_wall)
## again at 16px from the cliff tiles in a ground dump, the way the hub
## builders' _place_wall does, with SEED the seed they pass. With "smooth",
## the cliff's foot eases from one tile column's height to the next and
## wanders a few pixels, so the wall slants and curves instead of standing in
## tile-wide steps with dark blocks at each step's foot.
##
##   godot --headless --path . res://tools/art32/ground32/dump.tscn -- DUMP_DIR
##   godot --headless --path . -s tools/art32/walls32/redraw_wall.gd -- DUMP_DIR/ID.json SEED OUT.png [smooth] [FALL_CX]
##
## Then upgrade OUT.png to 32px as tools/art32/upgrade.py --fresh does
## (passes.run with the "structures" category) and copy it over
## assets/sprites/valley/ID_wall.png, padded to its old height. Without
## "smooth" it reproduces the shipped walls byte for byte, a check that
## nobody hand-edited a wall before replacing it. Smoothed so far (seeds):
## glen_aulin 1910, grand_canyon_tuolumne 1872, pate_valley 1890,
## taft_point 1909, merced_lake 1916, ostrander_lake 1941,
## cathedral_lakes 1869. A rebuild script redraws its wall stepped again.

const ValleyLandArt := preload("res://tools/hubs/valley_land_art.gd")
const CLIFF := 8
const FALLS := 14


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var dump: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var seed_offset := int(args[1])
	var out: String = args[2]
	var smooth := args.size() > 3 and args[3] == "smooth"
	var fall_cx := int(args[4]) if args.size() > 4 else -10000
	var w: int = dump["w"]
	var h: int = dump["h"]
	var kinds: Array = dump["kinds"]
	const T := 16
	var rows := PackedInt32Array()
	rows.resize(w)
	for x in w:
		var r := 0
		while r < h and int(kinds[r * w + x]) in [CLIFF, FALLS]:
			r += 1
		rows[x] = r
	var tallest := 0
	for r in rows:
		tallest = maxi(tallest, r * T)
	var prof := PackedInt32Array()
	prof.resize(w * T)
	var n := FastNoiseLite.new()
	n.seed = seed_offset + 7
	n.frequency = 1.0
	for px in w * T:
		var col := px / T
		var hgt := float(rows[col] * T)
		if smooth:
			# Ease from one tile column's height to the next over most of a
			# tile, so the foot of the cliff slants and curves instead of
			# stepping, then let it wander a few pixels.
			var f := (px + 0.5) / T - col - 0.5
			var other := col + (1 if f > 0.0 else -1)
			if other >= 0 and other < w and rows[other] != rows[col]:
				var mid := (rows[col] + rows[other]) * 0.5 * T
				hgt = lerpf(float(rows[col] * T), mid, smoothstep(0.0, 1.0, absf(f) * 2.0))
			if rows[col] > 0:
				hgt += n.get_noise_1d(px * 0.06) * 3.0 + n.get_noise_1d(px * 0.21 + 40.0) * 1.2
		prof[px] = clampi(int(round(hgt)), 0, tallest)
	var art := ValleyLandArt.new()
	art.seed_offset = seed_offset
	art.village_wall(prof, fall_cx).save_png(out)
	quit()
