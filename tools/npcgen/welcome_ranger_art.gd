extends SceneTree
## Draws Ranger Rosa Delgado, the ranger at the Valley Welcome Center's desk
## (WelcomeRanger), the way the player's own look is drawn in the game: the
## walking sheet from the figure kit (FigurePainter.paint) and the portrait
## strip from the portrait kit (PortraitPainter.strip), both from her look in
## tools/npcgen/looks.gd ("welcome_ranger"). npcgen.gd redraws the sheet with
## everyone else's; this also paints her portrait, which has no Blender face
## of its own.
##   godot --headless --path . -s res://tools/npcgen/welcome_ranger_art.gd

const Looks = preload("res://tools/npcgen/looks.gd")
const ID := "welcome_ranger"


func _init() -> void:
	var look: Dictionary = Looks.LOOKS[ID]
	var sheet := CharacterSheet.with_breath(FigurePainter.paint(look))
	sheet.save_png(ProjectSettings.globalize_path("res://assets/sprites/npcs/%s.png" % ID))
	var faces := PortraitPainter.baked(ID, look)
	if faces == null:
		faces = PortraitPainter.new().strip(look, ID)
	faces.save_png(ProjectSettings.globalize_path("res://assets/sprites/portraits/%s.png" % ID))
	print("drew ", ID)
	quit()
