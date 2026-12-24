class_name Portraits
extends RefCounted
## The face shown beside what someone says. Portraits are painted by
## tools/npcgen/portraits.gd and named after the person's walking sheet, so
## the speaker's display name is looked up among the characters in
## data/characters/ (staff and visitors too).
##
##   Portraits.for_speaker("Wren Alvarez")             # a Texture2D, or null
##   Portraits.for_speaker("Wren Alvarez", "happy")    # one of MOODS
##   Portraits.for_speaker("Wren Alvarez", "happy", PortraitPainter.TALK)
##
## Each portrait file is a strip of square faces: every mood as it is, then
## every mood blinking, then every mood mid-word (PortraitPainter.FRAMES), so
## the conversation box can blink and move their mouth. Older strips of four
## moods (or one face) still work: they show the nearest mood, still. A line
## in a conversation can name its mood ({"speaker", "text", "mood"});
## otherwise mood_for() reads it from the words.

const CHARACTER_DIR := "res://data/characters/"
const MOODS := PortraitPainter.MOODS
## The face shown for a mood a strip doesn't have (one painted before it).
const NEAREST := {"laugh": "happy", "thinking": "neutral", "stern": "neutral"}
## The moods a strip of four had, and the ones the Native characters keep:
## their lines and looks went through tribal review with these faces, so
## a new expression waits on review too.
const FIRST_MOODS := ["neutral", "happy", "sad", "surprised"]
const REVIEWED := ["tenaya", "maggie_howard", "lucy_telles", "maria_lebrado", "carrie_bethel"]
## Laughter, and the words that make a "!" alarm rather than gladness.
const LAUGH_WORDS := ["ha", "haha", "hah", "heh", "hahaha", "ha-ha"]
const ALARM_WORDS := ["fire", "help", "careful", "watch out", "look out", "run", "hurry", "stop"]
## Faces are square, as tall as their strip (see for_speaker).
## Words that make a line sad or glad (whole words, any case).
const SAD_WORDS := ["sorry", "lost", "died", "dead", "miss", "missed", "afraid", "worried", "worry",
	"sad", "tired", "grief", "burned", "hurt", "fear", "lonely", "ruined", "broken", "gone forever"]
const GLAD_WORDS := ["thank", "thanks", "wonderful", "glad", "great", "love", "beautiful", "perfect", "good",
	"fine", "welcome", "congratulations", "proud", "happy", "best", "well done"]
const SURPRISE_STARTS := ["oh!", "oh,", "what?", "wow", "really?", "goodness", "well!", "my!", "look!", "whoa"]
const PORTRAIT_DIR := "res://assets/sprites/portraits/"
## Speakers who aren't characters (shopkeepers named in data/shops/), by the
## portrait they use.
const EXTRA := {
	"Camp Curry Store clerk": "curry_store_clerk",
	"Village Store clerk": "village_store_clerk",
	"Camp 4 climber": "camp4_rack_trader",
	"Big-wall climber": "camp4_bigwall_trader",
	# the player, on the pause menu's card
	"You": "player",
}

## Display name -> portrait name, built on first use.
static var _names: Dictionary = {}
static var _cache: Dictionary = {}
static var _sheets: Dictionary = {}
## Display names of people who keep FIRST_MOODS.
static var _reviewed: Dictionary = {}
static var _backdrops: Dictionary = {}
## The color under every portrait's wash (see backdrop).
const BACKDROP := Color("8a7a5a")


## The speaker's face in [param mood] (one of MOODS), or null. [param frame]
## is PortraitPainter.STILL, BLINK or TALK.
static func for_speaker(speaker: String, mood := "neutral", frame := 0) -> Texture2D:
	if speaker == "":
		return null
	# you, in the look you chose
	if speaker == "You" or (speaker == PlayerLook.player_name and not _is_cast(speaker)):
		return PlayerLook.face(mood, frame)
	_ensure_index()
	var portrait: String = _names.get(speaker, "")
	if portrait == "":
		return null
	if _reviewed.has(speaker) and mood not in FIRST_MOODS:
		mood = NEAREST.get(mood, "neutral")
	var key := "%s:%s:%d" % [portrait, mood, frame]
	if not _cache.has(key):
		if not _sheets.has(portrait):
			var path := PORTRAIT_DIR + portrait + ".png"
			_sheets[portrait] = load(path) if ResourceLoader.exists(path) else null
		var sheet: Texture2D = _sheets[portrait]
		if sheet == null:
			_cache[key] = null
		else:
			var face := AtlasTexture.new()
			face.atlas = sheet
			face.region = region(sheet.get_width(), sheet.get_height(), mood, frame)
			_cache[key] = face
	return _cache[key]


## The portrait file [param portrait] (named after a person's id) itself, for
## people known by id rather than by name: the partner on the climbing screen.
static func for_id(portrait: String, mood := "neutral", frame := 0) -> Texture2D:
	var path := PORTRAIT_DIR + portrait + ".png"
	if portrait == "" or not ResourceLoader.exists(path):
		return null
	var key := "id:%s:%s:%d" % [portrait, mood, frame]
	if not _cache.has(key):
		var sheet := load(path) as Texture2D
		var face := AtlasTexture.new()
		face.atlas = sheet
		face.region = region(sheet.get_width(), sheet.get_height(), mood, frame)
		_cache[key] = face
	return _cache[key]


## Lends [param speaker] the face [param portrait] (a portrait's name under
## PORTRAIT_DIR, or "" for none) while someone with no face of their own
## talks: the people you pass on the trail (TrailPasser), who share a
## name like "Backpacker". Returns the face they had, to give back after.
static func lend(speaker: String, portrait: String) -> String:
	_ensure_index()
	var had: String = _names.get(speaker, "")
	if portrait == "":
		_names.erase(speaker)
	else:
		_names[speaker] = portrait
	return had


## Where [param mood]'s face ([param frame]) is on a strip [param width] by
## [param height]: faces are square, as tall as the strip; a strip of all the
## moods and frames, of the first four moods, or of one face.
static func region(width: int, height: int, mood: String, frame := 0) -> Rect2:
	var side := height
	var faces := width / maxi(side, 1)
	var index := 0
	if faces >= MOODS.size() * PortraitPainter.FRAMES.size():
		index = maxi(0, MOODS.find(mood)) + clampi(frame, 0, PortraitPainter.FRAMES.size() - 1) * MOODS.size()
	elif faces >= MOODS.size():
		index = maxi(0, MOODS.find(mood))
	elif faces >= FIRST_MOODS.size():
		index = maxi(0, FIRST_MOODS.find(NEAREST.get(mood, mood)))
	return Rect2(index * side, 0, side, side)


## The backdrop behind every portrait: one warm wash, the same for everyone
## (so the box reads as one piece of furniture from talk to talk), lighter at
## the top, a dithered step between bands and darker corners, so the face
## stands out against it. [param speaker] is kept for callers; it no longer
## changes the color.
static func backdrop(_speaker: String = "", size := 80) -> Texture2D:
	var base := BACKDROP
	var key := "%s:%d" % [base.to_html(), size]
	if _backdrops.has(key):
		return _backdrops[key]
	var paper := Color("e8dcc0")
	var wash := base.lerp(paper, 0.55)
	var bands := [wash.lightened(0.12), wash, wash.darkened(0.1)]
	var im := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		var t := float(y) / size * bands.size()
		var band := mini(int(t), bands.size() - 1)
		for x in size:
			var c: Color = bands[band]
			# a checkered step into the next band
			if band < bands.size() - 1 and t - band > 0.8 and (x + y) % 2 == 0:
				c = bands[band + 1]
			var dx := (x - size * 0.5) / (size * 0.5)
			var dy := (y - size * 0.5) / (size * 0.5)
			var d := dx * dx + dy * dy
			if d > 1.3 or (d > 1.0 and (x + y) % 2 == 0):
				c = c.darkened(0.12)
			im.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(im)
	_backdrops[key] = tex
	return tex


static func _ensure_index() -> void:
	if _names.is_empty():
		_index(CHARACTER_DIR)
		for extra: String in EXTRA:
			_names[extra] = EXTRA[extra]


## True if [param speaker] is someone in the cast (so a player who takes a
## cast member's name doesn't take their face in a conversation).
static func _is_cast(speaker: String) -> bool:
	_ensure_index()
	return _names.has(speaker) and _names[speaker] != "player"


## The mood a line reads as, from its words: surprised if it opens with "Oh!"
## or the like or cries a warning ("Fire!", but not "Hi! I run the bikes."), laughing at a "Ha!", sad if it
## has words of loss or worry, happy if it exclaims or has words of thanks and
## gladness, thinking if it trails off ("Hmm", "..."), and otherwise neutral.
## Stern is never read from words: a line names it ({"mood": "stern"}).
static func mood_for(text: String) -> String:
	var lower := text.strip_edges().to_lower()
	if lower == "":
		return "neutral"
	for start: String in SURPRISE_STARTS:
		if lower.begins_with(start):
			return "surprised"
	for cry in _cries(lower):
		var cried := _words(cry)
		for word: String in ALARM_WORDS:
			if word.contains(" ") and cry.contains(word) or word in cried:
				return "surprised"
	var words := _words(lower)
	for word: String in LAUGH_WORDS:
		if word in words:
			return "laugh"
	for word: String in SAD_WORDS:
		if word.contains(" ") and lower.contains(word) or word in words:
			return "sad"
	if "!" in lower:
		return "happy"
	for word: String in GLAD_WORDS:
		if word.contains(" ") and lower.contains(word) or word in words:
			return "happy"
	if lower.ends_with("...") or lower.begins_with("...") or lower.begins_with("hm") or lower.begins_with("well,"):
		return "thinking"
	return "neutral"


static func _words(text: String) -> PackedStringArray:
	var words := PackedStringArray()
	for word in text.replace("'", " ").split(" ", false):
		words.append(word.strip_edges().trim_suffix(".").trim_suffix(",").trim_suffix("!").trim_suffix("?").trim_suffix(";").trim_suffix(":"))
	return words


## The sentences of [param text] that end in a "!".
static func _cries(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var from := 0
	for i in text.length():
		if text[i] in [".", "?", "!"]:
			if text[i] == "!":
				out.append(text.substr(from, i - from))
			from = i + 1
	return out


## A speaking voice for [param speaker]: a pitch for the talking blip that is
## the same every time for the same person.
static func voice_pitch(speaker: String) -> float:
	var h := hash(speaker)
	return 0.78 + float(absi(h) % 1000) / 1000.0 * 0.55


static func _index(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_index(dir_path + sub + "/")
	for file in dir.get_files():
		# Exported games list text resources as name.tres.remap.
		file = file.trim_suffix(".remap")
		if not file.ends_with(".tres"):
			continue
		var data := load(dir_path + file) as CharacterData
		if data and data.sprite_sheet and data.display_name != "":
			_names[data.display_name] = data.sprite_sheet.resource_path.get_file().get_basename()
			if data.needs_tribal_review or data.id in REVIEWED:
				_reviewed[data.display_name] = true
