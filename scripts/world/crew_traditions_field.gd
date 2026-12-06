class_name CrewTraditionsField
extends Node
## Puts the crews' traditions (CrewTraditions) out in the High Sierra Camp
## you're in, when they're on (World adds one beside CampFestivalField): the
## after-party round its lantern, the Fletcher Creek Classic on the sand
## flat, the sack-lunch table, the closing string at the corral, and a crew
## member waiting to walk home or waiting for you at the other end. It also
## follows a walk under way: the napkin's landmarks as you reach them, and
## the guide's dining tent when you get there.

const CHECK_EVERY := 0.5
const WALK_EVERY := 0.25
const UPS := preload("res://scripts/traditions/sandwich_screen.gd")
const PACKS := preload("res://scripts/traditions/pack_screen.gd")
const ULTIMATE := preload("res://scripts/traditions/ultimate_screen.gd")

var site: CrewTraditionSite
var _region: Region
var _check := 0.0
var _walk_check := 0.0
## An arrival talk is showing (so it isn't started twice).
var _arriving := false


func _ready() -> void:
	CrewTraditions.changed.connect(func() -> void: _check = 0.0)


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
	_walk_check -= delta
	if _walk_check <= 0.0:
		_walk_check = WALK_EVERY
		_follow_walk()


## What's on at [param camp] now, for the site: "" for nothing, else
## after:<festival>, classic, sandwiches, pack_out:<packer>,
## walk_start:<walk> or walk_end:<walk>.
static func state_for(camp: String) -> String:
	if camp == "":
		return ""
	var party := CrewTraditions.after_party_at(camp)
	if party != "":
		return "after:" + party
	if CrewTraditions.classic_on(camp):
		return "classic"
	if CrewTraditions.sandwiches_at(camp):
		return "sandwiches"
	if CrewTraditions.pack_out_at(camp):
		var packer := CrewTraditions.pack_out_packer(camp)
		if packer != "":
			return "pack_out:%s%s" % [packer, ":loaded" if CrewTraditions.did_this_year("pack_out") else ""]
	var ending := CrewTraditions.walk_ending_at(camp)
	if ending != "":
		return "walk_end:" + ending
	var starting := CrewTraditions.walk_starting_at(camp)
	if starting != "":
		return "walk_start:" + starting
	return ""


## Where each kind of site stands (CampFestivalField.spot's key).
static func spot_key(state: String) -> String:
	var kind := state.get_slice(":", 0)
	if kind == "after":
		return state.get_slice(":", 1)
	if kind in ["walk_start", "walk_end"]:
		return "crew_walk"
	return kind


## Puts out (or changes, or takes away) the site for the camp here.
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
	var at := CampFestivalField.spot(_region, camp, spot_key(want))
	if at == Vector2.INF:
		return
	site = CrewTraditionSite.new()
	_region.entities.add_child(site)
	site.setup(_region, _region.to_local(at), want, camp)


func _clear() -> void:
	if site and is_instance_valid(site):
		site.queue_free()
	site = null


# ------------------------------------------------------------- the walks

## Follows a walk under way: the napkin's next landmark, and the guide's
## dining tent at the end.
func _follow_walk() -> void:
	if _arriving or not CrewTraditions.walk_on():
		return
	var world := _world()
	var player: Player = world.player if world and "player" in world else null
	if _region == null or not is_instance_valid(_region) or player == null or not player.can_act:
		return
	var point := CrewTraditions.next_point()
	if not point.is_empty() and _region.region_id == point[0]:
		var mark := _region.get_spawn(point[1])
		if mark and mark.global_position.distance_to(player.global_position) < CrewTraditions.NEAR:
			var note := CrewTraditions.reach_point()
			get_tree().call_group("hud", "show_message", "The napkin: " + note)
			Sound.play("item_get", -10.0, 0.05)
	var w: Dictionary = CrewTraditions.WALKS[CrewTraditions.walk.id]
	if _region.region_id != HighSierraCamps.region_of(w.to):
		return
	var tent := _region.get_spawn(HighSierraCamps.marker(w.to, "dining_tent"))
	if tent and tent.global_position.distance_to(player.global_position) < CrewTraditions.ARRIVE:
		_arriving = true
		CrewTraditions.arrive()
		var guide := CrewTraditions.character_of(w.guide)
		await DialogueBox.say_to(player, CrewTraditions.arrival_lines(guide.display_name))
		_arriving = false
		_check = 0.0


# ------------------------------------------------------------- the talk

## What someone at a tradition says when you talk to them ([param hand]'s
## kind and who), and the game or the walk it starts.
static func talk(hand: CrewHand, player: Player) -> void:
	var speaker := hand.character.display_name if hand.character else hand.who
	var kind := hand.kind.get_slice(":", 0)
	var detail := hand.kind.get_slice(":", 1)
	match kind:
		"after":
			player.can_act = false
			var box := DialogueBox.open(player)
			var stay := await CrewTraditions.after_party_talk(box, detail, hand.who, speaker)
			box.close()
			player.can_act = true
			if stay:
				CrewTraditions.stay_up(detail)
			return
		"classic":
			if hand.who in ["cass", "mags"]:
				await _classic(hand, player, speaker)
				return
		"sandwiches":
			if hand.who == CrewTraditions.SANDWICHES.host:
				await _sandwiches(hand, player, speaker)
				return
		"pack_out":
			if hand.who == detail:
				await _pack_out(hand, player, speaker)
				return
		"walk_start":
			if hand.who == CrewTraditions.WALKS[detail].guide:
				player.can_act = false
				var box := DialogueBox.open(player)
				await CrewTraditions.walk_talk(box, detail, speaker)
				box.close()
				player.can_act = true
				return
		"walk_end":
			var line := CrewTraditions.after_walk_line()
			if line != "":
				await DialogueBox.say_to(player, [{"speaker": speaker, "text": line, "mood": "happy"}])
				return
	await DialogueBox.say_to(player, [{"speaker": speaker, "text": _idle_line(hand)}])


static func _idle_line(hand: CrewHand) -> String:
	var lines: Array = []
	if CrewTraditions.PEOPLE.has(hand.who):
		lines = CrewTraditions.PEOPLE[hand.who].lines
	elif hand.character:
		lines = Array(hand.character.idle_lines)
	if hand.kind == "classic":
		lines = ["Highlanders against Lowlanders. First to five, or whoever's ahead when the cook rings for dinner prep.",
			"Barefoot on the sand flat. Stay off the meadow, or the ranger plays for the other side."]
	if lines.is_empty():
		return "Morning."
	return lines[(GameClock.day + hand.who.length()) % lines.size()]


## Opens a game [param screen] over the world and waits for it; the clock
## stops while it's up and moves on by the minutes it took.
static func _play(player: Player, screen: CanvasLayer) -> Array:
	var was_paused := GameClock.paused
	GameClock.paused = true
	player.get_tree().root.add_child(screen)
	ScreenWipe.attach(screen)
	var result: Array = await screen.finished
	GameClock.paused = was_paused
	var spent := int(screen.call("minutes"))
	if spent > 0:
		GameClock.advance_minutes(spent)
	return result


static func _classic(hand: CrewHand, player: Player, speaker: String) -> void:
	player.can_act = false
	var box := DialogueBox.open(player)
	var home: String = "merced_lake" if hand.who == "cass" else "vogelsang"
	await box.say([
		{"speaker": speaker, "text": "The Fletcher Creek Classic! Merced Lake against Vogelsang, every summer, on the sand flat. The Golden Ladle hangs in the winner's kitchen for a year.", "mood": "happy"},
		{"speaker": speaker, "text": "Four a side, first to five, and we stop when the cook rings for dinner prep. Each crew's a player short. Want in?"},
	])
	var names: Dictionary = CrewTraditions.CLASSIC.names
	var options := ["Play for %s (Merced Lake)" % (names.merced_lake as String).capitalize(),
		"Play for %s (Vogelsang)" % (names.vogelsang as String).capitalize(), "Just watch"]
	var pick := await box.choose("Which side?", options, speaker, [], [], 0 if home == "merced_lake" else 1)
	box.close()
	if pick < 0 or pick > 1:
		player.can_act = true
		return
	var side := "merced_lake" if pick == 0 else "vogelsang"
	var screen: UltimateScreen = ULTIMATE.new()
	screen.setup(side)
	var result := await _play(player, screen)
	var text := CrewTraditions.finish_classic(side, bool(result[0]))
	await DialogueBox.say_to(player, [{"speaker": "", "text": text}])
	player.can_act = true


static func _sandwiches(_hand: CrewHand, player: Player, speaker: String) -> void:
	player.can_act = false
	var box := DialogueBox.open(player)
	await box.say([
		{"speaker": speaker, "text": "Oh, thank goodness, hands. Wash up, apron on, grass skirt optional.", "mood": "happy"},
		{"speaker": speaker, "text": "Tickets are on the rail from last night's dinner. Bread, filling, extra, into the bag with their name on it. The bell's at half past seven."},
	])
	var pick := await box.choose("The tickets flutter on the rail.", ["Make lunches", "Not now"], speaker)
	box.close()
	if pick != 0:
		player.can_act = true
		return
	var screen: SandwichScreen = UPS.new()
	screen.setup(GameClock.minutes, CrewTraditions.SANDWICHES.hours[1])
	var result := await _play(player, screen)
	var text := CrewTraditions.finish_sandwiches(int(result[0]), int(result[1]))
	await DialogueBox.say_to(player, [{"speaker": speaker, "text": text, "mood": "happy"}])
	player.can_act = true


static func _pack_out(_hand: CrewHand, player: Player, speaker: String) -> void:
	player.can_act = false
	var box := DialogueBox.open(player)
	if CrewTraditions.did_this_year("pack_out"):
		await box.say([{"speaker": speaker, "text": "That's every mule loaded and riding even. Go get some sleep. Or don't, I'm not your mother.", "mood": "happy"}])
		box.close()
		player.can_act = true
		return
	await box.say([
		{"speaker": speaker, "text": "Long night, huh? It's always the night before closing. The whole camp rides out on these five, so the loads had better ride even or they roll by noon.", "mood": "happy"},
		{"speaker": speaker, "text": "Every side within a few pounds of the other, and nobody over a hundred and fifty. The scale's on the rail. Give me a hand?"},
	])
	var pick := await box.choose("Five mules stand at the hitch rail, sawbucks on, waiting.", ["Load the string", "In a minute"], speaker)
	box.close()
	if pick != 0:
		player.can_act = true
		return
	var screen: PackScreen = PACKS.new()
	screen.setup(GameClock.year)
	var result := await _play(player, screen)
	if bool(result[0]):
		await DialogueBox.say_to(player, [{"speaker": speaker, "text": CrewTraditions.finish_pack_out(), "mood": "happy"}])
	else:
		await DialogueBox.say_to(player, [{"speaker": speaker, "text": "No hurry. They'll stand there all morning. Mules are good at that."}])
	player.can_act = true
