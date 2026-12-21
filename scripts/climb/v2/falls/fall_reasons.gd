class_name FallReasons
extends RefCounted
## Why you fell, in plain words (falls and the partner): a headline, what to
## do about it, and what the gear did. The partner says it their own way; this
## is the version that stays on the card while you hang, so nobody has to
## catch a line of speech to learn from a fall. It never shows a number the
## climb keeps hidden: gear is judged only once a fall has tested it.

## cause -> [what happened, what to try].
const WHY := {
	"feet": ["Your feet cut loose.", "Shift your hips or find a better stance until the ring turns white."],
	"strain": ["The reach was too long.", "Step your feet up, or move your hips under the hold first."],
	"hold": ["Your fingers slid off a small hold.", "Small holds want fresh arms and good feet."],
	"pump": ["Your forearms gave out.", "Shake out sooner, on a jug, a jam or a ledge."],
	"wet": ["The rock was wet.", "Jugs and jams stay sticky. Slopers and smears don't."],
	"sequence": ["The crux wants another sequence.", "Try the other hand first, or set your feet before you reach."],
	"dyno": ["You came up short on the jump.", "Sink your hips lower, then go."],
	"fear": ["Fear shook you off.", "You passed a place for gear. Protect it and your legs calm down."],
	"friction": ["Your feet skated off the slab.", "Take a shorter step. Stand up tall first, then reach."],
	"loose": ["The hold came off in your hand.", "Pull straight down on loose rock, or go around it."],
	"bridge": ["The snow bridge gave way.", "Cross it in fewer, longer steps, and don't stop on it."],
}
## What a risky move is about to do to you, for the word beside its ring.
const WARNING := {
	"feet": "feet may cut", "strain": "too stretched", "hold": "tiny hold", "pump": "arms going",
	"wet": "slick", "sequence": "awkward", "dyno": "a big throw", "fear": "shaking",
	"friction": "feet may skate", "loose": "loose", "bridge": "sagging",
}


## [headline, advice] for [param cause] ("" if nothing in particular).
static func why(cause: String) -> Array:
	return WHY.get(cause, ["You came off.", "Look it over and go again."])


static func warning(cause: String) -> String:
	return WARNING.get(cause, "shaky")


## What the gear did, a line each: every piece that went and why, then what
## held. [param f] is falls' last_fall note.
static func gear_lines(f: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for row: Dictionary in f.get("gear", []):
		var name := _cap(str(row.get("name", "piece")))
		if bool(row.get("unclipped", false)):
			out.append("%s unclipped: the gate faced your fall." % name)
		else:
			out.append("%s ripped: %s." % [name, str(row.get("why", "it was a poor fit"))])
	if str(f.get("lands_on", "")) == "ledge":
		out.append("The ledge stopped you.")
	elif bool(f.get("hard", false)):
		out.append("Your partner ran back to keep you off the ground.")
	elif str(f.get("caught_kind", "")) in ["cam", "nut", "sling", "pin"]:
		out.append("%s held." % _cap(str(f.get("caught_name", "the piece"))))
	return out


## Why [param p] ripped, now that it has: what was wrong with the placement,
## or the fall being too much for a fair one.
static func why_ripped(p: V2Piece, quality: float) -> String:
	if p == null:
		return "it was a poor fit"
	if p.kind == &"pin":
		return "old and rusty"
	if p.tags.has("tipped"):
		return "too small for the crack"
	if p.tags.has("shallow"):
		return "not deep enough"
	if p.tags.has("stretched"):
		return "too stretched to bite"
	if p.tags.has("walked"):
		return "it had walked"
	if quality >= FallsTuning.GOOD:
		return "a fair piece, but a very big fall"
	if quality >= FallsTuning.WALKED:
		return "not seated well enough for that fall"
	return "it was barely holding"


static func _cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)
