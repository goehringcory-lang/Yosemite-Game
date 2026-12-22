class_name RockFeel
extends RefCounted
## The rock's own rules: what makes one route climb unlike another beyond its
## holds. A pitch plan marks where each applies (wall/README.md, "The rock's
## own rules"); this works out what it does to a move. Everything here is pure
## except [method grabbed], [method rested] and [method fell], which RouteWall
## calls as the climb goes on.
##
##   friction   Snake Dike, the Apron, Swan Slab: the feet hold you, not the
##              hands. Short, tall steps are nearly free; a long reach skates.
##   loose      Royal Arches, Higher Cathedral Spire: the biggest holds are
##              the rotten ones. Pulled straight down they stay; pulled out or
##              strained on, they snap off and you go with them.
##   bridge     the Lyell Glacier's snow bridges bear only so many moves, one
##              fewer once the sun has softened them: cross in long steps and
##              don't stop to rest.
##   sun        snow turns to slush after noon and every step costs more gas.
##   hollow     the Boot Flake rings like a drum: gear behind it is poor.
##
## Each shows on the move as a tag ("rock:skate"...) before you commit, so the
## ring turns amber and says why, the same as an insecure stance.

const SKATE := "rock:skate"
const FRICTION := "rock:friction"
const SNAP := "rock:snap"
const LOOSE := "rock:loose"
const SAG := "rock:sag"
const SLUSH := "rock:slush"
## Tags that mean the move may come off because of the rock.
const WARNINGS := [SNAP, SAG, SKATE]
const WORDS := {SNAP: "it'll snap: get under it", SAG: "the bridge is going",
	SKATE: "too long a step", LOOSE: "loose, but it'll hold"}

# --- friction
## A reach up to this (share of full span) is a small step on good friction;
## a zone's "grip" (0..1, default 0.5) moves it by +-GRIP_REACH.
const STEP_REACH := 0.74
const GRIP_REACH := 0.1
const SKATE_RISK := 0.06
const SKATE_PER_REACH := 1.1
## Wet friction is worse by this much of the wetness.
const SKATE_WET := 1.0
## Small steps with the weight on the feet: the arms hardly work.
const FRICTION_PUMP := 0.5

# --- loose rock
## A loose hold stays if it's pulled within this of straight down (the dot of
## the pull with the way the body hangs) and the move isn't strained.
const TRUE_PULL := 0.8
const LOOSE_STRAIN := 0.3
## Down on the wall, where y goes up (Vector2.DOWN is a screen's down).
const DOWN := Vector2(0, -1)
const SNAP_RISK := 0.55

# --- snow
const BRIDGE_BEARS := 4
const SAG_RISK := 0.3
const SOFT_HOUR := 12.0
const SLUSH_GAS := 1.7


static func _zone(session: ClimbSession, pos: Vector2, kind: StringName) -> V2Zone:
	var found := session.wall.zones_at(pos, kind)
	return found[0] if not found.is_empty() else null


static func hour(session: ClimbSession) -> float:
	return fposmod(float(session.start_minutes + session.minutes) / 60.0, 24.0)


## True once the sun has been on the snow long enough to soften it.
static func soft_snow(session: ClimbSession) -> bool:
	var h := hour(session)
	return h >= SOFT_HOUR and h < 20.0


## The longest reach that still sticks in friction [param z].
static func step_limit(z: V2Zone) -> float:
	return STEP_REACH + GRIP_REACH * (float(z.data.get("grip", 0.5)) - 0.5) * 2.0


## Moves snow bridge [param z] bears now, before it starts to go.
static func bears(session: ClimbSession, z: V2Zone) -> int:
	return maxi(2, int(z.data.get("bears", BRIDGE_BEARS)) - (1 if soft_snow(session) else 0))


## Moves already made on snow bridge [param z] since the last fall.
static func crossed(session: ClimbSession, z: V2Zone) -> int:
	return int((session.notes.get(&"wall", {}) as Dictionary).get("bridge:" + z.id, 0))


## Marks [param move] (just solved by the body) with what the rock does to it.
static func mark(session: ClimbSession, move: V2Move) -> void:
	if not move.valid or session.wall == null or move.has_tag("reposition"):
		return
	var h := session.wall.hold(move.hold_id)
	if h == null:
		return
	if h.has_tag("loose"):
		var hang := move.hip - h.pos
		var true_pull := hang.length() > 0.05 and hang.normalized().dot(DOWN) >= TRUE_PULL
		move.tags.append(LOOSE if true_pull and move.strain <= LOOSE_STRAIN and not move.has_tag("lunge") and not move.has_tag("dyno") else SNAP)
	if h.kind != &"stance" and not h.has_tag("anchor"):
		var f := _zone(session, h.pos, &"friction")
		if f:
			move.tags.append(SKATE if move.reach > step_limit(f) else FRICTION)
	var b := _zone(session, h.pos, &"bridge")
	if b and crossed(session, b) >= bears(session, b):
		move.tags.append(SAG)
	var s := _zone(session, h.pos, &"sun")
	if s and h.has_tag("axe") and soft_snow(session):
		move.tags.append(SLUSH)


## The chance [param move] comes off because of the rock, by cause.
static func causes(session: ClimbSession, move: V2Move) -> Dictionary:
	var out := {}
	if move.has_tag(SNAP):
		out[&"loose"] = SNAP_RISK
	if move.has_tag(SKATE):
		var h := session.wall.hold(move.hold_id)
		var z := _zone(session, h.pos, &"friction") if h else null
		if z:
			var wet := session.mods.wet if session.mods else 0.0
			out[&"friction"] = (SKATE_RISK + SKATE_PER_REACH * maxf(0.0, move.reach - step_limit(z))) * (1.0 + SKATE_WET * wet)
	if move.has_tag(SAG):
		var h := session.wall.hold(move.hold_id)
		var z := _zone(session, h.pos, &"bridge") if h else null
		if z:
			out[&"bridge"] = SAG_RISK * float(1 + crossed(session, z) - bears(session, z))
	return out


static func pump_mult(move: V2Move) -> float:
	return FRICTION_PUMP if move.has_tag(FRICTION) else 1.0


static func gas_mult(move: V2Move) -> float:
	return SLUSH_GAS if move.has_tag(SLUSH) else 1.0


## The words under the aimed hold for the rock's part in [param move], or "".
static func words(move: V2Move) -> String:
	if move == null or not move.valid:
		return ""
	for tag: String in WORDS:
		if move.has_tag(tag):
			return WORDS[tag]
	return ""


static func warns(move: V2Move) -> bool:
	return move != null and WARNINGS.any(func(t: String) -> bool: return move.has_tag(t))


# ---------------------------------------------------------------- as you climb

## A move was made: a snow bridge has carried you once more.
static func grabbed(session: ClimbSession, move: V2Move) -> void:
	if move.has_tag("reposition"):
		return
	var h := session.wall.hold(move.hold_id) if session.wall else null
	if h:
		_weigh(session, h.pos)


## Shaking out on a snow bridge weighs on it like a move does.
static func rested(session: ClimbSession) -> void:
	if session.wall == null or session.pose == null:
		return
	for hand: StringName in [&"lh", &"rh"]:
		var l: V2Limb = session.pose.limb(hand)
		if l.kind == &"hold" and _zone(session, l.pos, &"bridge"):
			_weigh(session, l.pos)
			return


static func _weigh(session: ClimbSession, pos: Vector2) -> void:
	var b := _zone(session, pos, &"bridge")
	if b:
		session.note(&"wall")["bridge:" + b.id] = crossed(session, b) + 1


## You came off: the partner finds a fresh line over the snow bridges, and if
## a loose hold ([param hold_id]) snapped, it's gone for good. The wall always
## has a way up without its loose holds (WallBuilder adds them last).
static func fell(session: ClimbSession, cause: String, hold_id: String) -> void:
	var n := session.note(&"wall")
	for key: String in n.keys():
		if key.begins_with("bridge:"):
			n.erase(key)
	var h := session.wall.hold(hold_id) if session.wall else null
	if cause != "loose" or h == null or not h.has_tag("loose"):
		return
	h.hand = false
	h.foot = false
	h.tags.append("broken")
