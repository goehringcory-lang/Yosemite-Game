class_name Gravestone
extends StaticBody2D
## The stone someone from the Register leaves when they pass away
## (Memorials). It stands where they used to, hidden until then. Use it to
## read what's cut in it, look back on who they were and what you did
## together, or leave something from your pack. Their yearly work, and
## anything a quest would have told them, is seen to here.

## Painted by tools/art32/gravestones.py; Clark's is the cemetery's own.
const ART := "res://assets/sprites/buildings/%s.png"
const GROUP := "gravestones"
## A posy lies here this many days after you leave something.
const POSY_DAYS := 7
const STEM := Color("3f7a3a")
const PETALS: Array[Color] = [Color("e8b040"), Color("e6dcc8"), Color("b06ab0")]

var character_id := ""
var quest_marker: QuestMarker
var _hitbox: Area2D
var _busy := false


## Lays every stone that belongs in [param region] (StoryContent.attach).
static func dress(region: Region) -> void:
	for id: String in Memorials.SITES:
		var site: Dictionary = Memorials.SITES[id]
		if site.region != region.region_id:
			continue
		var stone := Gravestone.new()
		stone.name = "Gravestone_" + id
		stone.character_id = id
		var at := Vector2.INF
		if site.has("node"):
			var old := region.entities.get_node_or_null(str(site.node)) as Node2D
			if old:
				at = old.position
		else:
			var marker := region.get_spawn(str(site.spot))
			if marker:
				at = region.entities.to_local(marker.global_position) + site.offset
		if at == Vector2.INF:
			push_warning("No place for the gravestone of %s" % id)
			stone.free()
			continue
		stone.position = at
		region.entities.add_child(stone)


func _ready() -> void:
	add_to_group(GROUP)
	collision_mask = 0
	var art := ART % str(Memorials.SITES[character_id].art)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load(art)
	sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0)
	add_child(sprite)
	var size := sprite.texture.get_size()
	add_child(_box("Collision", Vector2(size.x - 6.0, 6), Vector2(0, -3)))
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	_hitbox.add_child(_box("Shape", size, Vector2(0, -size.y / 2.0)))
	add_child(_hitbox)
	# the bubble bobs over the stone, which is lower than a person's head
	var over := Node2D.new()
	over.position.y = 44.0 - size.y
	quest_marker = QuestMarker.new(character_id)
	over.add_child(quest_marker)
	add_child(over)
	Memorials.changed.connect(refresh)
	Friendship.changed.connect(queue_redraw)
	refresh()


static func _box(box_name: String, size: Vector2, at: Vector2) -> CollisionShape2D:
	var node := CollisionShape2D.new()
	node.name = box_name
	var shape := RectangleShape2D.new()
	shape.size = size
	node.shape = shape
	node.position = at
	return node


## Shows the stone once they've passed.
func refresh() -> void:
	var here := Memorials.is_gone(character_id)
	visible = here
	set_deferred("collision_layer", 1 if here else 0)
	_hitbox.set_deferred("monitorable", here)
	quest_marker.character_id = character_id if here else ""
	quest_marker.refresh()
	# the scenery this stone takes the place of
	if Memorials.SITES[character_id].has("node"):
		var old := get_parent().get_node_or_null(str(Memorials.SITES[character_id].node)) as CollisionObject2D
		if old:
			old.visible = not here
			old.set_deferred("collision_layer", 0 if here else 1)
			var hitbox := old.get_node_or_null("Hitbox") as Area2D
			if hitbox:
				hitbox.set_deferred("monitorable", not here)


## Flowers at the foot of the stone, for a week after you leave something.
func _draw() -> void:
	GroundShadow.draw_under(self)
	if not has_posy():
		return
	for i in 3:
		var x := 8.0 + i * 3.0
		var top := -5.0 - (i % 2) * 2.0
		draw_rect(Rect2(x, top, 1, 4.0 - top - 1.0), STEM)
		draw_rect(Rect2(x - 1, top - 1, 3, 2), PETALS[i])
		draw_rect(Rect2(x, top - 2, 1, 1), PETALS[i].lightened(0.3))


func has_posy() -> bool:
	return Memorials.is_gone(character_id) and Friendship.gifted.has(character_id) \
			and Friendship.today() - int(Friendship.gifted[character_id]) < POSY_DAYS


func display_name() -> String:
	return QuestLog.get_character(character_id).display_name


func get_prompt() -> String:
	return "Visit the grave of %s" % display_name()


func interact(player: Player) -> void:
	if _busy:
		return
	_busy = true
	player.can_act = false
	quest_marker.hidden_while_talking = true
	quest_marker.refresh()
	Friendship.note_talk(character_id)
	var box := DialogueBox.open(player)
	var lines := visit()
	if not lines.is_empty():
		await box.say(lines)
	elif HeartScenes.ready_for(character_id) > 0:
		await box.say([{"speaker": "", "text": "You sit down by the stone. A talk you had with %s comes back to you, every word." % display_name()}])
		await HeartScenes.play(box, character_id, display_name(), self)
	else:
		await _look_back(box)
	box.close()
	player.can_act = true
	quest_marker.hidden_while_talking = false
	quest_marker.refresh()
	_busy = false


## What there is to see to at the stone: a festival they used to hold, and
## any quest that would have been theirs to hear or to give.
func visit() -> Array[Dictionary]:
	var lines := Festivals.talk_to(character_id)
	lines.append_array(QuestLog.talk_to(character_id, display_name()))
	return lines


## The stone's own choices, until you step away.
func _look_back(box: DialogueBox) -> void:
	await box.say([{"speaker": "", "text": Memorials.inscription(character_id)}])
	while is_inside_tree():
		var can_leave := GiftGiving.possible(character_id)
		var options := ["Look back"]
		if can_leave:
			options.append("Leave something")
		options.append("Step away")
		var pick := await box.choose("You stand at the grave of %s." % display_name(), options)
		if pick == 0:
			await box.say(GuardianMirror.narrate(Array(Memorials.history(character_id))))
		elif pick == 1 and can_leave:
			await _leave_something(box)
		else:
			return


## Food or forage from your pack, laid at the stone (once a week, as a gift).
func _leave_something(box: DialogueBox) -> void:
	var items := Friendship.giftable_items(character_id)
	var names := []
	var icons := []
	for id: String in items:
		names.append(GiftGiving.choice_label(character_id, id))
		icons.append(ItemDB.get_item(id).icon)
	names.append("Not now")
	icons.append(null)
	var pick := await box.choose("What will you leave?", names, "", icons)
	if pick < 0 or pick >= items.size():
		return
	var item := ItemDB.get_item(items[pick])
	if Friendship.give(character_id, items[pick]) == "":
		return
	Sound.play("heart", 0.0, 0.0)
	queue_redraw()
	await box.say([{"speaker": "", "text": "You lay it at the foot of the stone, with a few wildflowers. (%s)" % item.display_name}])
