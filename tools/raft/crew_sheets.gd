extends SceneTree
## Paints everyone who sits in a raft on the Merced besides you: whoever comes
## along (the guide, Greg, Jennie Curry, John Muir) and the visitors in the
## other rafts, into assets/sprites/raft/crew/<id>.png (RaftCrew's sheet, a
## column a pose, a row a facing). Your own is painted in the game from the
## look you chose. Run it again after changing FigurePainter32, RaftCrew, its
## baked layers (tools/blender/raft/crew.py) or a look below:
##
##   godot --headless --path . -s res://tools/raft/crew_sheets.gd
##   godot --headless --path . --import

const Looks = preload("res://tools/npcgen/looks.gd")
const OUT_DIR := "res://assets/sprites/raft/crew/"
const RED := "c8503a"
const BLUE := "3a7a9a"

## Who comes along sits on the right of the raft: you have the left.
const MATES := ["raft_opal", "greg", "jennie_curry", "john_muir"]

## The other rafts' people, a pair to a raft: [the one on the left, the one on
## the right].
const RAFTERS := {
	"family": [
		{"skin": Looks.SKIN_BROWN, "hair": "2a1a14", "hair_style": "long", "hat": "wide", "hat_color": "e8dcc0",
			"top": "c8607a", "top_style": "shirt", "bottom": "4a6a8a"},
		{"skin": Looks.SKIN_BROWN, "hair": "2a1a14", "hair_style": "short", "hat": "cap", "hat_color": "4a8a4a",
			"top": "e8c060", "top_style": "stripes", "top2": "c8503a", "bottom": "3a4a6a"},
	],
	"friends": [
		{"skin": Looks.SKIN_LIGHT, "hair": "c89a50", "hair_style": "bun", "top": "7a5a9a", "top_style": "shirt", "bottom": "3a3a48"},
		{"skin": Looks.SKIN_DEEP, "hair": "1a1410", "hair_style": "short", "beard": "short", "beard_color": "1a1410",
			"top": "e8e4d8", "top_style": "shirt", "bottom": "5a7a5a"},
	],
	"old_couple": [
		{"skin": Looks.SKIN_FAIR, "hair": "d8d4cc", "hair_style": "short", "hat": "wide", "hat_color": "9a8a5a",
			"top": "5a7a8a", "top_style": "plaid", "top2": "c8d0c8", "bottom": "7a6a4a"},
		{"skin": Looks.SKIN_FAIR, "hair": "e8e4dc", "hair_style": "bun", "hat": "wide", "hat_color": "d88a9a",
			"top": "f0ece0", "top_style": "blouse", "bottom": "6a7a9a"},
	],
}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for id: String in MATES:
		_save(id, Looks.LOOKS[id], RaftCrew.Seat.STARBOARD, RaftCrew.JACKET)
	for pair: String in RAFTERS:
		var two: Array = RAFTERS[pair]
		_save(pair + "_left", two[0], RaftCrew.Seat.PORT, BLUE)
		_save(pair + "_right", two[1], RaftCrew.Seat.STARBOARD, RED)
	quit()


func _save(id: String, look: Dictionary, side: RaftCrew.Seat, jacket: String) -> void:
	RaftCrew.paint(look, side, jacket).save_png(ProjectSettings.globalize_path(OUT_DIR + id + ".png"))
	print("drew ", id)
