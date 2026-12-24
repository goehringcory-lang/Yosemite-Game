class_name PortraitPainter
extends RefCounted
## Paints a head-and-shoulders portrait from a look (the same Dictionary a
## walking sheet is painted from; keys in tools/npcgen/looks.gd). This is
## your own face: it is put together in the game from the look you chose
## (PlayerLook), out of layers modelled and lit in Blender (KIT: a face in
## every mood, each hat, each head of hair, each shirt), and colored from the
## people palette by PersonBake. Everyone else has a face of their own,
## modelled the same way but painted ahead of time (tools/npcgen/portraits.gd).
##
##   var strip: Image = PortraitPainter.new().strip(look, "player")
##
## The picture is 160x160 and the conversation box shows it at half its UI
## size (80x80 on the menu layer, which is scaled 2x), so one art pixel is one
## game pixel, as everywhere else.
##
## The layers are baked by tools/blender/people/bake.py (see
## tools/blender/people/README.md).

const R := 160
const KIT := "res://assets/sprites/player_kit/portrait/"
## Portraits.MOODS is this list. New moods go on the end, so a strip's first
## faces stay where they always were.
const MOODS := ["neutral", "happy", "sad", "surprised", "laugh", "thinking", "stern"]
## Each mood is painted three ways: as it is, blinking, and with the mouth
## open mid-word (the conversation box moves between them as the words type
## out). A strip is every mood still, then every mood blinking, then every
## mood talking.
const FRAMES := ["still", "blink", "talk"]
const STILL := 0
const BLINK := 1
const TALK := 2
## Near steps (a twentieth of a unit) some layers are brought forward, as they
## were baked over a plain shirt and a bare head.
const LIFT := {"straps": 6, "apron": 4, "bandana": 7, "badge": 8, "patch": 8, "corsage": 8, "hat": 6}
## Hats that leave the crown of the head (and its hair) showing.
const OPEN_HATS := ["", "none", "headband", "headphones", "crown"]


## Every mood of one person, side by side.
func strip(look: Dictionary, id: String) -> Image:
	var out := Image.create_empty(R * MOODS.size() * FRAMES.size(), R, false, Image.FORMAT_RGBA8)
	for f in FRAMES.size():
		for i in MOODS.size():
			out.blit_rect(paint(look, id, MOODS[i], f), Rect2i(0, 0, R, R), Vector2i((f * MOODS.size() + i) * R, 0))
	return out


## The strip Blender baked for one of the cast (tools/blender/people/bake.py,
## into $FACES_DIR), colored as [param look] says. Null if there isn't one.
static func baked(id: String, look: Dictionary) -> Image:
	var path := OS.get_environment("FACES_DIR").path_join(id + ".png")
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	image.convert(Image.FORMAT_RGBA8)
	var out := Image.create_empty(image.get_width(), R, false, Image.FORMAT_RGBA8)
	for i in image.get_width() / R:
		var face := PersonBake.paint(PersonBake.read(image.get_region(Rect2i(i * R, 0, R, R))), R, R, look)
		out.blit_rect(face, Rect2i(0, 0, R, R), Vector2i(i * R, 0))
	return out


## One face. [param _id] is whose it is: only you are painted this way.
func paint(look: Dictionary, _id: String, mood := "neutral", frame := STILL) -> Image:
	if mood == "neutral" and look.get("grin", false):
		mood = "happy"
	var face := frame * MOODS.size() + maxi(MOODS.find(mood), 0)
	var layers: Array[PackedInt32Array] = []
	var at := PackedInt32Array()
	var strides := PackedInt32Array()
	var lift := PackedInt32Array()
	for part: Array in _parts(look):
		var px := PersonBake.pixels(KIT + part[0] + ".png")
		layers.append(px)
		var stride := px.size() / R
		strides.append(stride)
		lift.append(LIFT.get(str(part[0]).get_slice("_", 0), 0))
		at.append((face if part[1] < 0 else int(part[1])) * R)
	return PersonBake.paint(PersonBake.stack(layers, at, strides, R, R, lift), R, R, look)


## [layer, which picture of its strip (-1: the one for the mood)] of
## everything a look wears.
func _parts(look: Dictionary) -> Array:
	var hat: String = look.get("hat", "none")
	var parts := [["face", -1], ["top_" + str(look.get("top_style", "shirt")), 0]]
	if look.get("pack", "none") != "none":
		parts.append(["straps", 0])
	if look.has("apron"):
		parts.append(["apron", 0])
	if look.has("bandana"):
		parts.append(["bandana", 0])
	for pin: String in ["badge", "patch", "corsage"]:
		if look.get(pin, false):
			parts.append([pin, 0])
	var hair: String = look.get("hair_style", "short")
	if hair != "none":
		parts.append(["hair_" + hair, 0 if hat in OPEN_HATS else 1])
	if look.get("beard", "none") != "none":
		parts.append(["beard_" + beard_of(look), -1])
	if hat not in ["", "none"]:
		parts.append(["hat_" + hat, 0])
	if look.has("aviators"):
		parts.append(["glasses_aviators", 0])
	elif look.get("glasses", false):
		parts.append(["glasses_shades" if look.has("shades") else "glasses_round", 0])
	return parts


## Which beard a look has: some name only its color.
static func beard_of(look: Dictionary) -> String:
	var beard := str(look.get("beard", "none"))
	return beard if beard in ["mustache", "goatee", "short", "long"] else "short"
