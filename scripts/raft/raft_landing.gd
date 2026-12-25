class_name RaftLanding
extends StaticBody2D
## Sentinel Beach, where the rental rafts come out: a board you can read from
## the water, and Rory Bell with a rope, there all summer while rafts are on
## the river. Use the board (or talk to Rory) for the shuttle back.

const REGION := "leidig_meadow"
const HAND := preload("res://scenes/story/extra.tscn")
const RORY := preload("res://data/characters/visitors/raft_rory.tres")
const NAME := "Rory Bell"
## In the Valley's one frame: the board's foot, where Rory waits, and where
## the rafts nose up on the sand.
const BOARD := Vector2(-1146, 1860)
const HAND_AT := Vector2(-1046, 1876)
const RAFT_AT := Vector2(-1092, 1826)
## And from there, where you and whoever came with you step out.
const YOU_GET_OUT := Vector2(-4, 62)
const THEY_GET_OUT := Vector2(-36, 66)
## Coming this near, the crew has you: rafts don't go on past here (the river
## turns narrow and rocky below).
const REACH := 170.0

var _hand: RaftHand


static func put_up(region: Region) -> void:
	var landing := RaftLanding.new()
	landing.name = "RaftLanding"
	landing.collision_mask = 0
	landing.position = BOARD - ValleyAtlas.pos(REGION)
	landing.add_child(RaftStand._picture("landing"))
	landing.add_child(RaftStand._box(Vector2(52, 8), Vector2(0, -4)))
	var use := Area2D.new()
	use.name = "Hitbox"
	use.collision_layer = 4
	use.collision_mask = 0
	use.monitoring = false
	use.add_child(RaftStand._box(Vector2(56, 30), Vector2(0, -15)))
	landing.add_child(use)
	var hand := RaftLanding.hand()
	hand.has_rope = true
	hand.name = "Extra_raft_rory"
	hand.character = RORY
	hand.position = HAND_AT - ValleyAtlas.pos(REGION)
	hand.out_from = 10 * 60
	hand.out_until = 19 * 60
	hand.seasons = [GameClock.Season.SUMMER]
	hand.facing = Vector2i.UP
	landing._hand = hand
	region.entities.add_child(landing)
	region.entities.add_child(hand)


## Somebody from the crew, to be dressed and placed.
static func hand() -> RaftHand:
	var someone := HAND.instantiate()
	someone.set_script(RaftHand)
	return someone


func _ready() -> void:
	GameClock.day_started.connect(_on_day_started)
	refresh()


func _on_day_started(_day: int, _season: int, _year: int) -> void:
	refresh()


func refresh() -> void:
	visible = GameClock.season == GameClock.Season.SUMMER
	RaftStand._set_solid(self, visible)


func get_prompt() -> String:
	return "Raft shuttle to Curry Village" if shuttle_running() else "Read: Raft take-out"


func interact(player: Player) -> void:
	if shuttle_running():
		if _hand.is_out():
			_hand.attend(player)
		await Rafting.offer_shuttle(player)
		_hand.at_ease()
		return
	get_tree().call_group("hud", "show_info", "Raft take-out",
		"Rafts come out here. Please leave the river by the sand: the banks past it are held up by their plants.\n\nThe shuttle to Curry Village runs while rafts are out. The last one's at 6 PM.")


## True while the raft crew's shuttle runs, for people who've floated down.
static func shuttle_running() -> bool:
	return GameClock.season == GameClock.Season.SUMMER and GameClock.minutes >= River.FIRST_RAFT * 60.0 \
			and GameClock.minutes < River.LAST_SHUTTLE * 60.0
