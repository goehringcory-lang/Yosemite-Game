class_name NPC
extends CharacterBody2D
## A person the player can talk to. What they say comes from QuestLog, based
## on their quests and the player's progress. Visitors just chat.
##
## Place NPCs in a story overlay (scenes/story/content/<region>.tscn). Set
## [member spot] to a marker name so they follow the map if it's regenerated,
## and [member wander_radius] to let them stroll around it.

## Seconds a walking step takes (CharacterSheet.WALK shows two frames a step).
const FRAME_TIME := 0.18

@export var character: CharacterData
## Named spot in the region (a Marker2D in Markers or the generated Spawns) to
## start at. Empty keeps the position set in the scene.
@export var spot: String
## Offset from [member spot], so several people can share one.
@export var offset := Vector2.ZERO
## How far they stroll from where they start. 0 = stays put.
@export var wander_radius := 0.0
@export var walk_speed := 32.0
## For someone who moves house during the story (CharacterData.early_home):
## which of their two homes this node stands at. They're only here while
## they live here.
@export_enum("Always", "Early home", "Later home") var stays := 0
## Only here while a quest is on one step, as "quest_id:step index" (the
## chef waiting under the carved oak while you walk out to meet him).
@export var only_on_step := ""
## Away while a quest is on one step, as "quest_id:step index" (the chef's
## out of his kitchen then).
@export var away_on_step := ""
## Only here while the High Sierra Camps are open (Cobble, on crew at Glen
## Aulin through the summer and into early fall).
@export var only_while_camps_open := false
## Only here when the winter rangers' day has them in this region
## (WinterRangers): one of these stands at each place they ski to.
@export var on_winter_rounds := false
## Gone for the winter (a visitor up at Glacier Point: WinterRim).
@export var not_in_winter := false
## Never strolls, whatever the hour (the crowd in the Guardian's cave).
@export var stands_still := false
## A day, as Stardew Valley's villagers keep one: stops like "9:00 plaza",
## each a time and a spot in this region, in order. They walk to each stop
## by the open ground (WalkGrid) when its time comes and stroll about it
## until the next. The first stop is home: a visitor comes out of it in the
## morning and walks back to it to go in at night; someone with quests stays
## out, standing at it overnight, and should be back at [member spot]
## through the middle of the day so the Journal's "where to find them" holds.
## Empty keeps them about [member spot] all day.
@export var timetable: PackedStringArray
## Someone who trades as well as talks (Greg, with his flies): after what
## they have to say, their offers come up, as a Vendor's do. Only while
## there's something on offer.
@export var shop: ShopData
## Lines said instead of the usual talk (quests, news and all), for a scene
## like the supper after the finale (GuardianFeast). Empty for the usual.
var say_instead := PackedStringArray()

## Sent when a conversation with them ends.
signal talked_to

var facing := Vector2i.DOWN
var _home := Vector2.ZERO
var _target := Vector2.ZERO
var _wait := 0.0
var _walk_time := 0.0
var _stuck_time := 0.0
var _talking := false
var _sprite: Sprite2D
var _rng := RandomNumberGenerator.new()
## The "!" or "?" over their head.
var quest_marker: QuestMarker
## Visitors keep hours (see is_out): out of doors by day, home at night.
var _out := true
var _routine_check := 0.0
## The timetable as [minutes, spot] pairs, and the stop they're keeping.
var _stops: Array = []
var _stop := -1
## The turning points still to walk through on the way to a stop.
var _route := PackedVector2Array()
## Where their region was when _home, _target and _route were set. Those
## are world positions, and World moves regions about: a seam lays one
## beside the region you're in, and moves the one behind you as you cross.
var _region_at := Vector2.ZERO
## The region that was in, so a move to another area (a Traveler's
## hand_over) starts afresh there rather than counting as the region moving.
var _region_of: Region
var _heading_home := false
## Walking pace between stops (tests speed it up).
var travel_speed := TRAVEL_SPEED
## Life while standing about (see _idle_life): the emote last shown in this
## conversation, the day a friend was last greeted, a breath, a glance about.
var _last_emote := ""
var _greeted_day := -1
var _glance := 0.0
var _glance_back := Vector2i.ZERO
var _doze := 0.0
## What the sprite shows (see _show_frame): walking or not, a wave held for
## a moment, their mouth going while their line is up, eyes shut dozing,
## and the seconds they've been about (for blinking).
var _walking := false
var _pose_col := -1
var _pose_left := 0.0
var _speaking := 0.0
var _dozing := false
var _clock := 0.0
var _name_hash := 0
var _home_at := HOME_FROM
var _rain_stay := false
var _region_dirty := true
var _world: Node
## The region whose routine (Routines) they keep, "" for none; which of its
## days holds today, and the date it was picked on.
var _routine_region := ""
var _day_kind := ""
var _routine_date := -1
## The clock at the last routine check, to catch a jump (a night's sleep, a
## trip) and put them where the new hour has them.
var _checked_minutes := -1
## The frame somebody last set off on (see _may_set_off).
static var _set_off_frame := -1
## False until their first look at the clock, which puts them properly at
## their stop: when they're made, the doors laid over the region after them
## (and their doorsteps, see _off_doorsteps) aren't there yet.
var _settled := false
## The region's doorsteps, looked up on the first stroll (see roam_radius).
var _stroll_steps := PackedVector2Array()
var _last_jump := 0
## What they bump into when not walking between stops. On the way (by the
## walk grid's open ground) they pass through people, and you through them,
## rather than jam in a crowd at a door or stand in a doorway you come out of.
var _rest_mask := 0
var _passing := false
## How far they've stepped off the line of their walk for someone in the way.
var _swing := Vector2.ZERO
## Looking at you while you stand near (see _notice_player).
var _noticing := false
var _notice_check := 0.0
var _noticed_at := -1000.0
var _rest_facing := Vector2i.ZERO
var _nod := 0.0
## Bits of business (IdleHabits) still to play: [[col, seconds], ...].
var _beats: Array = []
## Sitting on the ground (by a fire, on a porch, over a meal: see
## _wants_seat), and the moment spent getting down or up (CROUCH shows).
var _seated := false
var _sit_shift := 0.0
var _seat_check := 0.0
## Carrying a box on the way to work (IdleHabits.HAULERS).
var _hauling := false
## Whether a winter ranger was here at the last look, and which region this is.
var _on_rounds_here := true
var _rounds_at := ""
## A stroke of the axe landing: the figure dips a pixel for a moment.
var _impact := 0.0
var _glances := 0
## A chat with someone standing beside them (see _chat).
var _chat_with: NPC
var _chat_lead := false
var _chat_turns := 0
var _chat_turn_left := 0.0
var _chat_check := 0.0
var _chat_rest := 0.0

## Visitors head home between these hours (each at their own time) and come
## back out in the morning; on a rainy day about half of them stay in.
const HOME_FROM := 20.0
const HOME_SPREAD := 2.0
const OUT_FROM := 7.0
## People with quests keep a day of their own close to their spot, so you can
## always find them: at their post first thing, strolling about it through
## the middle of the day (up to STROLL px), staying nearer in the evening, and
## standing at it again overnight.
const STROLL := 72.0
## How fast people walk between stops (pixels a second): a purposeful walk,
## quicker than a stroll, slower than the player.
const TRAVEL_SPEED := 56.0
## Minutes the clock can move between two looks before it counts as a jump
## (see _keep_up).
const JUMP_MINUTES := 30
## Every NPC (and so every traveler and passer), for stepping round each other.
const WALKERS := "npc_walkers"
## How much longer than the other way a walking direction must be on its axis
## before they turn to it, so a diagonal walk doesn't flip left-right-left.
const TURN_LEAN := 1.35
## On the way they pass through people, but step aside for someone who stands
## (or walks) just ahead rather than go straight through them: how near
## (px) counts as in the way, how far (px) they'll swing off the line, and
## how fast they swing, as a fraction of their pace.
const SIDESTEP_NEAR := 15.0
const SIDESTEP_MAX := 7.0
const SIDESTEP_PACE := 0.6
## A jump this long (a night's sleep, a long trip) puts them at their stop
## even in sight: you weren't watching the hours go by.
const LONG_JUMP := 120
## How far people keep from a doorstep when they stop by a building.
const KEEP_OFF_DOOR := 52.0
const DOORSTEP_DEPTH := 80.0
## A friend (this many hearts or more) waves when you walk up, once a day,
## from within GREET_REACH px.
const GREET_HEARTS := 1
const GREET_REACH := 88.0
## Standing about: a blink every few seconds (CharacterSheet.blinking), and
## a look round every GLANCE_MIN to GLANCE_MAX seconds for GLANCE_HOLD.
const GLANCE_MIN := 5.0
const GLANCE_MAX := 11.0
const GLANCE_HOLD := 1.4
## People with quests doze on their feet late at night: "Zzz" every DOZE s.
const DOZE := 6.0
## Anyone standing about turns to look at you once you're this close, and
## looks away again once you're past the farther mark (so they don't flick
## back and forth at the edge).
const NOTICE_REACH := 56.0
const NOTICE_LEAVE := 72.0
## How often (seconds) they check where you are.
const NOTICE_EVERY := 0.2
## A first look (a nod, or a hop from someone with an errand) comes again only
## after this long.
const NOTICE_AGAIN := 20.0
const NOD_TIME := 0.2
## Business (IdleHabits) comes after this many glances round.
const GLANCES_PER_HABIT := 3
## Two people standing this close chat with each other now and then.
const CHAT_REACH := 48.0
## Only near enough to you to be seen.
const CHAT_SEEN := 260.0
const CHAT_EVERY := 2.0
const CHAT_TURN := 1.6
const CHAT_TURNS_MIN := 3
const CHAT_TURNS_MAX := 5
const CHAT_REST := 45.0
## What they show while chatting: no words, so nothing new is written for
## anyone.
const CHAT_EMOTES := ["thinking", "glad", "question", "glad", "thinking", "sparkle"]
## A friend's wave lasts this long; their mouth moves this long a letter of
## their line (within TALK_MIN and TALK_MAX), opening and closing TALK_FPS
## times a second.
const WAVE_TIME := 0.8
const TALK_PER_LETTER := 0.04
const TALK_MIN := 0.6
const TALK_MAX := 2.6
const TALK_FPS := 7.0
## What they sit down for, and how long getting down (or up) takes.
const SEATS := ["fire", "porch", "meal"]
const SIT_SHIFT := 0.16
## Snow lying deeper than this keeps them standing round the fire.
const SIT_SNOW := 0.3
const IMPACT_TIME := 0.08


func _notification(what: int) -> void:
	if what == NOTIFICATION_PARENTED or what == NOTIFICATION_ENTER_TREE:
		_region_dirty = true


func _ready() -> void:
	add_to_group(Footprints.GROUP)
	add_to_group(WALKERS)
	_name_hash = hash(name)
	_home_at = HOME_FROM + float(absi(_name_hash) % 100) / 100.0 * HOME_SPREAD
	_rain_stay = absi(hash(name + "rain")) % 2 == 0
	var home_region := _find_region()
	_region_of = home_region
	_region_dirty = false
	if spot != "":
		var marker: Marker2D = home_region.get_spawn(spot) if home_region else null
		if marker:
			global_position = marker.global_position + offset
		else:
			push_warning("%s: no spot named '%s'" % [name, spot])
	_home = global_position
	_target = _home
	_region_at = home_region.global_position if home_region else Vector2.ZERO
	_rng.seed = _name_hash
	_wait = _rng.randf_range(0.5, 3.0)
	_stops = parse_timetable(timetable)
	# The main cast's days are kept in data/park/routines.json.
	if character and home_region and Routines.has(character.id, home_region.region_id):
		_routine_region = home_region.region_id
		timetable = PackedStringArray(Routines.data()[character.id][_routine_region].get("day", []))
		_pick_day()
	if not _stops.is_empty():
		# Start the day where the timetable has them now.
		_stop = stop_index(GameClock.minutes)
		# (not snapped to the walk grid yet: the map's bodies may not be in
		# the physics space until the next frame)
		var at: Variant = _spot_position(_stops[_stop][1] if is_out() else _stops[0][1], false)
		if at != null:
			global_position = at
			_home = at
			_target = at
		_checked_minutes = GameClock.minutes
	# Wanderers (and quest givers, who stroll by day) bump into the map
	# (layer 1) and the player (layer 2).
	collision_mask = 3 if wander_radius > 0.0 or not _stops.is_empty() or (character and not character.visitor) else 0
	# dust (and prints in the snow) under their feet as they go
	var feet := Footfall.new()
	feet.quiet = true
	add_child(feet)
	# drawn gliding between physics ticks, like the player
	add_child(SmoothMotion.new())
	if character and character.sprite_sheet:
		_sprite = Sprite2D.new()
		CharacterSheet.setup(_sprite, character.sprite_sheet)
		_sprite.offset = Vector2(0, -22)
		add_child(_sprite)
		# what they have with them: a mug, a book, gear set down at work
		if ActivityProps.enabled:
			add_child(ActivityProps.new())
	_update_frame(false)
	queue_redraw()
	# The crowd in the Guardian's cave came to see you, not to hand out errands.
	if character and not character.visitor and not stands_still:
		quest_marker = QuestMarker.new(character.id)
		add_child(quest_marker)
	if _comes_and_goes():
		QuestLog.changed.connect(_refresh_stay)
		if only_while_camps_open or not_in_winter or (character and character.winters_at_early_home):
			GameClock.day_started.connect(_refresh_stay.unbind(3))
		if on_winter_rounds:
			GameClock.time_changed.connect(_refresh_rounds.unbind(2))
		if character and Rafting.MATES.has(character.id):
			Rafting.changed.connect(_refresh_stay)
		_refresh_stay()
	# someone from the past may pass away once their stories are done, and
	# leave a gravestone here instead (Memorials)
	if character and Memorials.can_pass(character.id):
		Memorials.changed.connect(_refresh_stay)
		if Memorials.is_gone(character.id):
			_refresh_stay()
	add_to_group("talkers")
	add_to_group("photo_subjects")
	_glance = _rng.randf_range(GLANCE_MIN, GLANCE_MAX)
	_doze = _rng.randf_range(0.0, DOZE)
	# spread everyone's checks over the frames
	_notice_check = float(absi(_name_hash) % 100) / 100.0 * NOTICE_EVERY
	_chat_check = float(absi(_name_hash) % 100) / 100.0 * CHAT_EVERY
	_chat_rest = _rng.randf_range(0.0, CHAT_REST * 0.5)


## What a camera pointed this way sees (Photos): them, if they're about.
func photo_subjects() -> Array:
	if character == null or not is_visible_in_tree():
		return []
	return [{"kind": "person", "id": character.id, "name": character.display_name, "at": global_position + Vector2(0, -16)}]


## A line of a conversation was just shown (DialogueBox.say). If it's theirs,
## they show how it feels over their head: "!" when surprised, a note when
## glad, a drop when it's hard to say (Emote.for_line), never the same one
## twice running.
func on_line(speaker: String, text: String, mood: String) -> void:
	if not _talking or character == null or speaker != character.display_name:
		return
	_speaking = clampf(text.length() * TALK_PER_LETTER, TALK_MIN, TALK_MAX)
	var kind := Emote.for_line(text, mood)
	if kind != "" and kind != _last_emote:
		Emote.pop(self, kind)
		_last_emote = kind


## Standing about, people aren't statues: they blink, glance round now and
## then, wave to a friend walking up (once a day), and doze late at night.
func _idle_life(delta: float) -> void:
	_clock += delta
	if _speaking > 0.0:
		_speaking = maxf(_speaking - delta, 0.0)
	if _pose_left > 0.0:
		_pose_left = maxf(_pose_left - delta, 0.0)
		if _pose_left == 0.0 and not _beats.is_empty():
			_next_beat()
	if _nod > 0.0:
		_nod = maxf(_nod - delta, 0.0)
		if _nod == 0.0 and _sprite:
			_sprite.position.y = 0.0
	if _impact > 0.0:
		_impact = maxf(_impact - delta, 0.0)
		if _impact == 0.0 and _sprite:
			_sprite.position.y = 0.0
	_sit_shift = maxf(_sit_shift - delta, 0.0)
	_chat_rest = maxf(_chat_rest - delta, 0.0)
	if _sprite == null or not visible:
		return
	var standing := velocity == Vector2.ZERO and _route.is_empty()
	if standing:
		_walking = false
	_seat_check -= delta
	if _seat_check <= 0.0 or (_seated and (not standing or _talking)):
		_seat_check = 0.5
		_set_seated(_wants_seat(standing))
	_show_frame()
	if _talking:
		return
	var dozing_now := character != null and not character.visitor and not stands_still \
		and (is_dozing_hour() or activity() == "bed")
	_dozing = standing and dozing_now
	if not standing:
		_glance_back = Vector2i.ZERO
		_noticing = false
		_beats.clear()
		_end_chat()
		return
	if _greet_friend():
		return
	if not _dozing and _notice_player(delta):
		return
	if _chat_with != null:
		_chat(delta)
		return
	if not _dozing:
		_look_for_chat(delta)
	_glance -= delta
	if _glance <= 0.0:
		if _glance_back != Vector2i.ZERO:
			facing = _glance_back
			_glance_back = Vector2i.ZERO
			_glance = _rng.randf_range(GLANCE_MIN, GLANCE_MAX)
			_glances += 1
			var gear := _gear()
			var every := 1 if gear != null else GLANCES_PER_HABIT
			if _glances % every == 0 and not _dozing and not _seated and _pose_left == 0.0 and character:
				_beats = Routines.beats_for(activity(), _rng)
				if _beats.is_empty():
					_beats = IdleHabits.beats_for(character.id, _rng)
				if IdleHabits.needs_gear(_beats):
					if gear == null:
						_beats = [IdleHabits.STRETCH[0].duplicate()]
					else:
						# turned to the block or the pot while they work it
						_glance_back = facing
						_face(gear.global_position - global_position)
						_glance = _beats_time() + 0.4
				_next_beat()
		else:
			_glance_back = facing
			var turns: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]
			turns.erase(facing)
			facing = turns[_rng.randi() % turns.size()]
			_glance = GLANCE_HOLD
		_update_frame(false)
	if dozing_now:
		_doze -= delta
		if _doze <= 0.0:
			_doze = DOZE
			Emote.ambient(self, "sleep")


## Plays the next of [member _beats] (a column and how long it shows).
func _next_beat() -> void:
	if _beats.is_empty():
		return
	var beat: Array = _beats.pop_front()
	_pose_col = int(beat[0])
	_pose_left = float(beat[1])
	if _pose_col == CharacterSheet.Col.CHOP_DOWN:
		# the stroke lands: a dip, chips off the block and its knock
		_impact = IMPACT_TIME
		if _sprite:
			_sprite.position.y = 1.0
		var props := get_node_or_null("ActivityProps") as ActivityProps
		if props:
			props.chop()
	_show_frame()


## True while they keep their post (always, for people who stand about a
## spot; Travelers only at a stop of their day).
func at_post() -> bool:
	return true


## Where their gear (ActivityProps) goes beside: their spot.
func gear_base() -> Vector2:
	return _home


## Seconds the business still to play takes.
func _beats_time() -> float:
	var total := _pose_left
	for beat: Array in _beats:
		total += float(beat[1])
	return total


## The gear set out at their post (a chopping block, a pot) if it's out now.
func _gear() -> Node2D:
	var props := get_node_or_null("ActivityProps") as ActivityProps
	if props == null:
		return null
	var prop := props.ground_prop()
	if prop != ActivityProps.Prop.CAMP_POT and prop != ActivityProps.Prop.CHOP_BLOCK:
		return null
	return props.ground_sprite()


## True if they'd sit down on the ground now: standing about at a fire, on a
## porch or over a meal (SEATS), not talking with you, not in snow by a
## fire, with the pose on their sheet. The reviewed Native characters keep
## to what was reviewed: they stand.
func _wants_seat(standing: bool) -> bool:
	if not standing or _talking or character == null or _sprite == null:
		return false
	if character.id in IdleHabits.REVIEWED or not CharacterSheet.has_acted(_sprite.texture):
		return false
	var doing := activity()
	if doing not in SEATS:
		return false
	if doing != "porch" and _region_of != null and not _region_of.indoors \
			and Seasons.snow_now(-1.0, _region_of.region_id) > SIT_SNOW:
		return false
	return true


## Sits down (or gets up), crouching on the way for a moment.
func _set_seated(seated: bool) -> void:
	if seated == _seated:
		return
	_seated = seated
	# getting up to talk to you is quick: no crouch then
	_sit_shift = SIT_SHIFT if seated or not _talking else 0.0
	_beats.clear()
	_pose_left = 0.0


## You, or null where there's no world (a test).
func _the_player() -> Node2D:
	if not is_instance_valid(_world):
		_world = get_tree().get_first_node_in_group("world")
	return _world.player if _world and "player" in _world else null


## You, if you're about and free to wander (not in a conversation or a
## scene), else null.
func _free_player() -> Node2D:
	var player := _the_player()
	if player == null or ("can_act" in player and not player.can_act):
		return null
	return player


## Standing about, they turn to look at you as you come near and follow you
## with their eyes while you're close, then turn back to what they were
## looking at once you go. The first look (once in a while) is a nod, or a
## hop from someone with an errand for you. True while they're looking.
func _notice_player(delta: float) -> bool:
	_notice_check -= delta
	if _notice_check > 0.0:
		return _noticing
	_notice_check = NOTICE_EVERY
	var player := _free_player()
	var reach := NOTICE_LEAVE if _noticing else NOTICE_REACH
	var near := player != null and player.global_position.distance_squared_to(global_position) <= reach * reach
	if near and not _noticing:
		_noticing = true
		# back to where they faced before any glance round
		_rest_facing = _glance_back if _glance_back != Vector2i.ZERO else facing
		_glance_back = Vector2i.ZERO
		_beats.clear()
		_end_chat()
		_look_at(player.global_position - global_position, true)
		if _clock - _noticed_at >= NOTICE_AGAIN:
			_noticed_at = _clock
			_first_look()
	elif near:
		_look_at(player.global_position - global_position, false)
	elif _noticing:
		_noticing = false
		facing = _rest_facing
		_update_frame(false)
	return _noticing


## Turns to look along [param direction]. Unless [param snap], they keep
## facing the way they are until you're clearly round the other side, so
## walking past them on a slant doesn't make them flick back and forth.
func _look_at(direction: Vector2, snap: bool) -> void:
	var across := absf(direction.x)
	var along := absf(direction.y)
	var sideways := facing == Vector2i.LEFT or facing == Vector2i.RIGHT
	var before := facing
	if snap:
		_face(direction)
	elif sideways and along > across * 1.3:
		facing = Vector2i.DOWN if direction.y > 0 else Vector2i.UP
	elif not sideways and across > along * 1.3:
		facing = Vector2i.RIGHT if direction.x > 0 else Vector2i.LEFT
	elif sideways:
		facing = Vector2i.RIGHT if direction.x > 0 else Vector2i.LEFT
	else:
		facing = Vector2i.DOWN if direction.y > 0 else Vector2i.UP
	if facing != before:
		_update_frame(false)


## The first look as you come up: someone with an errand for you hops, and
## anyone else gives a little nod.
func _first_look() -> void:
	if quest_marker and quest_marker.marker != "":
		_hop()
		return
	_nod = NOD_TIME
	if _sprite:
		_sprite.position.y = 1.0
	_show_frame()


## Looks now and then for someone standing close by to chat with: they turn
## to each other and take turns, their mouths going and a bubble now and
## then (no words). Only in sight of you.
func _look_for_chat(delta: float) -> void:
	_chat_check -= delta
	if _chat_check > 0.0 or _chat_rest > 0.0 or character == null:
		return
	_chat_check = CHAT_EVERY
	var player := _free_player()
	if player == null or player.global_position.distance_squared_to(global_position) > CHAT_SEEN * CHAT_SEEN:
		return
	for node in get_tree().get_nodes_in_group("talkers"):
		var other := node as NPC
		if other == null or other == self or not other.can_chat() or Region.staged(other):
			continue
		if other.global_position.distance_squared_to(global_position) > CHAT_REACH * CHAT_REACH:
			continue
		_start_chat(other)
		return


## True if they're standing about and free for a chat.
func can_chat() -> bool:
	return character != null and visible and _sprite != null and not _talking and not _noticing \
			and _chat_with == null and _chat_rest <= 0.0 and velocity == Vector2.ZERO and _route.is_empty() \
			and not _dozing and _pose_left == 0.0


func _start_chat(other: NPC) -> void:
	_chat_with = other
	_chat_lead = true
	_chat_turns = _rng.randi_range(CHAT_TURNS_MIN, CHAT_TURNS_MAX)
	_chat_turn_left = 0.0
	other._chat_with = self
	other._chat_lead = false
	for person: NPC in [self, other]:
		person._rest_facing = person._glance_back if person._glance_back != Vector2i.ZERO else person.facing
		person._glance_back = Vector2i.ZERO
		person._beats.clear()
	_face(other.global_position - global_position)
	other._face(global_position - other.global_position)
	_update_frame(false)
	other._update_frame(false)


## One step of a chat (the one who started it keeps the turns).
func _chat(delta: float) -> void:
	if not is_instance_valid(_chat_with) or _chat_with._chat_with != self:
		_end_chat()
		return
	if not _chat_lead:
		return
	_chat_turn_left -= delta
	if _chat_turn_left > 0.0:
		return
	if _chat_turns <= 0:
		_end_chat()
		return
	_chat_turns -= 1
	_chat_turn_left = CHAT_TURN
	# turns go back and forth, starting with whoever began it
	var speaker: NPC = self if _chat_turns % 2 == 0 else _chat_with
	speaker._speaking = CHAT_TURN * 0.7
	if _rng.randf() < 0.6:
		Emote.ambient(speaker, CHAT_EMOTES[_rng.randi() % CHAT_EMOTES.size()])


## Ends a chat on both sides: each turns back the way they were facing and
## rests a while before the next.
func _end_chat() -> void:
	var other := _chat_with
	_chat_with = null
	if other == null:
		return
	for person: NPC in [self, other]:
		if not is_instance_valid(person):
			continue
		if person._chat_with == self or person == self:
			person._chat_with = null
			person._chat_rest = CHAT_REST
			if person._rest_facing != Vector2i.ZERO and not person._noticing and not person._talking:
				person.facing = person._rest_facing
			person._update_frame(false)


## True late at night, when people with quests nod off at their spot.
static func is_dozing_hour() -> bool:
	var hour := GameClock.minutes / 60.0
	return hour >= 23.0 or hour < 5.0


## A friend walking up gets a wave, once a day: they turn to you and a note
## pops up. True if they waved just now.
func _greet_friend() -> bool:
	if character == null or character.visitor or stands_still or is_dozing_hour():
		return false
	var today := Friendship.today()
	if _greeted_day == today or Friendship.hearts(character.id) < GREET_HEARTS:
		return false
	var player := _the_player()
	if player == null or player.global_position.distance_squared_to(global_position) > GREET_REACH * GREET_REACH:
		return false
	_greeted_day = today
	if not _noticing:
		_rest_facing = _glance_back if _glance_back != Vector2i.ZERO else facing
	_glance_back = Vector2i.ZERO
	_face(player.global_position - global_position)
	_update_frame(false)
	if character.id not in IdleHabits.REVIEWED and CharacterSheet.has_acted(_sprite.texture):
		# a hand up, waved
		_beats = IdleHabits.WAVE.duplicate(true)
		_next_beat()
	else:
		_pose_col = CharacterSheet.Col.ARMS_UP
		_pose_left = WAVE_TIME
	_noticing = true
	_noticed_at = _clock
	_end_chat()
	Emote.ambient(self, "heart" if Friendship.hearts(character.id) >= 3 else "glad")
	return true


## True if the story moves them about (see [member stays], [member only_on_step]
## and [member away_on_step]), or they'd come rafting with you.
func _comes_and_goes() -> bool:
	return stays != 0 or only_on_step != "" or away_on_step != "" or only_while_camps_open or on_winter_rounds or not_in_winter \
			or (character != null and character.winters_at_early_home) \
			or (character != null and Rafting.MATES.has(character.id))


## True while this node is where the person is now (see [member stays],
## [member only_on_step] and [member away_on_step]), and they haven't passed
## away (Memorials).
func is_here() -> bool:
	if character == null:
		return true
	if Memorials.is_gone(character.id):
		return false
	if only_on_step != "" and not _on_step(only_on_step):
		return false
	if away_on_step != "" and _on_step(away_on_step):
		return false
	if only_while_camps_open and not HighSierraCamps.is_open(_camp_here()):
		return false
	if not_in_winter and GameClock.season == GameClock.Season.WINTER:
		return false
	if on_winter_rounds and _rounds_region() != WinterRangers.region_now():
		return false
	if Rafting.has_along(character.id):
		return false
	if stays == 0:
		return true
	return character.at_early_home(QuestLog.is_completed) == (stays == 1)


## True while any quest step in [param quest_step] ("quest_id:step index", or
## several separated by commas) is active on that step.
static func _on_step(quest_step: String) -> bool:
	for entry in quest_step.split(",", false):
		var parts := entry.strip_edges().split(":")
		if parts.size() == 2 and QuestLog.active.get(parts[0], -1) == int(parts[1]):
			return true
	return false


## Shows or hides them as they move between their two homes. Never in the
## middle of a conversation: they finish talking first.
func _refresh_stay() -> void:
	if _talking:
		return
	var here := is_here()
	_on_rounds_here = here
	if on_winter_rounds and here:
		modulate.a = 1.0
	visible = here
	set_deferred("collision_layer", 1 if here else 0)
	var hitbox := get_node_or_null("Hitbox") as Area2D
	if hitbox:
		hitbox.set_deferred("monitorable", here)


## Back from a region World kept aside: where they are may have changed since.
func _enter_tree() -> void:
	if is_node_ready() and _comes_and_goes():
		_refresh_stay()


## The winter rangers set off and come home by the clock (WinterRangers):
## they fade out or in, as visitors do, rather than blink.
func _refresh_rounds() -> void:
	if _talking or is_here() == _on_rounds_here:
		return
	_on_rounds_here = is_here()
	_set_out(_on_rounds_here)


## The region this node stands in, asked once.
func _rounds_region() -> String:
	if _rounds_at == "":
		var region := _find_region()
		_rounds_at = region.region_id if region else ""
	return _rounds_at


func _process(delta: float) -> void:
	_idle_life(delta)
	_routine_check -= delta
	# a jump of the clock is seen at once, not at the next look
	if _checked_minutes >= 0 and _jump_size() > JUMP_MINUTES:
		_routine_check = 0.0
	# Visitors keep hours; people with quests keep a timetable if they have
	# one (always out: they stand at their first stop overnight).
	if _routine_check > 0.0 or character == null or (not character.visitor and _stops.is_empty()):
		return
	_routine_check = 0.5
	_follow_region()
	if not _talking and not _stops.is_empty():
		_keep_up()
	var out := is_out()
	if _stops.is_empty():
		if out != _out and not _talking:
			_set_out(out)
		return
	if _talking:
		return
	if not out and _out and not _heading_home:
		# home time: walk back to the first stop, then go in (see _arrive)
		if _may_set_off():
			_heading_home = true
			_go_to(_stops[0][1])
	elif out and _out and _heading_home:
		# the clock's gone back (a test, or a load) before they got home
		_heading_home = false
		_stop = -1
	elif out and not _out:
		# morning: out of the door at home
		_heading_home = false
		var home: Variant = _spot_position(_stops[0][1])
		if home != null:
			global_position = home
		_stop = -1
		_set_out(true)
	if out and not _heading_home:
		var now := stop_index(GameClock.minutes)
		if now != _stop and _may_set_off():
			_stop = now
			_go_to(_stops[now][1])


## One person sets off a frame, and the rest look again the next: finding the
## way there takes a few ms, and on the hour half the people of a town go
## somewhere at once. And nobody does while where they can walk is still being
## worked out (WalkGrid.warm: the area was laid out just now).
func _may_set_off() -> bool:
	var region := _find_region()
	if _set_off_frame == Engine.get_process_frames() or region and WalkGrid.warming(region):
		_routine_check = 0.0
		return false
	_set_off_frame = Engine.get_process_frames()
	return true


## A new day may be a wet one or a festival (Routines): today's stops then.
## And when the clock has jumped (a night's sleep, a trip, the time set in a
## test), they're put straight at the stop the new hour has them at rather
## than walking there in front of you.
func _keep_up() -> void:
	_last_jump = _jump_size() if _checked_minutes >= 0 else 0
	var jumped := _last_jump > JUMP_MINUTES
	_checked_minutes = GameClock.minutes
	if _routine_region != "" and _date_key() != _routine_date:
		var kind := _day_kind
		_pick_day()
		jumped = jumped or kind != _day_kind
	var first := not _settled
	_settled = true
	if first and _stop >= 0 and _stop < _stops.size() and _stops[_stop][1] != spot and _route.is_empty():
		jumped = true
	elif not jumped or (_on_screen() and _last_jump < LONG_JUMP):
		return
	if (character and character.visitor and not _out) or _heading_home:
		return
	_stop = stop_index(GameClock.minutes)
	# (the first time, only off a doorstep: the walk grid can wait till they
	# walk, rather than be built while the area is still coming in)
	var at: Variant = _spot_position(_stops[_stop][1], not first)
	if at == null:
		return
	# (you may be standing just there)
	if not first:
		_go_through()
	global_position = at
	_home = at
	_target = at
	_route = PackedVector2Array()
	velocity = Vector2.ZERO
	_face_stop()
	_update_frame(false)


## Round a fire or at an evening program they face the middle of it, so a
## ring of them reads as gathered, not standing about.
func _face_stop() -> void:
	if _stops.is_empty() or _heading_home or not ActivityProps.enabled:
		return
	var stop: Array = _stops[stop_index(GameClock.minutes)]
	var spot_name: String = stop[1]
	if not (spot_name.contains("fire") or spot_name == "amphitheater"):
		return
	var region := _find_region()
	var marker: Marker2D = region.get_spawn(spot_name) if region else null
	if marker and marker.global_position.distance_squared_to(global_position) > 4.0:
		_face(marker.global_position - global_position)
		_glance_back = Vector2i.ZERO


## True if you can see them now (then they walk, rather than appear).
func _on_screen() -> bool:
	if not is_visible_in_tree() or get_viewport() == null:
		return false
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	return view.grow(32.0).has_point(global_position)


## Minutes the clock has moved since the last look, either way round the
## day (a jump from 11 PM to 1 AM is two hours).
func _jump_size() -> int:
	var moved := absi(GameClock.minutes - _checked_minutes)
	return mini(moved, 24 * 60 - moved)


## Today's stops from their routine (Routines.stops_for).
func _pick_day() -> void:
	_routine_date = _date_key()
	_day_kind = Routines.day_kind(character.id, _routine_region)
	_stops = Routines.stops_of(character.id, _routine_region, _day_kind)
	_stop = -1


static func _date_key() -> int:
	return (GameClock.year * 4 + GameClock.season) * 64 + GameClock.day


## What they're doing at the stop they're at (Routines.ACTIVITIES): "" when
## walking between stops or keeping no timetable.
func activity() -> String:
	if _stops.is_empty() or not _route.is_empty() or _heading_home:
		return ""
	var stop: Array = _stops[stop_index(GameClock.minutes)]
	return str(stop[2]) if stop.size() > 2 else ""


## [param lines] ("9:00 plaza", "13:30 pool_side", "19:30 camp_4_fire fire")
## as [minutes, spot, activity] in time order (activity is "" when the line
## names none; see Routines.ACTIVITIES). Lines that don't read are skipped with a warning.
static func parse_timetable(lines: PackedStringArray) -> Array:
	var stops := []
	for line in lines:
		var parts := line.strip_edges().split(" ", false)
		var clock := parts[0].split(":") if parts.size() == 2 or parts.size() == 3 else PackedStringArray()
		if clock.size() != 2 or not clock[0].is_valid_int() or not clock[1].is_valid_int():
			push_warning("timetable: can't read '%s'" % line)
			continue
		stops.append([int(clock[0]) * 60 + int(clock[1]), parts[1], parts[2] if parts.size() == 3 else ""])
	stops.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return stops


## Which stop of the timetable holds at [param minutes] past midnight: the
## last one begun, or before the day's first stop, last night's (the last).
func stop_index(minutes: int) -> int:
	return maxi(Routines.stop_at(_stops, minutes), 0)


## Where this person stands at [param spot_name]: the marker, moved a little
## their own way so people sharing a stop don't stand in one another, onto
## open ground. Null if the region has no such spot.
func _spot_position(spot_name: String, snap := true) -> Variant:
	var region := _find_region()
	var marker: Marker2D = region.get_spawn(spot_name) if region else null
	if marker == null:
		push_warning("%s: no spot named '%s'" % [name, spot_name])
		return null
	# round a fire or an evening program, a ring of them, not a huddle
	var ring := 40.0 if spot_name.contains("fire") or spot_name == "amphitheater" else 20.0
	var nudge := Vector2.from_angle(float(absi(hash(name + spot_name)) % 628) / 100.0) * ring
	# at their own spot they stand just where the scene puts them
	if spot_name == spot:
		nudge = offset
	var at := marker.global_position + nudge
	# never on a doorstep, in the way of the door
	if spot_name != spot:
		at = _off_doorsteps(region, at)
	if snap:
		at = WalkGrid.of(region).nearest_open(at)
		# (the open ground nearest may be back on the step)
		if spot_name != spot and _off_doorsteps(region, at) != at:
			at = WalkGrid.of(region).nearest_open(_off_doorsteps(region, _off_doorsteps(region, at)))
	return at


## [param at], moved to one side if it's in front of a building's door
## (BuildingDoor, or a RegionDoor such as the Village's story doors), so
## nobody stands in the way of it.
static func _off_doorsteps(region: Region, at: Vector2) -> Vector2:
	return _off_steps(_doorsteps_of(region), at)


## Where the doors of [param region] are, in global pixels: a building's
## door, or a story door laid over the map (the Village's Museum and Welcome
## Center), whose step you come out onto.
static func _doorsteps_of(region: Region) -> PackedVector2Array:
	# (from the doors' own group: looking through the thousand nodes of an area
	# for them was 5-20 ms, whenever somebody there set off)
	var doors: Array[Node] = []
	if region.is_inside_tree():
		doors = region.get_tree().get_nodes_in_group(RegionDoor.GROUP).filter(func(door: Node) -> bool: return region.is_ancestor_of(door))
	else:
		doors = region.find_children("*", "RegionDoor", true, false)
	# the buildings' first, then every one, so a spot moved off one step onto
	# another's is moved off that too
	var steps := PackedVector2Array()
	for door: Node2D in doors:
		if door is BuildingDoor:
			steps.append(door.global_position)
	for door: Node2D in doors:
		steps.append(door.global_position)
	return steps


## [param at], moved to one side of any of [param steps] it's in front of.
static func _off_steps(steps: PackedVector2Array, at: Vector2) -> Vector2:
	for step in steps:
		var dx := at.x - step.x
		if absf(dx) < KEEP_OFF_DOOR and at.y > step.y - 16.0 and at.y < step.y + DOORSTEP_DEPTH:
			var side := signf(dx) if absf(dx) > 1.0 else 1.0
			at.x = step.x + side * (KEEP_OFF_DOOR + absf(dx) * 0.5)
	return at


## Sets off for [param spot_name] by the open ground.
func _go_to(spot_name: String) -> void:
	var at: Variant = _spot_position(spot_name)
	if at == null:
		return
	_home = at
	_target = at
	_route = WalkGrid.of(_find_region()).route(global_position, at)
	if _route.is_empty():
		_route = PackedVector2Array([at])
	_stuck_time = 0.0
	_wait = 0.0
	_hauling = _hauls_to(spot_name)


## True if they carry a box on the way to [param spot_name]: a hauler
## (IdleHabits.HAULERS) going about their work in the working day (not to a
## meal, a fire or a porch).
func _hauls_to(spot_name: String) -> bool:
	if character == null or _sprite == null or not CharacterSheet.has_acted(_sprite.texture):
		return false
	if not IdleHabits.is_hauler(character.id) or _heading_home:
		return false
	if GameClock.minutes < 7 * 60 or GameClock.minutes >= 18 * 60:
		return false
	for stop: Array in _stops:
		if stop[1] == spot_name:
			return stop.size() < 3 or str(stop[2]) in ["work", ""]
	return false


## The end of a walk: at a stop they stroll about it; at home time they go in.
func _arrive() -> void:
	velocity = Vector2.ZERO
	if _hauling:
		# the box set down
		_hauling = false
		_pose_col = CharacterSheet.Col.CROUCH
		_pose_left = 0.35
	_face_stop()
	_update_frame(false)
	_wait = _rng.randf_range(1.0, 4.0)
	if _heading_home:
		_set_out(false)


## True while walking between stops.
func is_travelling() -> bool:
	return not _route.is_empty()


## True when this visitor is about: from OUT_FROM until their own hour
## between HOME_FROM and HOME_FROM + HOME_SPREAD, and not kept in by rain.
func is_out() -> bool:
	if character == null or not character.visitor:
		return true
	var hour := GameClock.minutes / 60.0
	if hour >= _home_at or hour < OUT_FROM:
		return false
	return not (_rain_stay and Weather.today().rain > 0.4)


## Fades them away (home for the night) or back.
func _set_out(out: bool) -> void:
	_out = out
	var hitbox := get_node_or_null("Hitbox") as Area2D
	if hitbox:
		hitbox.set_deferred("monitorable", out)
	set_deferred("collision_layer", 1 if out else 0)
	if out:
		visible = true
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0 if out else 0.0, 0.8)
	if not out:
		tween.tween_callback(func() -> void: visible = _out)


## The High Sierra Camp this person stands in, or "" (only_while_camps_open).
func _camp_here() -> String:
	var region := _find_region()
	return HighSierraCamps.camp_in(region.region_id) if region else ""


func _find_region() -> Region:
	var node := get_parent()
	while node and not node is Region:
		node = node.get_parent()
	return node


## Moves _home, _target and _route along with their region, if World has
## moved it since they were set. Left where they were, a wanderer in the
## region laid beside yours set off a whole map's width toward the seam.
func _follow_region() -> void:
	if _region_dirty or not is_instance_valid(_region_of):
		_region_dirty = false
		var found := _find_region()
		if found != _region_of:
			_region_of = found
			_region_at = found.global_position if found else Vector2.ZERO
			return
	var region := _region_of
	if region == null:
		return
	var pos := region.global_position
	if pos == _region_at:
		return
	var shift := pos - _region_at
	_region_at = pos
	_home += shift
	_target += shift
	for i in _route.size():
		_route[i] += shift


## Placeholder figure in the character's color when there's no sprite sheet.
func _draw() -> void:
	GroundShadow.draw_under(self)
	if _sprite:
		return
	var color := character.color if character else Color.GRAY
	draw_rect(Rect2(-8, -28, 16, 22), color)
	draw_circle(Vector2(0, -34), 7.0, Color(0.8, 0.62, 0.48))
	draw_rect(Rect2(-8, -6, 6, 6), color.darkened(0.4))
	draw_rect(Rect2(2, -6, 6, 6), color.darkened(0.4))


## How far from their spot they wander now: their own wander radius, or for
## people with quests, their time of day (see STROLL).
func roam_radius() -> float:
	if stands_still:
		return 0.0
	var doing := activity()
	if doing != "" and not Routines.ACTIVITIES.get(doing, {}).get("stroll", true):
		return 0.0
	if _gear() != null:
		# working at the block or the pot: they stay by it
		return 0.0
	if character == null or character.visitor:
		return wander_radius
	var hour := GameClock.minutes / 60.0
	if hour >= 9.0 and hour < 17.0:
		return maxf(wander_radius, STROLL)
	if hour >= 17.0 and hour < 21.0:
		return maxf(wander_radius, STROLL * 0.5)
	if hour >= 21.0 or hour < 6.0:
		return 0.0
	return wander_radius


func _physics_process(delta: float) -> void:
	_follow_region()
	if not _route.is_empty():
		_go_through()
	elif _passing and _body_is_here():
		# solid again only once nobody's inside them, or the game would shove
		# them clear in a single frame (a visible hop)
		collision_mask = _rest_mask
		if _on_player() or test_move(global_transform, Vector2.ZERO):
			collision_mask = 0
		else:
			_passing = false
			collision_layer = 1 if _out and is_here() else 0
	if _talking or not visible:
		return
	if not _route.is_empty():
		_follow_route(delta)
		return
	if _heading_home:
		return
	var radius := roam_radius()
	if radius <= 0.0:
		# standing at their spot: walk back to it first if they're out
		if global_position.distance_squared_to(_home) <= 16.0 or _stuck_time > 1.0:
			if velocity != Vector2.ZERO:
				velocity = Vector2.ZERO
				_update_frame(false)
			return
		_target = _home
		_wait = 0.0
	if _wait > 0.0:
		# they don't stroll off mid-chat, or while they're looking at you
		# (nor before it's worked out where they can, see _may_set_off)
		if _chat_with == null and not _noticing and not (_wait <= delta and _find_region() and WalkGrid.warming(_find_region())):
			_wait -= delta
		if _wait <= 0.0:
			_target = _home + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.3, 1.0) * radius
			# a stroll never ends on a doorstep, where you'd come out into them
			if _stroll_steps.is_empty() and _find_region():
				_stroll_steps = _doorsteps_of(_find_region())
			_target = _off_steps(_stroll_steps, _target)
			# and never into a wall or the water, where they'd walk at it a second
			if _find_region():
				_target = WalkGrid.of(_find_region()).nearest_open(_target, 4)
			# nor a walk across one: someone ambling past the door as you
			# come out of it is just as much in the way
			for i in range(1, 9):
				var along := global_position.lerp(_target, i / 8.0)
				if _off_steps(_stroll_steps, along) != along:
					_target = _home
					break
			_stuck_time = 0.0
		return
	var to_target := _target - global_position
	if to_target.length_squared() < 16.0 or _stuck_time > 1.0:
		velocity = Vector2.ZERO
		_wait = _rng.randf_range(1.5, 5.0)
		_update_frame(false)
		return
	velocity = to_target.normalized() * walk_speed
	var before := global_position
	move_and_slide()
	if global_position.distance_squared_to(before) < (walk_speed * delta * 0.25) * (walk_speed * delta * 0.25):
		_stuck_time += delta
	_face_walking(to_target)
	_walk_time += delta
	_update_frame(true)


## From here on they go through people, and people through them, until they stand
## still with nobody inside them (see _physics_process).
func _go_through() -> void:
	if _passing:
		return
	_passing = true
	_rest_mask = collision_mask
	collision_mask = 0
	collision_layer = 0


## Do you stand in them, if only by the edge? (test_move lets the last 3 px of
## somebody go, and those would still push you.)
func _on_player() -> bool:
	var player := _the_player()
	var yours := player.get_node_or_null("Collision") as CollisionShape2D if player else null
	var theirs := get_node_or_null("Collision") as CollisionShape2D
	return yours != null and theirs != null and theirs.shape.collide(theirs.global_transform, yours.shape, yours.global_transform)


## Is their body where they are for the physics server too? Put somewhere else
## (the clock jumped, see _keep_up), it only gets there with the server's next
## step. Solid before that, they'd be so for a tick in the place they left, and
## shove whoever they were walking past there.
func _body_is_here() -> bool:
	var body: Transform2D = PhysicsServer2D.body_get_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM)
	return body.origin.is_equal_approx(global_position)


## One step along the route. Someone in the way (the player, another
## person) holds them up a moment, then they find a way round.
func _follow_route(delta: float) -> void:
	var to_point := _route[0] - global_position
	if to_point.length_squared() < 16.0:
		_route.remove_at(0)
		_stuck_time = 0.0
		if _route.is_empty():
			_arrive()
		return
	# the last bit of a step lands on the point rather than past it
	var dist := to_point.length()
	velocity = (to_point / dist) * minf(travel_speed, dist / delta)
	velocity += _sidestep(to_point / dist, delta)
	var before := global_position
	move_and_slide()
	var min_step := velocity.length() * delta * 0.25
	if global_position.distance_squared_to(before) < min_step * min_step:
		_stuck_time += delta
		if _stuck_time > 1.5:
			_stuck_time = 0.0
			var goal := _route[_route.size() - 1]
			var again := WalkGrid.of(_find_region()).route(global_position, goal)
			# no way round: skip ahead rather than stand stuck forever
			_route = again if not again.is_empty() and again[0].distance_to(_route[0]) > 4.0 else _route.slice(1)
			if _route.is_empty():
				_arrive()
	_face_walking(to_point)
	_walk_time += delta
	_update_frame(true)


## A sideways nudge (px/s) off [param ahead] (the unit way they're heading)
## away from someone just in front of them, and back onto the line when the
## way is clear again. Never more than SIDESTEP_MAX off the line.
func _sidestep(ahead: Vector2, delta: float) -> Vector2:
	var blocker: Node2D = null
	var world := get_tree().get_first_node_in_group("world")
	var player: Node2D = world.player if world and "player" in world else null
	var best := SIDESTEP_NEAR
	var others := get_tree().get_nodes_in_group(WALKERS)
	if player != null:
		others.append(player)
	for other: Node2D in others:
		if other == self or not other.is_visible_in_tree():
			continue
		var off := other.global_position - global_position
		var d := off.length()
		if d < best and d > 0.01 and off.dot(ahead) > d * 0.5:
			best = d
			blocker = other
	var pace := travel_speed * SIDESTEP_PACE
	if blocker != null:
		var off := blocker.global_position - global_position
		var side := ahead.orthogonal()
		# away from them; dead ahead, to the right of the way they go
		var away := -signf(off.dot(side)) if absf(off.dot(side)) > 1.0 else 1.0
		if _swing.length() < SIDESTEP_MAX:
			var step := side * away * pace
			_swing += step * delta
			return step
		return Vector2.ZERO
	if _swing.length() > 0.5:
		var back := -_swing.normalized() * minf(pace, _swing.length() / delta)
		_swing += back * delta
		return back
	_swing = Vector2.ZERO
	return Vector2.ZERO


## Turns to face the way they walk, keeping the way they face until the
## other axis clearly wins.
func _face_walking(direction: Vector2) -> void:
	var across := absf(direction.x) if facing.y != 0 else absf(direction.y)
	var along := absf(direction.y) if facing.y != 0 else absf(direction.x)
	if facing == Vector2i.ZERO or across > along * TURN_LEAN or along == 0.0:
		_face(direction)
		return
	_face(Vector2(0.0, direction.y) if facing.y != 0 else Vector2(direction.x, 0.0))


func _face(direction: Vector2) -> void:
	if absf(direction.x) > absf(direction.y):
		facing = Vector2i.RIGHT if direction.x > 0 else Vector2i.LEFT
	else:
		facing = Vector2i.DOWN if direction.y > 0 else Vector2i.UP


func _update_frame(walking: bool) -> void:
	_walking = walking
	_show_frame()


## The frame for now: the walk (a step, standing tall, the other step), or
## standing about with a wave, their mouth going, a blink or dozing eyes.
var _last_col := -1
var _last_facing := Vector2i.ZERO


func _show_frame() -> void:
	if not _sprite:
		return
	var col: int = CharacterSheet.Col.STAND
	if _walking:
		var cycle: Array = CharacterSheet.HAUL_WALK if _hauling else CharacterSheet.WALK
		col = cycle[int(_walk_time / (FRAME_TIME / 2.0)) % cycle.size()]
		if not _hauling:
			col = CharacterSheet.walk_col(_sprite.texture, _walk_time / (FRAME_TIME / 2.0))
	elif _pose_left > 0.0:
		col = _pose_col
	elif _speaking > 0.0:
		col = CharacterSheet.Col.TALK if int(_speaking * TALK_FPS) % 2 == 0 else CharacterSheet.Col.STAND
	elif _sit_shift > 0.0:
		col = CharacterSheet.Col.CROUCH
	elif _seated:
		var eyes_shut := _dozing or _nod > 0.0 or CharacterSheet.blinking(_clock, _name_hash)
		col = CharacterSheet.Col.SIT_BLINK if eyes_shut else CharacterSheet.Col.SIT
	elif _dozing or _nod > 0.0 or CharacterSheet.blinking(_clock, _name_hash):
		col = CharacterSheet.Col.BLINK
	elif CharacterSheet.breathing(_clock, _name_hash):
		col = CharacterSheet.Col.BREATHE
	var lean := 0.0
	if _walking:
		lean = CharacterSheet.stride_lean(velocity.normalized(), _walk_time / (FRAME_TIME / 2.0), false, _hauling)
	if _sprite.skew != lean:
		_sprite.skew = lean
	if col == _last_col and facing == _last_facing:
		return
	_last_col = col
	_last_facing = facing
	var cols := _sprite.hframes
	var c := CharacterSheet.column_of(cols, col)
	var row := 0 if facing == Vector2i.DOWN else (1 if facing == Vector2i.UP else (2 if facing == Vector2i.LEFT else 3))
	var next_frame := row * cols + c
	if _sprite.frame != next_frame:
		_sprite.frame = next_frame


func interact(player: Player) -> void:
	_talking = true
	_last_emote = ""
	_end_chat()
	_beats.clear()
	_pose_left = 0.0
	# afterwards they keep an eye on you, then turn back the way they were
	if not _noticing:
		_rest_facing = _glance_back if _glance_back != Vector2i.ZERO else facing
	_glance_back = Vector2i.ZERO
	_noticing = true
	_noticed_at = _clock
	_glance_back = Vector2i.ZERO
	velocity = Vector2.ZERO
	_face(player.global_position - global_position)
	_update_frame(false)
	_hop()
	if quest_marker:
		quest_marker.hidden_while_talking = true
		quest_marker.refresh()
	# someone met once on a quest (not in the cast) keeps no hearts
	if character and not character.visitor and not character.works_here_today and QuestLog.get_character(character.id):
		Friendship.note_talk(character.id)
	if character and not say_instead.is_empty():
		var said: Array[Dictionary] = []
		for text: String in say_instead:
			said.append({"speaker": character.display_name, "text": text})
		await DialogueBox.say_to(player, said)
	elif character and character.visitor:
		var line := character.idle_lines[_rng.randi() % character.idle_lines.size()] if not character.idle_lines.is_empty() else ""
		await DialogueBox.say_to(player, [{"speaker": character.display_name, "text": line}])
	else:
		var quests_before := Directions.snapshot()
		var lines := Festivals.talk_to(character.id)
		lines.append_array(Calendar.talk_to(character.id, character.display_name))
		lines.append_array(BoardRequests.deliver(character.id))
		lines.append_array(Rescues.talk_to(character.id))
		lines.append_array(QuestLog.talk_to(character.id, character.display_name, places()))
		# and the way to the next step, if it's somewhere else (Directions)
		if not lines.is_empty() and Settings.wayfinding:
			var here := _find_region()
			lines.append_array(Directions.after_talk(character.id, character.display_name, quests_before, here.region_id if here else ""))
		# someone met once on a quest, with no errand for you now, just chats
		if lines.is_empty() and QuestLog.get_character(character.id) == null and not character.idle_lines.is_empty():
			lines.append({"speaker": character.display_name, "text": character.idle_lines[_rng.randi() % character.idle_lines.size()]})
		# with nothing else to say, a friend shares what they've been saving up
		var scene := HeartScenes.ready_for(character.id) if lines.is_empty() else 0
		var trading := shop != null and not Vendor.offers_open(shop).is_empty()
		# some scenes are acted out (HeartStage), in daylight
		if scene > 0 and HeartStage.has(character.id, scene):
			if HeartStage.can_start(self, character.id, scene):
				HeartStage.start(self, character.id, character.display_name, character.sprite_sheet, scene)
				scene = 0
				trading = false
			else:
				lines.append({"speaker": character.display_name, "text": HeartStage.wait_line(character.id, scene)})
				scene = 0
		if scene > 0 or trading:
			player.can_act = false
			var box := DialogueBox.open(player)
			await box.say(lines)
			if scene > 0:
				await HeartScenes.play(box, character.id, character.display_name, self)
			if trading:
				await Vendor.trade_menu(box, shop, character.display_name, true)
			box.close()
			player.can_act = true
		else:
			await DialogueBox.say_to(player, lines)
		if QuestLog.final_entry_pending() and character.id == "galen_clark":
			await _write_last_page(player)
	_talking = false
	talked_to.emit()
	if _comes_and_goes():
		_refresh_stay()
	if quest_marker:
		quest_marker.hidden_while_talking = false
		quest_marker.refresh()


## Where they're standing, for small talk (SmallTalk "places"): their
## timetable stop (or [member spot]), then the region.
func places() -> PackedStringArray:
	var out := PackedStringArray()
	if _stop >= 0 and _stop < _stops.size():
		out.append(str(_stops[_stop][1]))
	elif spot != "":
		out.append(spot)
	var region := _find_region()
	if region and region.region_id != "":
		out.append(region.region_id)
	return out


## True if this person keeps friendship hearts (visitors just pass through).
func can_receive_gift() -> bool:
	return character != null and not character.visitor and not character.works_here_today and QuestLog.get_character(character.id) != null \
			and GiftGiving.possible(character.id)


func receive_gift(player: Player) -> void:
	if character == null or character.visitor or _talking:
		return
	_talking = true
	_end_chat()
	_beats.clear()
	_pose_left = 0.0
	# afterwards they keep an eye on you, then turn back the way they were
	if not _noticing:
		_rest_facing = _glance_back if _glance_back != Vector2i.ZERO else facing
	_glance_back = Vector2i.ZERO
	_noticing = true
	_noticed_at = _clock
	velocity = Vector2.ZERO
	_face(player.global_position - global_position)
	_update_frame(false)
	_hop()
	await GiftGiving.offer(player, character.id, character.display_name, self)
	_talking = false


var _hop_tween: Tween


## A small hop of greeting when you start talking to them.
func _hop() -> void:
	if _sprite == null:
		return
	_nod = 0.0
	if _hop_tween and _hop_tween.is_valid():
		_hop_tween.kill()
	_sprite.position.y = 0.0
	_hop_tween = create_tween()
	_hop_tween.tween_property(_sprite, "position:y", -6.0, 0.07).set_ease(Tween.EASE_OUT)
	_hop_tween.tween_property(_sprite, "position:y", 0.0, 0.1).set_ease(Tween.EASE_IN)


## After The Last Page, Clark hands you the Register to write your own entry.
func _write_last_page(player: Player) -> void:
	player.can_act = false
	var box := DialogueBox.open(player)
	var options := PackedStringArray()
	for entry: Dictionary in QuestLog.FINAL_ENTRIES:
		options.append(entry.choice)
	var pick := await box.choose("What do you write on the last page?", options)
	if pick >= 0:
		await box.say(QuestLog.write_final_entry(pick))
	box.close()
	player.can_act = true
