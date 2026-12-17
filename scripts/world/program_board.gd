class_name ProgramBoard
extends InfoSign
## The sandwich board out front of the Valley Welcome Center for the night
## sky program (Stargazing): when it runs and where to meet, and on a night
## it's off for rain, snow or clouds, a red CANCELLED strip across it and
## the reason. Placed by the Yosemite Village story overlay; draws itself.

static var _tex: Texture2D
var _sprite: Sprite2D
var _strip: Node2D
var _was := ""
var _date := -1


func _ready() -> void:
	title = "Night Sky Program"
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 4)
	shape.shape = rect
	add_child(shape)
	var hit := Area2D.new()
	hit.name = "Hitbox"
	hit.collision_layer = 4
	hit.collision_mask = 0
	hit.monitoring = false
	var hit_shape := CollisionShape2D.new()
	var hit_rect := RectangleShape2D.new()
	hit_rect.size = Vector2(22, 26)
	hit_shape.shape = hit_rect
	hit_shape.position = Vector2(0, -12)
	hit.add_child(hit_shape)
	add_child(hit)
	_sprite = Sprite2D.new()
	_sprite.texture = texture()
	_sprite.centered = false
	_sprite.offset = Vector2(-_sprite.texture.get_width() / 2.0, -_sprite.texture.get_height() + 1)
	add_child(_sprite)
	_strip = Node2D.new()
	_strip.draw.connect(_draw_strip)
	add_child(_strip)
	text = Stargazing.board_text()


func _process(_delta: float) -> void:
	# once a day is enough: the night's weather is the day's
	var date := (GameClock.year * 4 + GameClock.season) * 64 + GameClock.day
	if date == _date:
		return
	_date = date
	var why := Stargazing.cancelled_for(GameClock.year, GameClock.season, GameClock.day)
	if why != _was:
		_was = why
		_strip.queue_redraw()
	text = Stargazing.board_text()


func current_text() -> String:
	return Stargazing.board_text()


## The red strip pasted across the board on a cancelled night in season.
func _draw_strip() -> void:
	if _was == "" or _was == "season":
		return
	_strip.draw_rect(Rect2(-9, -17, 18, 4), Color("b8352a"))
	_strip.draw_rect(Rect2(-9, -17, 18, 1), Color("d8574a"))
	for x in range(-7, 7, 2):
		_strip.draw_rect(Rect2(x, -16, 1, 2), Color("f2e8d8"))


## A wooden A-frame board, a dark chalkboard face with a white star and a
## few chalk lines, in the 32px style (light from the upper left).
static func texture() -> Texture2D:
	if _tex:
		return _tex
	var img := Image.create_empty(20, 26, false, Image.FORMAT_RGBA8)
	var wood := Color("8a5a32")
	var wood_hi := Color("b07a48")
	var rim := Color("2a1c12")
	var board := Color("23302a")
	var chalk := Color("e8e4d8")
	# the legs, splayed
	for y in range(18, 26):
		img.set_pixel(2 + (25 - y) / 4, y, wood_hi)
		img.set_pixel(17 - (25 - y) / 4, y, wood)
	# the frame and the chalkboard
	for y in range(1, 19):
		for x in range(2, 18):
			var c := board
			if x == 2 or y == 1:
				c = wood_hi
			elif x == 17 or y == 18:
				c = wood
			elif x == 3 or y == 2 or x == 16 or y == 17:
				c = Color("6a4426")
			img.set_pixel(x, y, c)
	for x in range(1, 19):
		img.set_pixel(x, 0, rim)
	for y in range(0, 20):
		img.set_pixel(1, y, rim)
		img.set_pixel(18, y, rim)
	# a chalk star and the lines of writing
	for p: Vector2i in [Vector2i(9, 4), Vector2i(10, 4), Vector2i(8, 5), Vector2i(9, 5), Vector2i(10, 5), Vector2i(11, 5), Vector2i(9, 6), Vector2i(10, 6), Vector2i(9, 3), Vector2i(10, 7)]:
		img.set_pixel(p.x, p.y, Color("f0d870"))
	for row: int in [10, 12, 14]:
		for x in range(5, 15 - (row % 4)):
			if (x + row) % 5 != 0:
				img.set_pixel(x, row, chalk)
	_tex = ImageTexture.create_from_image(img)
	return _tex
