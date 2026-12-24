class_name SlackDares
extends RefCounted
## What the climbers watching at Camp 4 bet you can't do: a dare for a walk, a
## can of King Cobra on it. Each line has its own, taken in order, and each one
## pays once. A dare has nothing to do with the score or the medals. It's a
## reason to go back and walk a line another way.
##
##   dares.offer("camp4")      # picks one for this walk, or none are left
##   dares.see(event, state)   # every SlacklineState event; true if that did it

## What a won bet pays.
const STAKE := "king_cobra"
## "say" is what they call out, "text" how the card puts it. The rest says what
## does it: "stick" a pose (its id) held till it sticks, "land" a jump landed,
## "from" and "to" how far along (0..1), "ride" that many swings ridden, "gust"
## a gust ridden out steady; "cross" means reaching the far tree with any of
## "back" (facing the way you came), "clean" (no big wobble) and "kept" (a pose
## kept on the way).
const DARES := {
	"short": [
		{"id": "knee", "say": "Bet you a Cobra: drop a knee, then finish!", "text": "Drop a knee, then walk it", "cross": true, "kept": "drop_knee"},
		{"id": "clean", "say": "Bet you a Cobra: across with no wobble!", "text": "Cross without a big wobble", "cross": true, "clean": true},
		{"id": "back", "say": "Bet you a Cobra: finish it backwards!", "text": "Finish it backwards", "cross": true, "back": true},
	],
	"camp4": [
		{"id": "tree", "say": "Bet you a Cobra: tree pose past halfway!", "text": "Tree pose past halfway", "stick": "foot_plant", "from": 0.5},
		{"id": "sit", "say": "Bet you a Cobra: sit down in the middle!", "text": "Sit down in the middle", "stick": "sit", "from": 0.4, "to": 0.6},
		{"id": "ride", "say": "Bet you a Cobra: ride five big swings!", "text": "Ride five big swings", "ride": 5},
		{"id": "hands", "say": "Bet you a Cobra: a handstand up there!", "text": "Stick a handstand", "stick": "handstand"},
	],
	"long": [
		{"id": "gust", "say": "Bet you a Cobra: don't wobble in a gust!", "text": "Ride out a gust steady", "gust": true},
		{"id": "spin", "say": "Bet you a Cobra: jump right round up there!", "text": "Land a Jump 180", "land": "jump_turn"},
		{"id": "buddha", "say": "Bet you a Cobra: cross-legged past halfway!", "text": "Buddha sit past halfway", "stick": "buddha", "from": 0.5},
		{"id": "back", "say": "Bet you a Cobra: finish it backwards!", "text": "Finish it backwards", "cross": true, "back": true},
	],
}

## The dare on this walk (an entry of DARES), or empty, and whether it's won.
var dare: Dictionary = {}
var won := false
var _line := ""


static func key(line_id: String, id: String) -> String:
	return "slackline_dare_%s_%s" % [line_id, id]


## How many of [param line_id]'s dares have ever been won, and how many it has.
static func count(line_id: String) -> Vector2i:
	var list: Array = DARES.get(line_id, [])
	return Vector2i(list.filter(func(d: Dictionary) -> bool: return Perks.stat(key(line_id, d.id)) > 0).size(), list.size())


## Picks the dare for a walk on [param line_id]: the first not won yet.
func offer(line_id: String) -> void:
	_line = line_id
	won = false
	dare = {}
	for d: Dictionary in DARES.get(line_id, []):
		if Perks.stat(key(line_id, d.id)) == 0:
			dare = d
			return


## Looks at one event of the walk. True if it just won the bet.
func see(e: Dictionary, s: SlacklineState) -> bool:
	if dare.is_empty() or won:
		return false
	var there: bool = s.progress >= float(dare.get("from", 0.0)) and s.progress <= float(dare.get("to", 1.0))
	match str(e.kind):
		"stuck":
			won = there and str(dare.get("stick", "")) == str(e.id)
		"trick":
			won = there and str(dare.get("land", "")) == str(e.id)
		"ride":
			won = dare.has("ride") and int(e.count) >= int(dare.ride)
		"gust_over":
			won = dare.has("gust") and bool(e.steady)
		"walked":
			won = dare.get("cross", false) and (not dare.get("back", false) or s.facing < 0) \
				and (not dare.get("clean", false) or s.wobbles == 0) and (not dare.has("kept") or s.landed.has(dare.kept))
	return won


## Marks the dare as won for good.
func keep() -> void:
	Perks.note(key(_line, dare.id))
