class_name RoomFixture
extends Node2D
## Something in a room you can use without it being a sign: warm your hands
## at a hearth or a stove (in winter that keeps the cold off outside for a
## while, Warmth.warm_up), look out of a window at the hour, the weather and
## the season, play a few notes on a piano, or look closely at something the
## room's dressing set out (RoomFixtures, data/park/room_dressing.json).
##
## It has no picture and nothing solid of its own: it sits on the thing it
## belongs to, with a reach the player can face. Signs and people near it win
## the prompt (interact_priority).

enum Kind { WARM, WINDOW, PIANO, LOOK }

## Below a sign's or a person's 0, so they keep the prompt where both reach.
var interact_priority := -1
var kind := Kind.LOOK
## For LOOK: the line shown, and what the prompt calls the thing.
var text := ""
var thing := ""
## For WARM: what the fire is ("hearth", "stove", "forge").
var fire := "hearth"

var _next_note := 0


## A fixture of [param kind] at [param at] (in its parent's space), with a
## reach of [param reach] standing on its foot.
static func make(fixture_kind: Kind, at: Vector2, reach: Vector2) -> RoomFixture:
	var f := RoomFixture.new()
	f.kind = fixture_kind
	f.position = at
	var area := Area2D.new()
	area.name = "Hitbox"
	area.collision_layer = 4
	area.collision_mask = 0
	area.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = reach
	shape.shape = rect
	shape.position = Vector2(0, -reach.y / 2.0)
	area.add_child(shape)
	f.add_child(area)
	return f


func _init() -> void:
	name = "Fixture"


func get_prompt() -> String:
	match kind:
		Kind.WARM:
			return "Warm your hands"
		Kind.WINDOW:
			return "Look out the window"
		Kind.PIANO:
			return "Play the %s" % (thing if thing != "" else "piano")
	return "Look at the %s" % thing if thing != "" else "Look"


func interact(_player: Player) -> void:
	match kind:
		Kind.WARM:
			_message(warm_line(fire, GameClock.season, Warmth.has_jacket()))
			Warmth.warm_up()
		Kind.WINDOW:
			_message(window_line(Sun.hour_now(), Weather.today(), GameClock.season, GameClock.is_full_moon()))
		Kind.PIANO:
			_play()
		_:
			_message(text)


func _message(line: String) -> void:
	get_tree().call_group("hud", "show_message", line)


## What warming your hands at [param fire_kind] feels like.
static func warm_line(fire_kind: String, season: int, jacket: bool) -> String:
	var at := "the forge" if fire_kind == "forge" else ("the stove" if fire_kind == "stove" else "the fire")
	if season == GameClock.Season.WINTER and not jacket:
		return "You hold your hands to %s until the cold has gone out of your fingers. It'll keep you going outside for a couple of hours." % at
	if season == GameClock.Season.WINTER:
		return "You warm your hands at %s. Outside the snow can wait a minute." % at
	if season == GameClock.Season.FALL:
		return "You warm your hands at %s. It smells of pine pitch and old smoke." % at
	return "You stand by %s a minute. It's warm enough without it, but it's nice." % at


## What you see out of a window at [param hour], in [param weather]
## (Weather.today()), in [param season].
static func window_line(hour: float, weather: Dictionary, season: int, full_moon: bool) -> String:
	var snow: float = weather.get("snow", 0.0)
	var rain: float = weather.get("rain", 0.0)
	var clouds: float = weather.get("clouds", 0.0)
	var daylight := Sun.daylight(hour)
	var golden := Sun.golden(hour)
	if snow > 0.3:
		return "Snow is coming down past the glass, slow and soft, and the trees outside have gone white."
	if rain > 0.3:
		return "Rain is running down the glass. Everything out there has gone gray and green."
	if daylight < 0.15:
		if full_moon and clouds < 0.5:
			return "A full moon over the cliffs. The meadow is bright enough to read by."
		if clouds > 0.6:
			return "Nothing out there but the dark and your own face in the glass."
		return "Stars, thick as frost, over the black line of the trees."
	if golden > 0.3:
		if hour < 12.0:
			return "Low sun on the cliffs and long blue shadows across the ground. Somebody is already heading for the trail."
		return "The last of the sun has gone gold on the rock. Down below it's already evening."
	if daylight < 0.6:
		return "The light is going blue out there, and the first lamps are coming on."
	if clouds > 0.6:
		return "Clouds low over the rim. It might rain before long."
	match season:
		GameClock.Season.SPRING:
			return "A bright spring day. The meadow is green and the creeks are loud with snowmelt."
		GameClock.Season.SUMMER:
			return "Hot and bright out there. Everyone with any sense is in the shade."
		GameClock.Season.FALL:
			return "Clear fall light. The oaks are turning, and the falls are down to a thread."
	return "Snow on the ground and a hard blue sky over it."


## Three short tunes, one after another, each a few notes.
const TUNES := ["piano_1", "piano_2", "piano_3"]
const PIANO_LINES := [
	"You pick out a few notes. Somebody across the room looks up and smiles.",
	"A little tune you half remember. The piano is a touch out of tune, which suits it.",
	"You play the only thing you know all the way through. It's short.",
]


func _play() -> void:
	var i := _next_note % TUNES.size()
	_next_note += 1
	Sound.play(TUNES[i], -6.0)
	_message(PIANO_LINES[i])
