class_name HeadlampBeam
extends PointLight2D
## The light from your headlamp (PlayerHeadlamp sets it each frame): a cone
## thrown on the ground ahead of you, or the small spill round your feet.
## RadianceGI reads [member gi_energy], [member radius] and [method gi_spot]
## to lay its soft bounce where the light lands, not round you.

## Full light energy before RadianceGI tightening, as NightLight has it.
var gi_energy := 0.0
## How wide the bounce RadianceGI lays down is, in world pixels.
var radius := 60.0
## Where the light lands, from the player's feet (world pixels).
var spot := Vector2.ZERO

static var _cone: ImageTexture
static var _round: GradientTexture2D

const CONE_SIZE := 256
## Half the cone's spread, in radians (a 56 degree beam).
const HALF_SPREAD := 0.49


## Where RadianceGI lays this light's bounce, in world pixels.
func gi_spot() -> Vector2:
	var player := get_parent() as Node2D
	return (player.global_position if player else global_position) + spot


## A cone pointing along +x from the middle of the texture: narrow and faint
## at the lamp, widening, brightest where it lands about three fifths out,
## then fading with no hard rim. Made once and shared.
static func cone_texture() -> Texture2D:
	if _cone:
		return _cone
	var img := Image.create_empty(CONE_SIZE, CONE_SIZE, false, Image.FORMAT_RGBA8)
	var half := CONE_SIZE / 2.0
	for y in CONE_SIZE:
		for x in CONE_SIZE:
			var d := Vector2(x + 0.5 - half, y + 0.5 - half)
			var r := d.length() / half
			var a := 0.0
			if d.x > 0.0 and r < 1.0:
				var angle := absf(atan2(d.y, d.x))
				var side := 1.0 - smoothstep(HALF_SPREAD * 0.55, HALF_SPREAD, angle)
				# up from the lamp, a pool 0.45-0.7 out, eased off to the end
				var along := smoothstep(0.04, 0.42, r) * (1.0 - smoothstep(0.5, 1.0, r))
				along = pow(along, 0.8)
				a = side * along
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_cone = ImageTexture.create_from_image(img)
	return _cone


## A soft round pool for the spill.
static func round_texture() -> Texture2D:
	if _round:
		return _round
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.75, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0)])
	_round = GradientTexture2D.new()
	_round.gradient = gradient
	_round.fill = GradientTexture2D.FILL_RADIAL
	_round.fill_from = Vector2(0.5, 0.5)
	_round.fill_to = Vector2(1.0, 0.5)
	_round.width = 64
	_round.height = 64
	return _round
