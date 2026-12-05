class_name FestivalStash
extends StaticBody2D
## Where a camp festival's lead-up quest finds its thing in the Valley
## (Festivals.CAMP_FESTIVALS): a store's recycling cage with flattened boxes
## for Megatron ("cage"), or the Ahwahnee's Bracebridge costume trunk with
## the prom gown in it ("trunk"). Builds its own sprite, footprint and
## hitbox, so a content scene only places it.

const CAGE_TEX := preload("res://assets/sprites/high_sierra/festival/recycling_cage.png")
const TRUNK_TEX := preload("res://assets/sprites/high_sierra/festival/costume_trunk.png")
const GOWN_QUEST := "marchand_prom_gown"
const GOWN := "prom_dress"

## "cage" or "trunk".
@export var kind := "cage"
## The cage's own id, for Festivals.cages_used (one gift a year each).
@export var stash_id := ""
## The store whose cage it is, for its name ("Village Store").
@export var store := ""


func _ready() -> void:
	collision_mask = 0
	var tex: Texture2D = TRUNK_TEX if kind == "trunk" else CAGE_TEX
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = tex
	sprite.offset = Vector2(0, -tex.get_height() / 2.0)
	add_child(sprite)
	var foot := CollisionShape2D.new()
	foot.name = "Collision"
	var foot_rect := RectangleShape2D.new()
	foot_rect.size = Vector2(tex.get_width() - 4, 8)
	foot.shape = foot_rect
	foot.position = Vector2(0, -4)
	add_child(foot)
	var hitbox := Area2D.new()
	hitbox.name = "Hitbox"
	hitbox.collision_layer = 4
	hitbox.collision_mask = 0
	hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(tex.get_width() + 12, 28)
	shape.shape = rect
	shape.position = Vector2(0, -8)
	hitbox.add_child(shape)
	add_child(hitbox)


func get_prompt() -> String:
	return "Look: Costume Trunk" if kind == "trunk" else "Look: Recycling Cage"


func interact(player: Player) -> void:
	if player:
		player.pose("crouch", Player.PICK_TIME) # a rummage through it
	get_tree().call_group("hud", "show_message", take())


## Does what looking in it does (hands over the boxes or the gown when the
## quest wants them) and returns what to say.
func take() -> String:
	if kind == "trunk":
		if QuestLog.active.has(GOWN_QUEST) and Inventory.count(GOWN) + Camp.chest_count(GOWN) == 0 and not QuestLog.is_unlocked("hsc_prom_danced"):
			Inventory.add(GOWN, 1)
			return "Under the jester's motley and a lord's velvet cape, folded in tissue: a sea-green gown. Borrowed a Bracebridge Gown for Sunrise Prom."
		return "The Ahwahnee's Bracebridge Dinner costume trunk: velvet capes, a jester's motley, a crown with most of its paste jewels. It smells of cedar and Christmas."
	var where := "%s recycling cage" % store if store != "" else "Recycling cage"
	var got := Festivals.take_cage_boxes(stash_id)
	if got > 0:
		return "%s: you pull %d flattened boxes off the stack. %d of %d for Megatron." % [
			where, got, Inventory.count(Festivals.BOX), Festivals.boxes_wanted()]
	if Festivals.wants_boxes():
		return "%s: you've had this cage's boxes this year. Try another store's." % where
	return "%s. CARDBOARD ONLY, FLATTENED, says the sign. It goes down the hill on the supply trucks." % where
