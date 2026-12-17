extends Node
## Headless test of Settings > Text size (scripts/ui/settings.gd, UiText):
## the three sizes draw and measure every font size bigger by the same share,
## the choice is saved and read back, a bad value falls back to Normal, the
## activities' plain font stays at Normal, and the helpers screens lay
## themselves out with give whole numbers that never grow past the screen.
## (tests/ui_fit_test, run at each size, checks the screens themselves.)
## Run: godot --headless --path . res://tests/text_size_test.tscn
## Exit code is the number of failed checks. Uses its own settings file.

const TEST_PATH := "user://text_size_test.cfg"
const WORDS := "Half Dome from Glacier Point"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _width(font: Font, size: int) -> float:
	return font.get_string_size(WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func _ready() -> void:
	await get_tree().process_frame
	Settings.path = TEST_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	Settings.load_settings()
	Settings.text_size = Settings.TextSize.NORMAL
	check(Settings.TEXT_SIZE_NAMES.size() == Settings.TEXT_SIZE_SCALE.size(), "every size has a name and a scale")
	check(is_equal_approx(Settings.text_scale(), 1.0) and not UiText.big(), "Normal is the size the screens were designed at")
	var normal := Settings.ui_font()
	var base := {8: _width(normal, 8), 10: _width(normal, 10), 14: _width(normal, 14)}
	var tall := normal.get_height(10)
	for size: int in [Settings.TextSize.LARGE, Settings.TextSize.LARGEST]:
		Settings.text_size = size
		var scale: float = Settings.TEXT_SIZE_SCALE[size]
		var name: String = Settings.TEXT_SIZE_NAMES[size]
		var font := Settings.ui_font()
		check(font != normal, "%s has a font of its own" % name)
		for asked: int in base:
			var grew := _width(font, asked) / float(base[asked])
			check(absf(grew - scale) < 0.06, "%s draws size %d %.2f times as wide (%.2f)" % [name, asked, scale, grew])
		check(font.get_height(10) > tall, "%s lines are taller" % name)
		check(UiText.big() and is_equal_approx(UiText.scale(), scale), "UiText follows it")
		check(Settings.plain_font() == normal, "the activities' gauges keep the Normal font at %s" % name)
		check(is_equal_approx(UiText.px(100.0), roundf(100.0 * scale)), "px grows a length with the letters")
		check(UiText.px_up_to(400.0, 472.0) <= 472.0, "px_up_to stops at the room there is")
		check(UiText.rows(13) < 13 and UiText.rows(13) >= floori(13.0 / scale), "a list shows fewer rows (%d of 13)" % UiText.rows(13))
		check(UiText.rows(1, 3) == 3, "but never fewer than asked")
	# both fonts follow the setting
	Settings.text_size = Settings.TextSize.LARGEST
	for pixel in [true, false]:
		Settings.pixel_font = pixel
		var big := _width(Settings.ui_font(), 10)
		Settings.text_size = Settings.TextSize.NORMAL
		var small := _width(Settings.ui_font(), 10)
		Settings.text_size = Settings.TextSize.LARGEST
		check(big > small * 1.2, "the %s font grows too" % ("pixel" if pixel else "smooth"))
	Settings.pixel_font = true
	# a box that can't grow: its words step down, never under Normal's size
	var label := Label.new()
	add_child(label)
	label.text = "A long page of text. ".repeat(12)
	UiText.fit_label(label, 120.0, 40.0, 10)
	var stepped := label.get_theme_font_size("font_size")
	check(stepped < 10 and stepped >= roundi(10.0 / UiText.scale()), "fit_label steps words down to fit, no smaller than Normal (%d)" % stepped)
	label.text = "Short"
	UiText.fit_label(label, 120.0, 40.0, 10)
	check(label.get_theme_font_size("font_size") == 10, "and leaves words that fit at full size")
	label.queue_free()
	# saved and read back; nonsense falls back to Normal
	Settings.text_size = Settings.TextSize.LARGE
	Settings.save()
	Settings.text_size = Settings.TextSize.NORMAL
	Settings.load_settings()
	check(Settings.text_size == Settings.TextSize.LARGE, "the choice is saved and read back")
	var config := ConfigFile.new()
	config.load(TEST_PATH)
	config.set_value("text", "size", 99)
	config.save(TEST_PATH)
	Settings.load_settings()
	check(Settings.text_size >= 0 and Settings.text_size < Settings.TEXT_SIZE_NAMES.size(), "a bad saved value is put back in range")
	Settings.reset_defaults()
	check(Settings.text_size == Settings.TextSize.NORMAL, "defaults are Normal")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)
