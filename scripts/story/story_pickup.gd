class_name StoryPickup
extends Node2D
## A one-of-a-kind item lying somewhere in the park, like the old axle
## John Salathé needs. It can be picked up once, and stays gone after saving.
## Give each one a node name that is unique across the project.

@export var item_id: String
## Shown when it's picked up, after the item's own description.
@export_multiline var found_text: String
## Only there while this quest is in progress (Ansel's plate box waits at
## Glen Aulin for "The High Trip"); empty for always.
@export var while_quest := ""

var taken := false

@onready var sprite: Sprite2D = $Sprite
@onready var hitbox: Area2D = $Hitbox


func _ready() -> void:
	add_to_group("persist")
	var item := ItemDB.get_item(item_id)
	if item:
		sprite.texture = ItemArt.world(item.icon)
	if while_quest != "":
		QuestLog.changed.connect(_refresh)
		QuestLog.quest_started.connect(_refresh.unbind(1))
	_refresh()


func interact(player: Player) -> void:
	if not visible:
		return
	PickupPop.spawn(sprite, player)
	player.pose("crouch", Player.PICK_TIME)
	var item := ItemDB.get_item(item_id)
	Inventory.add(item_id)
	taken = true
	_refresh()
	var text := "Found %s! %s" % [item.display_name, item.description] if item else "Found %s!" % item_id
	if found_text != "":
		text += " " + found_text
	get_tree().call_group("hud", "show_message", text)


func _refresh() -> void:
	var there := not taken and (while_quest == "" or QuestLog.active.has(while_quest))
	visible = there
	hitbox.set_deferred("monitorable", there)


func save_data() -> Dictionary:
	return {"taken": taken}


func load_data(data: Dictionary) -> void:
	taken = data.get("taken", false)
	if is_node_ready():
		_refresh()
