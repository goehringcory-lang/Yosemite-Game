class_name RiverTalk
extends RefCounted
## What people say on the river (data/raft/talk.json): whoever's in the raft
## with you, the other rafts, and Rory at the landing.

const PATH := "res://data/raft/talk.json"
## Hit this many things on the way down and you've been soaked.
const SOAKED := 5

static var _data := {}
## The last pick from each list, so the same line isn't said twice running.
static var _last := {}


static func _load() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


## One of the lines in [param lines], not the one said last time.
static func _pick(key: String, lines: Array) -> String:
	if lines.is_empty():
		return ""
	var at := randi() % lines.size()
	if lines.size() > 1 and _last.get(key, -1) == at:
		at = (at + 1) % lines.size()
	_last[key] = at
	return lines[at]


## What [param who] (a mate's character id) says about [param kind].
static func line(who: String, kind: String) -> String:
	return _pick(who + kind, _load().mates.get(who, {}).get(kind, []))


## Every line of [param kind], in order.
static func lines(who: String, kind: String) -> Array:
	return _load().mates.get(who, {}).get(kind, [])


## About where you are (River.places).
static func place(who: String, id: String) -> String:
	return _load().mates.get(who, {}).get("places", {}).get(id, "")


## About what's in sight: an animal of the field log, "trout" or "hat".
static func saw(who: String, id: String) -> String:
	return _load().mates.get(who, {}).get("saw", {}).get(id, "")


## What the people in another raft call out.
static func raft(pair: String, kind: String) -> String:
	return _pick(pair + kind, _load().rafts.get(pair, {}).get(kind, []))


## About something off the bottom (RiverGlint.IDS): "got", as you come up with
## it, or "rory", at the landing.
static func lost(id: String, kind: String) -> String:
	return _load().lost.get(id, {}).get(kind, "")


static func rory(kind: String) -> String:
	return _pick("rory" + kind, _load().rory.get(kind, []))


## On the sand at Sentinel Beach: Rory, then whoever came with you, about how
## it went.
static func landing(with: String, trip: Dictionary, floats: int) -> Array:
	var out := []
	if floats <= 1:
		for text: String in _load().rory.first:
			out.append({"speaker": RaftLanding.NAME, "text": text})
	else:
		out.append({"speaker": RaftLanding.NAME, "text": rory("again")})
	if with != "":
		var bumps := int(trip.get("bumps", 0))
		var how := "clean" if bumps == 0 else ("wet" if bumps >= SOAKED else "plain")
		out.append({"speaker": Rafting.MATES[with].name, "text": _load().mates[with].done[how]})
	return out
