class_name YardPlant
extends Sprite2D
## A living thing in the Guardian's yard (CampPiece): the grafted apple tree,
## the redbud sapling and John Muir's leopard lilies. Grown in Blender like
## the park's own trees (tools/blender/plants), it turns with the seasons,
## sways in the wind and is lit like them. The apple tree stands bare of
## fruit from the day you pick it until it bears again.

const DIR := "res://assets/sprites/homestead/yard/"
## Camp piece -> its picture.
const LOOKS := {"apple_tree": "apple_tree", "redbud": "tree_redbud_young", "lily_bed": "plant_leopard_lily"}
## The plain picture is summer's.
const SEASONS := ["_spring", "", "_fall", "_winter"]
## Rows of each picture under the plant's foot.
const FOOT := {"apple_tree": 5, "redbud": 5, "lily_bed": 2}

var id := ""


static func make(piece_id: String) -> YardPlant:
	var plant := YardPlant.new()
	plant.name = "Plant"
	plant.id = piece_id
	return plant


func _ready() -> void:
	Camp.changed.connect(dress)
	GameClock.day_started.connect(dress.unbind(3))
	dress()


## The picture for [param season] (0 spring .. 3 winter), [param ripe] or
## picked.
static func art(piece_id: String, season: int, ripe: bool) -> String:
	var file: String = LOOKS[piece_id]
	if piece_id == "apple_tree" and not ripe and season in [GameClock.Season.SUMMER, GameClock.Season.FALL]:
		file += "_picked"
	var tail: String = SEASONS[season]
	return DIR + ("" if tail.is_empty() else "seasons/") + file + tail + ".png"


## Puts it in today's look.
func dress() -> void:
	var tex: Texture2D = load(art(id, clampi(GameClock.season, 0, 3), Camp.can_harvest(id)))
	if tex == texture:
		return
	texture = tex
	offset = Vector2(0, FOOT[id] - tex.get_height() / 2.0)
	LitSprites.attach_sprite(self)
	Wind.attach_sprite(self)
