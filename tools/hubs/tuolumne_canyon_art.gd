extends "res://tools/hubs/glen_aulin_art.gd"
## The Grand Canyon of the Tuolumne's trail signs: the wilderness's
## rust-brown steel plates with the letters cut through (steel_sign, as at
## Glen Aulin), at 16px scale into assets/sprites/tuolumne_canyon/;
## tools/hubs/rebuild_grand_canyon_tuolumne.sh moves them onto the 32px grid.

const TC_OUT := "res://assets/sprites/tuolumne_canyon/"


func save_signs() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TC_OUT))
	_tc_write(steel_sign(["GLEN AULIN", "WATERWHEEL 3.3", "PATE VALLEY 14"], [1, -1, -1]), "glen_sign")
	_tc_write(steel_sign(["WATERWHEEL 10.5", "PLEASANT VALLEY", "WHITE WOLF 9.5"], [1, 0, -1]), "pate_junction_sign")


func _tc_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(TC_OUT + sprite_name + ".png"))
