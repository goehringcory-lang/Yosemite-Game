class_name LoadingCard
extends CanvasLayer
## The way from the title screen into the game, so there is never a frozen
## black frame between them.
##
## The pixel-diamond wipe (pixel_wipe.gdshader, the colour the HUD wipes
## between places with) closes over the title. On it a card comes up: a
## postcard of a real view, lit for the hour and season of the game being
## loaded, the day and the place under it, a naturalist's line, and a small
## hiker walking a trail as the world loads in the background. Once the world
## is built and drawing evenly (Transition.settle) the card fades and the
## wipe opens on the game: two wipes in all, as through any door.
##
## A New Game has no card (its opening has words on black of its own): the
## wipe closes, the hiker walks while it loads, and the cover goes to the
## opening's black.
##
## The card lives on the root, so it outlasts the scene change. If the screen
## that started it goes away before the world is ready (a test frees the
## title), it lets the load finish and frees itself without changing scene.
##
##   LoadingCard.go(title, TitleScreen.WORLD_SCENE, SaveManager.slot_info(slot))

## Above every menu, under nothing.
const LAYER := 50
const SCREEN := UiScale.SCREEN
const COVER := HUD.WIPE_COLOR
const PAPER := Color("faf0d6")
const INK := Color("2b1b2a")
const GOLD := Color("e9b65c")
const DIM := Color(0.98, 0.94, 0.84, 0.62)
## The card is up at least this long, so it never flashes (seconds).
const LEAST_SHOWN := 1.2
## The card's things fading in and out.
const CARD_FADE := 0.25
## The postcard, in UI pixels.
const POSTCARD := Vector2(176, 99)
## Views for the postcard, the landmark each is framed on, and a true line
## about what's in the picture. Which one shows goes by the day of the game
## being loaded, so it changes as you play.
const POSTCARDS := [
	["vista_tunnel_view", "bridalveil_fall", "Bridalveil Fall runs all year, even at the end of a dry summer."],
	["olmsted_point", "half_dome", "From Olmsted Point you look down Tenaya Canyon to the back of Half Dome."],
	["story_el_cap_meadow", "el_capitan", "El Capitan rises about 3,000 feet from the Valley floor."],
	["vista_lembert_dome", "cathedral_peak", "Cathedral Peak's spire stood above the ice when glaciers filled Tuolumne."],
	["glacier_point", "yosemite_falls", "Yosemite Falls drops 2,425 feet in three steps."],
	["hetch_hetchy", "wapama_falls", "Wapama Falls pours into Hetch Hetchy, a valley flooded by a dam in 1923."],
	["vista_sentinel_dome", "half_dome", "Half Dome was never whole. Its face follows cracks in the granite."],
	["story_lyell", "mt_lyell", "Mount Lyell, 13,114 feet, is the highest point in the park."],
]

## A hiker with a pack and a stick, walking (two steps), seen from the side,
## walking right. "#" is the body, "p" the pack, "s" the stick.
const HIKER := [
	[
		"....##....",
		"....##....",
		"..pp##....",
		".ppp###...",
		".ppp##.#..",
		".ppp##..s.",
		"..p##...s.",
		"...##...s.",
		"...##...s.",
		"..#..#..s.",
		".#....#.s.",
		".#.....#..",
	],
	[
		"....##....",
		"....##....",
		"..pp##....",
		".ppp###...",
		".ppp##.#..",
		".ppp##.s..",
		"..p##..s..",
		"...##..s..",
		"...##..s..",
		"...#.#.s..",
		"...#.#....",
		"...#..#...",
	],
]
## The camp at the end of the trail, a little tent.
const TENT := [
	"....#....",
	"...###...",
	"..##o##..",
	".###o###.",
	"####o####",
]
## Under the hiker while a new game loads.
const NEW_GAME_WORDS := "Packing your bag..."

signal done

var _from: Node
var _path := ""
var _new_game := false
var _info := {}
var _cover: ColorRect
var _card: Control
var _postcard: VistaPicture
var _trail: Control
var _progress := 0.0
var _shown := 0.0
var _step_time := 0.0


## Starts the way into [param path] from [param from] (the title screen),
## for the game [param info] describes (SaveManager.slot_info), or a new
## game when [param new_game]. Returns the card, already on the root.
static func go(from: Node, path: String, info: Dictionary, new_game := false) -> LoadingCard:
	var card := LoadingCard.new()
	card._from = from
	card._path = path
	card._info = info
	card._new_game = new_game
	from.get_tree().root.add_child(card)
	return card


## The card as it looks part way through a load, held still, with no load
## and no change of scene (for pictures: tools/shots/title_shot.gd).
static func still(tree: SceneTree, info: Dictionary, new_game := false, progress := 0.55) -> LoadingCard:
	var card := LoadingCard.new()
	card._info = info
	card._new_game = new_game
	card._progress = progress
	card._still = true
	tree.root.add_child(card)
	return card


var _still := false


func _ready() -> void:
	name = "LoadingCard"
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("loading_card")
	UiScale.layer(self)
	_cover = ColorRect.new()
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	UiScale.fit(_cover)
	var wipe := ShaderMaterial.new()
	wipe.shader = preload("res://assets/shaders/pixel_wipe.gdshader")
	wipe.set_shader_parameter("rect_size", SCREEN)
	_cover.material = wipe
	_cover.color = Color(COVER, 0.0)
	add_child(_cover)
	_card = Control.new()
	UiScale.fit(_card)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.modulate.a = 0.0
	add_child(_card)
	if not _new_game:
		_build_card()
	_trail = Control.new()
	_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trail.position = Vector2(roundf((SCREEN.x - POSTCARD.x) / 2.0), 202 if not _new_game else 128)
	_trail.size = Vector2(POSTCARD.x, 16)
	_trail.draw.connect(_draw_trail)
	_card.add_child(_trail)
	if _new_game:
		_label(NEW_GAME_WORDS, DIM, Vector2(_trail.position.x, 150), POSTCARD.x)
	if _still:
		_cover.color.a = 1.0
		_card.modulate.a = 1.0
		if _postcard:
			_postcard.freeze(20.0)
		return
	_run()


func _process(delta: float) -> void:
	_step_time += delta
	_shown += delta
	if _trail:
		_trail.queue_redraw()


## The whole way in, step by step.
func _run() -> void:
	ResourceLoader.load_threaded_request(_path)
	await Transition.run(self, Transition.COVER_TIME, func(t: float) -> void: _cover.color.a = t)
	_shown = 0.0
	await Transition.run(self, CARD_FADE, func(t: float) -> void: _card.modulate.a = t)
	var packed: PackedScene = null
	while true:
		var progress := []
		var status := ResourceLoader.load_threaded_get_status(_path, progress)
		if progress.size() > 0:
			_progress = maxf(_progress, float(progress[0]) * 0.8)
		if status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			packed = ResourceLoader.load_threaded_get(_path) as PackedScene
			break
		await get_tree().process_frame
	# the last stretch of the trail is the world being built
	while _shown < LEAST_SHOWN:
		_progress = lerpf(_progress, 0.85, 0.1)
		await get_tree().process_frame
	if packed == null or not is_instance_valid(_from) or not _from.is_inside_tree():
		_finish()
		return
	_progress = 0.9
	_trail.queue_redraw()
	await get_tree().process_frame # the hiker drawn there before the long frame
	if _new_game:
		Opening.from_title = true # the World greets a new game with the opening
	get_tree().change_scene_to_packed(packed)
	# The scene changes at the end of this frame; the world's first frames
	# (laying out, the first shaders) are slow, so the card waits them out.
	await get_tree().process_frame
	await get_tree().process_frame
	_progress = 1.0
	await Transition.settle(self)
	await Transition.run(self, CARD_FADE, func(t: float) -> void: _card.modulate.a = 1.0 - t)
	if _new_game and get_tree().get_first_node_in_group("opening") != null:
		# The opening starts on words on black: hand it the screen as it is.
		await Transition.run(self, CARD_FADE, func(t: float) -> void: _cover.color = Color(COVER.lerp(Color.BLACK, t), 1.0))
	else:
		await Transition.run(self, Transition.REVEAL_TIME, func(t: float) -> void: _cover.color.a = 1.0 - t)
	_finish()


func _finish() -> void:
	done.emit()
	queue_free()


## True while the card holds the screen.
func is_loading() -> bool:
	return is_inside_tree()


## The postcard, the day and place under it, and the line.
func _build_card() -> void:
	var day := int(_info.get("day", 1))
	var pick: Array = POSTCARDS[posmod(day - 1, POSTCARDS.size())]
	var at := Vector2(roundf((SCREEN.x - POSTCARD.x) / 2.0), 50)
	# the card: a cream border, a plum line round it, a drop shadow
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = at - Vector2(4, 4)
	frame.size = POSTCARD + Vector2(8, 8)
	frame.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, frame.size)
		frame.draw_rect(Rect2(r.position + Vector2(0, 3), r.size), Color(0, 0, 0, 0.45))
		frame.draw_rect(r.grow(1), INK)
		frame.draw_rect(r, PAPER)
		frame.draw_rect(Rect2(Vector2(3, 3), POSTCARD + Vector2(2, 2)), INK))
	_card.add_child(frame)
	if VistaPicture.has_view(pick[0]):
		_postcard = VistaPicture.new()
		_postcard.position = at
		_postcard.size = POSTCARD
		_card.add_child(_postcard)
		_postcard.show_view(pick[0])
		var m := _postcard.meta
		var whole := VistaPicture.size_of(m)
		var mark := VistaPicture.anchor_of(m, pick[1])
		if mark == Vector2.INF:
			mark = whole * Vector2(0.5, 0.4)
		var origin := (Vector2(POSTCARD.x * 0.5, POSTCARD.y * 0.38) - mark).round()
		origin.x = clampf(origin.x, POSTCARD.x - whole.x, 0.0)
		origin.y = clampf(origin.y, POSTCARD.y - whole.y, 0.0)
		_postcard.set_camera(origin, 1.0)
		_postcard.set_light(float(_info.get("hour", 17.5)), int(_info.get("season", 1)), {"clouds": 0.3})
	var caption := _label(str(_info.get("date", "")), PAPER, at + Vector2(-20, POSTCARD.y + 9), POSTCARD.x + 40)
	var place := str(_info.get("place", ""))
	if place != "":
		caption.text += "  ·  " + place
	_label(str(pick[2]), DIM, Vector2(at.x - 20, at.y + POSTCARD.y + 21), POSTCARD.x + 40)


func _label(text: String, color: Color, at: Vector2, width: float) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	label.text = text
	label.position = at
	label.size = Vector2(width, 12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(label)
	return label


## A thin trail with the hiker on it, as far along as the load has come,
## and the tent at its end.
func _draw_trail() -> void:
	var w := _trail.size.x
	var y := 14.0
	var at := roundf(lerpf(6.0, w - 20.0, clampf(_progress, 0.0, 1.0)))
	# the trail: walked (gold) behind, dotted ahead
	for x in range(0, int(w) - 10):
		if x < at + 3:
			_trail.draw_rect(Rect2(x, y, 1, 1), Color(GOLD, 0.85))
		elif x % 3 == 0:
			_trail.draw_rect(Rect2(x, y, 1, 1), Color(PAPER, 0.35))
	_draw_rows(TENT, Vector2(w - 9, y - TENT.size() + 1), {"#": GOLD, "o": INK})
	var frame: Array = HIKER[int(_step_time * 5.0) % 2]
	_draw_rows(frame, Vector2(at - 4, y - frame.size()), {"#": PAPER, "p": GOLD, "s": Color(PAPER, 0.6)})


func _draw_rows(rows: Array, top_left: Vector2, colors: Dictionary) -> void:
	for row in rows.size():
		var line: String = rows[row]
		for col in line.length():
			if colors.has(line[col]):
				_trail.draw_rect(Rect2(top_left + Vector2(col, row), Vector2.ONE), colors[line[col]])
