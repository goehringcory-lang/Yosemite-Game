extends SceneTree
## Redraws single props from a hub art script at 16px scale, without running
## the whole builder (which would rewrite every picture and scene it owns).
##
##   godot --headless --path . -s res://tools/art32/redraw_prop.gd -- \
##       res://tools/hubs/wawona_art.gd stagecoach assets/sprites/wawona/stagecoach.png [...]
##
## Arguments come in threes: art script, function, output PNG. Whole-number
## arguments follow the function's name after a colon: `guest_tent:1930`. A function that
## returns [picture, glow] also writes <name>_glow.png beside it. Then bring
## the 16px pictures onto the 32px grid with
## `python3 tools/art32/upgrade.py --fresh <the same PNGs>`.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var arts := {}
	for i in range(0, args.size() - 2, 3):
		var path: String = args[i]
		if not arts.has(path):
			arts[path] = load(path).new()
		var art: Object = arts[path]
		var call_args := []
		var fn: String = args[i + 1]
		if ":" in fn:
			for a in fn.get_slice(":", 1).split(","):
				call_args.append(int(a))
			fn = fn.get_slice(":", 0)
		var out: Variant = art.callv(fn, call_args)
		var file := ProjectSettings.globalize_path("res://" + args[i + 2])
		if out is Array:
			(out[0] as Image).save_png(file)
			(out[1] as Image).save_png(file.get_basename() + "_glow.png")
		else:
			(out as Image).save_png(file)
		print("drew ", args[i + 2])
	quit()
