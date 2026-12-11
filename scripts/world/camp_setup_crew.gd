class_name CampSetupCrew
extends Node
## The High Sierra Camps' setup crew, at the camp they're putting up (World
## adds one beside CampFestivalField). After the Tioga Road opens the camps
## don't open all at once: a crew of Teamsters in brown work shirts walks
## out from Tuolumne and puts them up one after another round the loop,
## HighSierraCamps.SETUP_DAYS at each (HighSierraCamps.phase SETTING_UP), so
## the last of them opens near midsummer.
##
## In a camp that's being set up you find them at it by day (canvas going
## over the tent frames, crates off the mules, a man with a clipboard), and
## after work at a cookout round a lantern with a guitar and a cooler: they
## like to party a little. Late at night they're asleep and only the
## half-built camp is there. Each of them has a word for you (CampSetupHand).
## Invented people, a made-up crew: no real employer or union local.

## Work runs from WORK_FROM to WORK_TO, the party from WORK_TO to PARTY_TO
## (hours; after that, and before work, they're asleep).
const WORK_FROM := 7.0
const WORK_TO := 17.5
const PARTY_TO := 23.0
const CHECK_EVERY := 0.5
## Where the crew works, by CampFestivalField.spot (by the dining tent).
const SPOT_KEY := "setup"

## The crew: a name, a look (tools/npcgen/looks.gd keys, drawn at run time
## by FigurePainter), what they do at work and at the party. Brown shirts
## all round. The first is the foreman.
const BROWN := "7a5232"
const BROWN_DARK := "5a3a22"
const JEANS := "3b4660"
const BOOTS := "3a2a20"
const HANDS := [
	{"name": "Sully", "work": "clipboard", "party": "cook",
		"look": {"skin": "c8905e", "hair": "8a8a88", "beard": "mustache", "beard_color": "8a8a88",
			"hat": "cap", "hat_color": "3a3a3a", "top": BROWN, "top2": BROWN_DARK, "top_style": "shirt",
			"bottom": JEANS, "shoes": BOOTS, "belt": "2a1a10", "carry": ["notebook"]}},
	{"name": "Dutch", "work": "hammer", "party": "play",
		"look": {"skin": "e0ac7e", "hair": "c89a5a", "hat": "cowboy", "hat_color": "8a6a48",
			"top": BROWN, "top2": BROWN_DARK, "top_style": "shirt", "bottom": JEANS, "shoes": BOOTS,
			"belt": "2a1a10", "carry": ["hammer"]}},
	{"name": "Ramón", "work": "hammer", "party": "dance",
		"look": {"skin": "a8703f", "hair": "1a1410", "hair_style": "short", "bandana": "c83030",
			"top": BROWN, "top2": BROWN_DARK, "top_style": "shirt", "bottom": "4a4a52", "shoes": BOOTS,
			"belt": "2a1a10", "carry": ["hammer"]}},
	{"name": "Tiny", "work": "carry", "party": "cheer",
		"look": {"skin": "f0c8a0", "hair": "6a3a1a", "beard": "short", "beard_color": "6a3a1a",
			"hat": "beanie", "hat_color": "e07a2a", "top": BROWN, "top2": BROWN_DARK, "top_style": "shirt",
			"bottom": JEANS, "shoes": BOOTS, "belt": "2a1a10"}},
	{"name": "Boone", "work": "lift", "party": "dance",
		"look": {"skin": "7e4c2a", "hair": "1a1410", "hair_style": "short", "hat": "cap", "hat_color": "c8a860",
			"top": BROWN, "top2": BROWN_DARK, "top_style": "shirt", "bottom": "5a4a3a", "shoes": BOOTS,
			"belt": "2a1a10", "carry": ["rope"]}},
]

## What they say at work, and after it. {camp} is this camp, {next} the
## next one they're off to.
const WORK_LINES := [
	"Union break. The mules get one too.",
	"Forty tents, one mallet. Don't ask who lost the other one.",
	"Canvas goes up easy. It's the folding in fall nobody remembers.",
	"If it's square and it's standing, we built it. If it's leaning, that was the snow.",
	"Brown shirt, union card, sore back. Best summer job in the park.",
	"We turn the water on tomorrow. Stand back when we do.",
	"Every cot in {camp} came up on a mule. Every one goes back down on one in fall.",
	"The stoves winter in the stone house. Getting them back out is the workout.",
]
const PARTY_LINES := [
	"Last tent up means cookout tonight. You bring the marshmallows.",
	"We sang till midnight last camp. The marmots filed a complaint.",
	"Grab something cold out of the cooler. Tomorrow we do it all again.",
	"Every camp we finish, we celebrate. Five camps, five parties. It's in the contract. Probably.",
	"Don't tell the manager we know three songs. They'll make us play all summer.",
	"Up at six, hammering by seven. Ask me how I know.",
]
const LAST_CAMP_LINE := "{camp}'s the last of the five. Then it's back down the hill, till fall, when we come up and pull it all down again."

var site: CampSetupSite
var _region: Region
var _check := 0.0


func _world() -> Node:
	return get_parent()


func _process(delta: float) -> void:
	var world := _world()
	var region: Region = world.region if world and "region" in world else null
	if region != _region:
		_region = region
		_clear()
		refresh()
		return
	_check -= delta
	if _check <= 0.0:
		_check = CHECK_EVERY
		refresh()


## What [param camp]'s setup looks like now: "" (not being set up),
## else "<camp>:<day of setup, 1..>:<work | party | night>".
static func state_for(camp: String, hours := -1.0) -> String:
	if camp == "" or HighSierraCamps.phase(camp) != HighSierraCamps.SETTING_UP:
		return ""
	var starts := HighSierraCamps.setup_starts(camp)
	var day := _days_since(starts)
	var h := hours if hours >= 0.0 else GameClock.hour + GameClock.minute / 60.0
	var part := "night"
	if h >= WORK_FROM and h < WORK_TO:
		part = "work"
	elif h >= WORK_TO and h < PARTY_TO:
		part = "party"
	return "%s:%d:%s" % [camp, day + 1, part]


static func _days_since(at: Array) -> int:
	var today := HighSierraCamps._ordinal(GameClock.season, GameClock.day)
	return posmod(today - HighSierraCamps._ordinal(at[0], at[1]), 4 * GameClock.DAYS_PER_SEASON)


## Puts out (or changes, or takes away) the crew for the camp here.
func refresh() -> void:
	if _region == null or not is_instance_valid(_region) or not _region.is_inside_tree() or _region.indoors:
		_clear()
		return
	var camp := HighSierraCamps.camp_in(_region.region_id)
	var want := state_for(camp)
	if site and is_instance_valid(site) and site.state == want:
		return
	_clear()
	if want == "":
		return
	var at := CampFestivalField.spot(_region, camp, SPOT_KEY)
	if at == Vector2.INF:
		return
	site = CampSetupSite.new()
	_region.entities.add_child(site)
	site.setup(_region, _region.to_local(at), want)


func _clear() -> void:
	if site and is_instance_valid(site):
		site.queue_free()
	site = null


## The camp the crew goes on to after [param camp] ("" if it's the last).
static func next_camp(camp: String) -> String:
	var mine := HighSierraCamps.opens(camp)
	var best := ""
	var best_at := 1 << 30
	for other: String in HighSierraCamps.all():
		var at := HighSierraCamps.opens(other)
		var o := HighSierraCamps._ordinal(at[0], at[1])
		if o > HighSierraCamps._ordinal(mine[0], mine[1]) and o < best_at:
			best = other
			best_at = o
	return best


static func short_name(camp: String) -> String:
	var info := HighSierraCamps.info(camp)
	return str(info.get("short", info.get("name", camp.capitalize())))


## Fills {camp} and {next} in [param line].
static func fill(line: String, camp: String) -> String:
	var next := next_camp(camp)
	return line.replace("{camp}", short_name(camp)).replace("{next}", short_name(next) if next != "" else "home")


## What the foreman says: this camp's opening day and where they go next.
static func foreman_lines(camp: String) -> PackedStringArray:
	var out := PackedStringArray()
	var opens := HighSierraCamps.opening_text(HighSierraCamps.opens(camp))
	out.append("Setup crew. We're putting %s together: it opens to guests on %s, if the water lines hold." % [short_name(camp), opens])
	var next := next_camp(camp)
	if next != "":
		out.append("Then we hump it over to %s. It opens %s. One camp at a time, all the way around the loop." % [
			short_name(next), HighSierraCamps.opening_text(HighSierraCamps.opens(next))])
	else:
		out.append(fill(LAST_CAMP_LINE, camp))
	return out


## What a tent cabin says while the crew is still putting the camp up.
static func tent_text(camp: String) -> String:
	return "A bare tent frame on its platform, the canvas still rolled up beside it and the cots stacked under a tarp. The setup crew is putting %s together; it opens to guests on %s." % [
		short_name(camp), HighSierraCamps.opening_text(HighSierraCamps.opens(camp))]
