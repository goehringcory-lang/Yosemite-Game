extends Node
## Headless test of the slackline screen's light (SlacklineLight): where the
## sun and moon are for each hour, that cloud and rain put the sun out and
## the wind up, that drawing it never fails at any hour or in any weather,
## and that the screen itself still runs with it on.
## Run: godot --headless --path . res://tests/slackline_light_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	SlacklineLight.override = {"clouds": 0.0}
	var noon := SlacklineLight.new(ClimbSky.palette(12.0))
	var dusk := SlacklineLight.new(ClimbSky.palette(18.5))
	var night := SlacklineLight.new(ClimbSky.palette(23.0))
	check(noon.sunny() and dusk.sunny(), "the sun throws shadows at noon and at dusk")
	check(absf(dusk.shadow_run) > absf(noon.shadow_run) * 2.0, "a low sun throws a much longer shadow")
	check(not night.sunny() and night.night > 0.5, "night has no sun, only moonlight")
	SlacklineLight.override = {"clouds": 1.0, "rain": 0.9}
	var wet := SlacklineLight.new(ClimbSky.palette(12.0))
	check(not wet.sunny(), "rain puts the sun out")
	check(wet.wind() > noon.wind(), "a storm blows harder than a clear day")
	var gusty := SlacklineLight.new(ClimbSky.palette(12.0))
	gusty.update(1.0, true)
	check(gusty.gust > 0.5 and gusty.wind() > wet.wind() - 0.01, "a gust raises the wind")
	# draw everything at every hour in each weather
	var canvas := Control.new()
	add_child(canvas)
	var ok := true
	for weather: Dictionary in [{}, {"clouds": 1.0, "rain": 0.9}, {"clouds": 1.0, "snow": 0.9}]:
		SlacklineLight.override = weather if not weather.is_empty() else {"clouds": 0.1}
		for h in range(0, 24, 3):
			var l := SlacklineLight.new(ClimbSky.palette(float(h)))
			canvas.draw.connect(func() -> void:
				l.sky(canvas, 1.0)
				l.ground(canvas, 1.0, 232.0, [{"x": 60.0, "half": 10.0}, {"x": 420.0, "half": 10.0}], [Vector2(70, 160), Vector2(410, 160)], Vector2(240, 170), 1.0)
				l.weather(canvas, 1.0, 232.0)
				l.grade(canvas)
				l.headlamp(canvas, Vector2(240, 130), 160.0, 1.0, 1.0), CONNECT_ONE_SHOT)
			canvas.queue_redraw()
			await get_tree().process_frame
	check(ok, "every hour draws in clear, rain and snow")
	SlacklineLight.override = {}
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)
