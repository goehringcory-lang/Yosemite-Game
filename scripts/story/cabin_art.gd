class_name CabinArt
extends RefCounted
## The pictures of the inside of your cabin, modelled in Blender and painted by
## tools/blender/rooms/cabin.py (python bake.py --cabin). This only knows where
## each one goes; CabinRoom and CabinPiece show them.

const FOLDER := "res://assets/sprites/cabin/"
## Each picture's top left corner, from the foot of the thing it shows (the
## same numbers as AT in tools/blender/rooms/cabin.py).
const AT := {
	"rope_bed": Vector2(-37, -44),
	"quilt": Vector2(-13, -42),
	"table": Vector2(-36, -42),
	"linen_cloth": Vector2(-35, -32),
	"bookshelf": Vector2(-27, -88),
	"hearth": Vector2(-39, -104),
	"kitchen": Vector2(-28, -108),
	"loft": Vector2(-13, -116),
	"writing_desk": Vector2(-24, -50),
	"register_stand": Vector2(-15, -42),
	"brownie_shelf": Vector2(-22, -101),
	"field_notebooks": Vector2(-23, -54),
	"zone_chart": Vector2(-16, -52),
	"specimen_drawer": Vector2(-20, -43),
	"easel": Vector2(-16, -50),
	"exhibit_card": Vector2(-11, -31),
	"curtains": Vector2(-26, -86),
	"herbarium_case": Vector2(-17, -36),
	"rim_jar": Vector2(-6, -52),
	"erratic": Vector2(-8, -11),
	"letter_rack": Vector2(-10, -36),
	"coat_tree": Vector2(-11, -60),
	"snowshoes": Vector2(-13, -45),
	"sourdough_crock": Vector2(-9, -21),
	"photo_plates": Vector2(-17, -34),
	"crate": Vector2(-16, -36),
	"bedroll": Vector2(-36, -32),
	"rug": Vector2(-62, -30),
	"loft_edge": Vector2(-46, -2),
	"dry_sink": Vector2(-36, -32),
	"crocks": Vector2(-40, -18),
	"window": Vector2(-28, -8),
	"window_boards": Vector2(-28, -8),
	"window_kitchen": Vector2(-24, -8),
	"window_kitchen_boards": Vector2(-24, -8),
	# what hangs on the walls and lies on the shelves (papers.py)
	"valley_map": Vector2(-24, -84),
	"loop_map": Vector2(-22, -86),
	"loop_map_gold": Vector2(-22, -86),
	"patrol_map": Vector2(-18, -84),
	"blaze_rubbings": Vector2(-18, -84),
	"pass_print": Vector2(-15, -84),
	"trail_permit": Vector2(-12, -80),
	"trail_permit_gold": Vector2(-12, -80),
	"prints": Vector2(-28, -82),
	"hetch_sketch": Vector2(-14, -84),
	"lamon_note": Vector2(-8, -80),
	"rim_field_sheet": Vector2(-5, -32),
	"rail_lantern": Vector2(-9, -32),
	"mule_bell": Vector2(-6, -42),
	"print": Vector2(-13, -42),
	"hill_study": Vector2(-13, -42),
	"keepsake_shelf": Vector2(-26, -30),
	"curio_shelf": Vector2(-18, -46),
	"fish_board": Vector2(-18, -54),
	"press_0": Vector2(-7, -18),
	"press_1": Vector2(-7, -18),
	"press_2": Vector2(-7, -18),
	"press_3": Vector2(-7, -18),
	"press_4": Vector2(-7, -18),
	"press_5": Vector2(-7, -18),
	"keep_card": Vector2(-5, -15),
	"keep_coil": Vector2(-5, -15),
	"keep_postcard": Vector2(-5, -15),
	"keep_nut": Vector2(-5, -15),
	"keep_page": Vector2(-5, -15),
	"keep_piton": Vector2(-5, -15),
	"keep_tape": Vector2(-5, -15),
	"keep_hand": Vector2(-5, -15),
	"keep_hanger": Vector2(-5, -15),
	"keep_cone": Vector2(-5, -15),
	"keep_pebble": Vector2(-5, -15),
	"keep_pencil": Vector2(-5, -15),
	"keep_tin": Vector2(-5, -15),
}


static func has(id: String) -> bool:
	return AT.has(id)


static func texture(id: String) -> Texture2D:
	return load(FOLDER + id + ".png")


## A sprite of [param id] whose foot is at [param foot]. It is a Sprite2D since
## a texture drawn straight onto a piece comes out white in the world's light.
static func sprite(id: String, foot := Vector2.ZERO) -> Sprite2D:
	var art := Sprite2D.new()
	art.name = "Art_" + id
	art.texture = texture(id)
	art.centered = false
	art.position = foot + AT.get(id, Vector2.ZERO)
	return art


## A find's little picture for the curio crate (null if it has none), and a
## sprite of it standing on [param foot].
static func curio(find_id: String, foot: Vector2) -> Sprite2D:
	var path := FOLDER + "curio_" + find_id + ".png"
	if not ResourceLoader.exists(path):
		return null
	var art := Sprite2D.new()
	art.texture = load(path)
	art.centered = false
	art.position = foot - Vector2(art.texture.get_width() / 2, art.texture.get_height())
	return art
