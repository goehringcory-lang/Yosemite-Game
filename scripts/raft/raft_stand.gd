class_name RaftStand
extends StaticBody2D
## The raft rental on the Merced by Camp Curry, up all summer: a canopy and a
## counter with Wade Linden behind it, life jackets, paddles, a stack of rafts
## and a slate with this morning's river on it. Use the counter to rent one
## (Rafting). Closed, it says when they go. tools/blender/raft makes its pictures.

const REGION := "curry_village"
const ART := "res://assets/sprites/raft/%s.png"
const WADE := preload("res://data/characters/visitors/raft_wade.tres")
const NAME := "Wade Linden"
## The foot of the counter, in the area's px.
const AT := Vector2(556, 690)
## What stands round it: [picture, foot, how wide and deep it is to walk into].
## The parked one is the next raft out, down on the sand.
const ROUND_IT := [
	["paddles", Vector2(478, 694), Vector2(26, 10)],
	["slate", Vector2(636, 700), Vector2(24, 8)],
	["stack", Vector2(698, 688), Vector2(88, 26)],
	["parked", Vector2(462, 562), Vector2(86, 30)],
]
## The grass is trodden down where it all stands: nothing the area has growing
## here is kept.
const TRODDEN := Rect2(456, 640, 300, 74)
## Its badge on the park map (MapMarkers, through place_map_markers.tscn).
const ON_THE_MAP := {"kind": "shop", "id": "raft_rental", "name": "Raft rental", "season": GameClock.Season.SUMMER,
	"sub": "A rental, up all summer.", "about": "Rent a raft and float the Merced to Sentinel Beach. A shuttle brings you back."}
## Wade's about from before the first raft goes until the last shuttle's back.
const HAND_HOURS := [9 * 60, 18 * 60 + 30]
## Where the number is chalked, from the slate's foot.
const CHALK_AT := Vector2(0, -21)

## You talk to Wade over the counter, so it comes before him (Player.get_target).
var interact_priority := 1
## Everything of it, to put away for the winter.
var _parts: Array[Node2D] = []
var _hand: RaftHand


static func put_up(region: Region) -> void:
	var stand := RaftStand.new()
	stand.name = "RaftStand"
	stand.position = AT
	stand.collision_mask = 0
	for child in region.entities.get_children():
		if child is Node2D and String(child.name).begins_with("Plant") and TRODDEN.has_point((child as Node2D).position):
			region.entities.remove_child(child)
			child.free()
	stand._build(region.entities)
	region.entities.add_child(stand)


## The pictures and the ground they take up. Each stands on its own foot, so
## you go round behind them.
func _build(entities: Node2D) -> void:
	add_child(_picture("stand_front"))
	add_child(_box(Vector2(104, 24), Vector2(0, -12)))
	var use := Area2D.new()
	use.name = "Hitbox"
	use.collision_layer = 4
	use.collision_mask = 0
	use.monitoring = false
	use.add_child(_box(Vector2(104, 40), Vector2(0, -20)))
	add_child(use)
	var back := Node2D.new()
	back.name = "RaftStandBack"
	back.position = AT + Vector2(0, -20)
	back.add_child(_picture("stand_back"))
	entities.add_child(back)
	_parts.append(back)
	for thing: Array in ROUND_IT:
		var body := StaticBody2D.new()
		body.name = "RaftStand_" + str(thing[0])
		body.position = thing[1]
		body.collision_mask = 0
		body.add_child(_picture(thing[0]))
		body.add_child(_box(thing[2], Vector2(0, -(thing[2] as Vector2).y / 2.0)))
		if thing[0] == "slate":
			var chalk := Node2D.new()
			chalk.name = "Chalk"
			chalk.draw.connect(_draw_chalk.bind(chalk))
			body.add_child(chalk)
		entities.add_child(body)
		_parts.append(body)
	_hand = RaftLanding.hand()
	_hand.name = "Extra_raft_wade"
	_hand.character = WADE
	_hand.position = AT + Vector2(0, -15)
	_hand.out_from = HAND_HOURS[0]
	_hand.out_until = HAND_HOURS[1]
	_hand.seasons = [GameClock.Season.SUMMER]
	_hand.facing = Vector2i.DOWN
	entities.add_child(_hand)
	_parts.append(_hand)


static func _picture(art: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load(ART % art)
	sprite.offset = Vector2(0, 2 - sprite.texture.get_height() / 2.0)
	return sprite


static func _box(size: Vector2, at: Vector2) -> CollisionShape2D:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	return shape


func _ready() -> void:
	GameClock.day_started.connect(_on_day_started)
	Rafting.changed.connect(refresh)
	refresh()


func _on_day_started(_day: int, _season: int, _year: int) -> void:
	refresh()


## Up in summer, packed away the rest of the year. While you're out in a raft
## there's one fewer on the sand.
func refresh() -> void:
	var up := GameClock.season == GameClock.Season.SUMMER
	visible = up
	_set_solid(self, up)
	for part in _parts:
		if part == _hand:
			continue # keeps his own hours
		part.visible = up and not (part.name == "RaftStand_parked" and Rafting.out)
		_set_solid(part, part.visible)
		var chalk := part.get_node_or_null("Chalk") as Node2D
		if chalk:
			chalk.queue_redraw()


static func _set_solid(node: Node, on: bool) -> void:
	for shape in node.find_children("*", "CollisionShape2D", true, false):
		(shape as CollisionShape2D).set_deferred("disabled", not on)


## This morning's gage on the slate, in chalk: "4.4 ft".
func _draw_chalk(on: Node2D) -> void:
	var text := "%.1f" % River.gage()
	var x := CHALK_AT.x - 9.0
	var chalk := Color("f0ead8") if River.gage() < River.TOO_HIGH else Color("f0a07a")
	for letter in text:
		for row in 7:
			for column in (CHALK[letter][row] as String).length():
				if CHALK[letter][row][column] == "1":
					on.draw_rect(Rect2(x + column, CHALK_AT.y - 7.0 + row, 1, 1), chalk)
		x += (CHALK[letter][0] as String).length() + 1


const CHALK := {
	"0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
	"1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
	"2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
	"3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
	"4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
	"5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
	"6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
	"7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
	"8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
	"9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
	".": ["0", "0", "0", "0", "0", "0", "1"],
}


func get_prompt() -> String:
	return "Rent a raft" if _hand and _hand.is_out() else "Read: Raft rental"


func interact(player: Player) -> void:
	if _hand == null or not _hand.is_out():
		var text := board_text()
		if Calendar.learn("raft_season", "posted at the raft rental", true):
			text += "\n\n(Its dates are in your calendar now.)"
		get_tree().call_group("hud", "show_info", "Raft rental", text)
		return
	_hand.attend(player)
	await Rafting.rent(player)
	_hand.at_ease()


## What the board on the counter says when nobody's behind it.
static func board_text() -> String:
	var lines := "Float the Merced to Sentinel Beach. Rafts go 10 AM to 3 PM, two or more to a raft, life jackets on. The last shuttle back is at 6 PM."
	match River.closed_reason():
		"high":
			lines += "\n\nCLOSED: the river's at %.1f feet. Rafts go once it's under %d." % [River.gage(), int(River.TOO_HIGH)]
		"storm":
			lines += "\n\nCLOSED for the storm. Rafts go again when it's past."
		_:
			lines += "\n\nThe river this morning: %.1f feet." % River.gage()
	return lines
