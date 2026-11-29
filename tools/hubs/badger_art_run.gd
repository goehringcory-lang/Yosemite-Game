extends SceneTree
## Draws the Glacier Point Road art (badger_art.gd) into
## assets/sprites/badger_pass/. tools/hubs/rebuild_glacier_road.sh runs it:
##
##   godot --headless --path . -s res://tools/hubs/badger_art_run.gd


func _init() -> void:
	load("res://tools/hubs/badger_art.gd").new().save_badger()
	quit()
