extends Node
## Paints the sheets and portraits of the people you pass on the trails
## (TrailPassers.LOOKS) the way the game paints your own (FigurePainter,
## then the face Blender baked for them, see PortraitPainter.baked):
##   FACES_DIR=/tmp/people/faces godot --headless --path . res://tools/people/paint_passers.tscn
## writes assets/sprites/people/trail/<kind>_<n>.png and
## assets/sprites/portraits/trail/<kind>_<n>.png. Then make their normal
## maps (python3 tools/normals/normals.py assets/sprites/people/trail/*.png)
## and run godot --import.

const PORTRAITS := "res://assets/sprites/portraits/trail/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TrailPassers.SHEET_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PORTRAITS))
	var only := OS.get_environment("PAINT_ONLY")
	for kind: String in TrailPassers.LOOKS:
		if only != "" and not kind in only.split(","):
			continue
		var looks: Array = TrailPassers.LOOKS[kind]
		for n in looks.size():
			var look: Dictionary = looks[n].duplicate()
			look.merge({"shoes": "3a2a20"})
			var sheet := CharacterSheet.with_breath(FigurePainter.paint(look))
			var path := TrailPassers.sheet_path(kind, n)
			sheet.save_png(ProjectSettings.globalize_path(path))
			var face := PortraitPainter.baked("trail/%s_%d" % [kind, n], look)
			if face:
				face.save_png(ProjectSettings.globalize_path(PORTRAITS + "%s_%d.png" % [kind, n]))
			print("painted ", path)
	get_tree().quit()
