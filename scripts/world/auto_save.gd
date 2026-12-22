class_name AutoSave
extends CanvasLayer
## Saves the game by itself so closing the window, a crash or a power cut
## never costs more than a few minutes of play. World adds one.
##
## It saves into the slot being played, the same file the night's sleep and
## the pause menu write, and shows a small "Saved" mark in the corner. It
## waits for a quiet moment (walking about: no fade, no talk, no menu or
## minigame holding the player) and tries again each second until it gets one.
##
## When it saves:
##   - every [constant INTERVAL] seconds of play, if anything could have changed
##   - on arriving in another area
##   - when a quest is finished
##   - when the window loses focus (switching away; a laptop lid closing)
##   - when the window is closed, or Quit is chosen on the pause menu
##     ([method save_for_quit]), at any moment except part-way through a
##     change of area, when what's in memory isn't a whole game
##
##   auto_save.request("why")       # save at the next quiet moment
##   auto_save.save_for_quit()      # save right now; false if it wasn't safe
##
## A headless run (the tests) never saves by itself unless [member enabled] is
## set, so nothing writes over a real save.

const INTERVAL := 150.0
## Never saves twice within this many seconds of the last save.
const MIN_GAP := 20.0
const MARK_TEXT := "Saved"
const FAILED_TEXT := "Couldn't save. Trying again soon."

## Tests turn this on to see an autosave happen headless.
static var enabled_headless := false

var _world: Node
var _since := 0.0
var _wanted := false
var _reason := ""
var _mark: Label
var _tween: Tween
## True when something worth saving may have happened since the last save.
var _dirty := false
var last_saved_reason := ""
## The last save couldn't be written (a full disk, say).
var failed := false
var save_count := 0


func _init(world: Node = null) -> void:
	_world = world


func _ready() -> void:
	layer = 70
	add_to_group("auto_save")
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiScale.layer(self)
	_mark = Label.new()
	_mark.text = MARK_TEXT
	_mark.modulate.a = 0.0
	_mark.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	_mark.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_mark.add_theme_constant_override("shadow_offset_x", 1)
	_mark.add_theme_constant_override("shadow_offset_y", 1)
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mark)
	if _world and _world.has_signal("region_changed"):
		_world.region_changed.connect(func(_region: Region) -> void: request("area"))
	QuestLog.quest_completed.connect(func(_quest: QuestData) -> void: request("quest"))


## The mark sits just left of the clock's card, under the compass, so it's
## never lost against the card's cream paper.
func _place_mark() -> void:
	var right := UiScale.SCREEN.x - 116.0
	var hud := get_tree().get_first_node_in_group("hud") as HUD
	if hud and hud.clock_panel.is_visible_in_tree():
		right = minf(right, hud.clock_panel.get_global_rect().position.x)
	_mark.position = Vector2(roundf(right - _mark.get_minimum_size().x - 6.0), 20.0)


func _active() -> bool:
	return DisplayServer.get_name() != "headless" or enabled_headless


func _process(delta: float) -> void:
	_since += delta
	_dirty = _dirty or (delta > 0.0 and not GameClock.paused)
	if _since >= INTERVAL and _dirty:
		request("timer")
	if _wanted and _quiet():
		_save(_reason)


## Asks for a save at the next quiet moment.
func request(reason: String) -> void:
	if not _active():
		return
	_wanted = true
	if _reason == "" or reason != "timer":
		_reason = reason


## True while the player is just walking about.
func _quiet() -> bool:
	if _world == null or _world.get("region") == null or _world.get("player") == null:
		return false
	if _world.get("_busy") or _world.get("_transitioning"):
		return false
	if not _world.player.can_act or _world._dialogue_open():
		return false
	if get_tree().paused or GameClock.paused:
		return false
	# not before the first day has been started (a new game in the character
	# screen, the opening), nor straight after another save
	return _since >= MIN_GAP or save_count == 0 and _since >= 3.0


func _save(reason: String) -> bool:
	_wanted = false
	_reason = ""
	var ok := SaveManager.save_game()
	failed = not ok
	if ok:
		_since = 0.0
		_dirty = false
		save_count += 1
		last_saved_reason = reason
		_flash()
	else:
		push_warning("Autosave (%s) failed." % reason)
		_flash()
		# try again in a while rather than every frame
		_since = INTERVAL - 30.0
	return ok


## Saves now, because the game is about to close or go back to the title.
## False when it wasn't safe to (part-way through a change of area, or
## the opening), or the file couldn't be written ([member failed]).
func save_for_quit() -> bool:
	if not _active() or _world == null or _world.get("region") == null or _world.get("player") == null:
		return false
	if _world.get("_busy") or _world.get("_transitioning"):
		return false
	# the opening isn't a game yet: saved halfway through it, the game would
	# come back without its first morning (and over the slot's old one)
	if get_tree().get_first_node_in_group("opening"):
		return false
	return _save("quit")


func _flash() -> void:
	if _tween:
		_tween.kill()
	_mark.text = FAILED_TEXT if failed else MARK_TEXT
	_mark.reset_size()
	_place_mark()
	_tween = create_tween()
	_tween.tween_property(_mark, "modulate:a", 1.0, 0.25)
	_tween.tween_interval(4.0 if failed else 1.4)
	_tween.tween_property(_mark, "modulate:a", 0.0, 0.8)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			save_for_quit()
		NOTIFICATION_WM_CLOSE_REQUEST:
			save_for_quit()
