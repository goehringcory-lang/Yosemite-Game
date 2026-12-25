class_name WelcomeRanger
extends NPC
## Ranger Rosa Delgado, at the desk of the Valley Welcome Center: you can
## ask her about nearly anything. She helps you pick a hike and shows it on
## the desk's map screen (HikePlanner), tells you the day's weather, roads,
## falls and events, answers visitors' questions by subject, sets common
## mistakes straight, and hands over the Yosemite Guide. What she knows comes
## from WelcomeDesk. An invented character who gives no quests and keeps no
## hearts; that you've met is kept with the heard beats, so it's saved.

const MET := "welcome_ranger:met"
const SPEAKER := "Ranger Rosa Delgado"
## How far over the counter you can talk to her from (pixels past her feet).
const OVER_THE_COUNTER := 66.0

const HELLOS := [
	"Spring's the time for the falls. What can I help you with?",
	"Good to see you. Get out early today, before the heat. What can I help you with?",
	"Quiet season. My favorite, don't tell the others. What can I help you with?",
	"Come in, get warm. What can I help you with?",
]
const TIMES := [["An hour or so", "hour"], ["Half a day", "half"], ["All day", "day"]]
const SIGHTS := [["Waterfalls", "falls"], ["Big views", "views"], ["Lakes and meadows", "lakes"], ["Giant sequoias", "trees"], ["Surprise me", ""]]

var _asked_last := {}


func _ready() -> void:
	super()
	# she stands behind the counter, so you talk to her across it
	var shape := get_node_or_null("Hitbox/Shape") as CollisionShape2D
	if shape:
		var reach := RectangleShape2D.new()
		reach.size = Vector2(72, 44.0 + OVER_THE_COUNTER)
		shape.shape = reach
		shape.position = Vector2(0, (OVER_THE_COUNTER - 44.0) / 2.0)


func interact(player: Player) -> void:
	if _talking:
		return
	_talking = true
	velocity = Vector2.ZERO
	_face(player.global_position - global_position)
	_update_frame(false)
	_hop()
	player.can_act = false
	var box := DialogueBox.open(player)
	if not MET in QuestLog.heard_beats:
		QuestLog.heard_beats.append(MET)
		await box.say(_lines([
			["Welcome to Yosemite! I'm Rosa. I've worked this desk for eleven summers.", "happy"],
			["Ask me anything. Trails, bears, rocks, where the bathroom is. I've heard it all, and I like all of it."],
			["And if you want a hike, I'll put it up on the map for you."],
		]))
	else:
		await box.say(_lines([[HELLOS[GameClock.season], "happy"]]))
	await _desk(box, player)
	if is_instance_valid(box):
		box.close()
	player.can_act = true
	_talking = false
	talked_to.emit()


func _lines(lines: Array) -> Array:
	return lines.map(func(l: Array) -> Dictionary:
		var line := {"speaker": SPEAKER, "text": l[0]}
		if l.size() > 1:
			line["mood"] = l[1]
		return line)


## The desk's menu, until you say you're all set.
func _desk(box: DialogueBox, player: Player) -> void:
	var cursor := 0
	while true:
		var options := ["Help me plan a hike", "Show me the park map", "I have a question", "What's it like out there today?",
			"What's going on in the park?", "Can I have a Yosemite Guide?", "That's all, thanks"]
		var pick := await box.choose("What would you like to know?", options, SPEAKER, [], [], cursor)
		match pick:
			0:
				await _plan(box, player)
			1:
				await _show_map(box, player, [])
			2:
				await _subjects(box)
			3:
				var today: Array = []
				for line in WelcomeDesk.weather_lines():
					today.append([line])
				today.append([WelcomeDesk.falls_line()])
				for line in ParkGuide.roads_lines():
					today.append([line])
				await box.say(_lines(today))
			4:
				var on := WelcomeDesk.events()
				await box.say(_lines(Array(on).map(func(e: String) -> Array: return [e]) if not on.is_empty() \
						else [["Nothing on the board today. That leaves the whole park."]]))
			5:
				await _guide(box, player)
			_:
				await box.say(_lines([["Have a good one. Drink your water, and come back and tell me about it.", "happy"]]))
				return
		cursor = pick


## Two questions, then a few hikes picked out on the map.
func _plan(box: DialogueBox, player: Player) -> void:
	var time := await box.choose("Happy to. How much time do you have?", TIMES.map(func(t: Array) -> String: return t[0]), SPEAKER)
	if time < 0:
		return
	var sight := await box.choose("And what would you most like to see?", SIGHTS.map(func(s: Array) -> String: return s[0]), SPEAKER)
	if sight < 0:
		return
	var picks := WelcomeDesk.suggest(TIMES[time][1], SIGHTS[sight][1])
	if picks.is_empty():
		await box.say(_lines([["Snow has that all shut for now. Let me show you what else there is.", "sad"]]))
	else:
		var first: Dictionary = picks[0]
		await box.say(_lines([["I'd start with %s. Here, look at the screen." % _in_speech(first.name), "happy"]]))
	await _show_map(box, player, picks)


## "Top of Vernal Fall (Mist Trail)" reads as "the top of Vernal Fall".
static func _in_speech(hike_name: String) -> String:
	var said := hike_name.get_slice(" (", 0)
	for start in ["Top of ", "Vernal Fall footbridge", "Glacier Point overlook", "Tuolumne Grove", "Merced Grove", "Big Trees", "Grizzly Giant",
			"Guardians", "Four Mile", "Panorama", "Snow Creek", "Cook's Meadow Loop"]:
		if said.begins_with(start):
			return "the " + (said if not said.begins_with("Top") else "t" + said.substr(1))
	return said


func _show_map(box: DialogueBox, player: Player, picks: Array) -> void:
	box.visible = false
	var view := HikePlanner.open(player, picks)
	await view.closed
	# the planner gives the player back; the talk isn't over
	player.can_act = false
	box.visible = true
	if view.marked.is_empty():
		return
	await box.say(_lines([["Good choice. I've marked the trailhead on your map.", "happy"], [str(view.marked.tip)]]))


func _guide(box: DialogueBox, player: Player) -> void:
	await box.say(_lines([["Here you go, hot off the press. Roads, dates, what's in bloom.", "happy"]]))
	box.visible = false
	var view := GuideView.open(player, ParkGuide.read())
	await view.closed
	player.can_act = false
	box.visible = true


func _subjects(box: DialogueBox) -> void:
	var all := WelcomeDesk.subjects()
	var cursor := 0
	while true:
		var names: Array = all.map(func(s: Dictionary) -> String: return s.name)
		names.append_array(["What do people get wrong?", "Tell me something good", "Something else"])
		var pick := await box.choose("Sure. What about?", names, SPEAKER, [], [], cursor)
		if pick < 0 or pick == names.size() - 1:
			return
		cursor = pick
		if pick < all.size():
			await _questions(box, all[pick])
		elif pick == all.size():
			await _myths(box)
		else:
			var subject: Dictionary = all[1 + _rng.randi() % (all.size() - 1)]
			var q: Dictionary = subject.questions[_rng.randi() % subject.questions.size()]
			await box.say(_lines([["People ask me this one: \"%s\"" % q.q]]))
			await _answer(box, q)


func _questions(box: DialogueBox, subject: Dictionary) -> void:
	var questions: Array = subject.questions
	while true:
		var options: Array = questions.map(func(q: Dictionary) -> String: return q.q)
		options.append("Ask about something else")
		var pick := await box.choose("What would you like to know?", options, SPEAKER, [], [], int(_asked_last.get(subject.id, 0)))
		if pick < 0 or pick == questions.size():
			return
		_asked_last[subject.id] = pick
		await _answer(box, questions[pick])


## The answer, more if you want it, and a question back to take outside.
func _answer(box: DialogueBox, q: Dictionary) -> void:
	await box.say(_lines([[q.a]]))
	var more := str(q.get("more", ""))
	if more != "" and await box.choose("Want to hear a little more?", ["Tell me more", "That answers it"], SPEAKER) == 0:
		await box.say(_lines([[more]]))
	if str(q.get("back", "")) != "":
		await box.say(_lines([[q.back, "thinking"]]))


func _myths(box: DialogueBox) -> void:
	var myths := WelcomeDesk.myths()
	while true:
		var options: Array = myths.map(func(m: Dictionary) -> String: return m.claim)
		options.append("Ask about something else")
		var pick := await box.choose("Oh, I collect these. Which have you heard?", options, SPEAKER, [], [], int(_asked_last.get("myths", 0)))
		if pick < 0 or pick == myths.size():
			return
		_asked_last["myths"] = pick
		var m: Dictionary = myths[pick]
		await box.say(_lines([["%s." % str(m.verdict).trim_suffix("."), "thinking"], [m.why]]))
