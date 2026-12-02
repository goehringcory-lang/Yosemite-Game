class_name MenuGlide
extends Node2D
## The highlight bar behind a menu's chosen line. One bar per page; when the
## cursor moves it glides to the new line instead of jumping, in the time the
## menus' other motion takes. It's a Node2D so the page's container leaves it
## alone, and it draws behind the page's own rows.

const TIME := 0.11

var style: StyleBox
var _target: Control
## More of the chosen row the bar reaches over too (a setting's value, a
## save slot's second line), so every menu's bar covers its whole row.
var _also: Array[Control] = []
var _rect := Rect2()
var _tween: Tween
## True until the bar has a place on a shown page: it appears there without
## traveling from wherever it last was.
var _fresh := true


## The bar of [param page], made the first time it's asked for.
static func of(page: Control, bar_style: StyleBox) -> MenuGlide:
	var glide := page.get_node_or_null("Glide") as MenuGlide
	if glide == null:
		glide = MenuGlide.new()
		glide.name = "Glide"
		glide.style = bar_style
		glide.show_behind_parent = true
		glide.visible = false
		page.add_child(glide)
		page.move_child(glide, 0)
	return glide


## Moves the bar to [param line]: gliding if it was already on a line of this
## shown page, otherwise setting down on it.
func go_to(line: Control, also: Array[Control] = []) -> void:
	_target = line
	_also = also
	if _tween and _tween.is_valid():
		_tween.kill()
	if _fresh or not is_visible_in_tree():
		_snap()
		return
	var from := _rect
	_tween = create_tween()
	_tween.tween_method(func(t: float) -> void:
		if not is_instance_valid(_target):
			return
		var to := _line_rect()
		_rect = Rect2(from.position.lerp(to.position, t), from.size.lerp(to.size, t))
		queue_redraw(), 0.0, 1.0, TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## The target's place in the page's own space.
func _line_rect() -> Rect2:
	var page := get_parent() as Control
	if not is_instance_valid(_target) or page == null:
		return _rect
	var rect := Rect2(_target.global_position - page.global_position, _target.size)
	for part in _also:
		if is_instance_valid(part) and part.is_visible_in_tree():
			rect = rect.merge(Rect2(part.global_position - page.global_position, part.size))
	return rect


func _snap() -> void:
	if _target == null or not is_instance_valid(_target) or not _target.is_visible_in_tree():
		return
	_rect = _line_rect()
	_fresh = false
	visible = true
	queue_redraw()


func _process(_delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		return
	var shown := _target.is_visible_in_tree()
	if not shown:
		# a page that's turned away: the bar waits, and sets down fresh next time
		_fresh = true
		visible = false
		return
	if _fresh:
		_snap()
	elif _tween == null or not _tween.is_valid():
		# a settled bar follows its line if the layout moves it
		var to := _line_rect()
		if not to.is_equal_approx(_rect):
			_rect = to
			queue_redraw()


func _draw() -> void:
	if style and _rect.size.x > 0.0:
		draw_style_box(style, _rect)
