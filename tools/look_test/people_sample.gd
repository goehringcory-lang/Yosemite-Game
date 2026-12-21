extends SceneTree
## Paints sample people in FigurePainter32's style, old beside new, without
## touching the game's own sheets:
##   godot --headless --path . -s res://tools/look_test/people_sample.gd -- /tmp/people32
## Writes <out>/assets/sprites/... (the new sheets, laid out as the
## game keeps them, for tools/shots/people_shot.tscn's PEOPLE_DIR) for the ids below and prints how long a sheet takes.

const Looks = preload("res://tools/npcgen/looks.gd")
const IDS := ["traveler_day_hiker", "traveler_ranger", "traveler_hotel_guest", "galen_clark", "maggie_howard",
	"wren_alvarez", "mateo_reyes", "cobble", "tuolumne_packer_lead", "hsc_may_lake_cook", "royal_robbins",
	"beverly_johnson", "john_muir", "bridget_degnan", "visitor_backpacker", "jo_tolliver",
	"chongo", "clare_hodges", "lucy_telles", "ansel_adams", "tenaya"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if not args.is_empty() else "/tmp/people32"
	DirAccess.make_dir_recursive_absolute(out + "/assets/sprites/npcs")
	var ids: Array = Looks.LOOKS.keys() if args.has("all") else IDS
	var started := Time.get_ticks_msec()
	for id: String in ids:
		_save(Looks.LOOKS[id], "%s/assets/sprites/npcs/%s.png" % [out, id])
	var you := Looks.PLAYER.duplicate()
	# the creator's own Poppy shirt, as in Look Test C: found at a glance
	you["top"] = "b3362b"
	you["belt"] = "5a3622"
	_save(you, out + "/assets/sprites/player.png")
	print("%d sheets, %d ms each" % [ids.size() + 1, (Time.get_ticks_msec() - started) / (ids.size() + 1)])
	quit()


func _save(look: Dictionary, path: String) -> void:
	CharacterSheet.with_breath(FigurePainter32.paint(look)).save_png(path)
