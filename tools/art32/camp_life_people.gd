extends SceneTree
## Paints the High Sierra Camps' guests and extra crew (CampLife.GUESTS,
## CampLife.CREW_LOOKS) to assets/sprites/people/camp_life/: guest_<i>.png
## with the pack on, guest_<i>_bare.png with it off (in camp), crew_<i>.png,
## and santa.png for High Camp Christmas (CampFestivalSite).
## Painting a sheet takes the better part of a second, too slow to do while
## you walk into camp, so they're painted once here.
##
##   godot --headless --path . -s res://tools/art32/camp_life_people.gd
##   godot --headless --path . --import      # so Godot picks up new PNGs


func _init() -> void:
	var dir := ProjectSettings.globalize_path(CampLife.SHEET_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	for i in CampLife.GUESTS.size():
		var look: Dictionary = CampLife.GUESTS[i].look
		CharacterSheet.with_breath(FigurePainter.paint(look)).save_png(dir + "guest_%d.png" % i)
		var bare := look.duplicate()
		bare.erase("pack")
		bare.erase("pack_color")
		CharacterSheet.with_breath(FigurePainter.paint(bare)).save_png(dir + "guest_%d_bare.png" % i)
		print("guest ", i)
	for i in CampLife.CREW_LOOKS.size():
		CharacterSheet.with_breath(FigurePainter.paint(CampLife.CREW_LOOKS[i])).save_png(dir + "crew_%d.png" % i)
		print("crew ", i)
	CharacterSheet.with_breath(FigurePainter.paint(CampFestivalSite.SANTA_LOOK)).save_png(ProjectSettings.globalize_path(CampFestivalSite.SANTA_SHEET))
	print("santa")
	quit()
