extends Node
## Screenshots of the Merced Lake pickup volleyball game (VolleyballScreen),
## played by a steady bot after supper in summer. Needs a window.
## Run: SHOT_DIR=/tmp godot --path . res://tools/shots/volleyball_shot.tscn
## Writes volleyball_<n>.png every few seconds of play, and the result card.

const TEST := preload("res://tests/volleyball_test.gd")
const TIMES := [3.0, 5.2, 7.4, 9.6, 11.8, 14.0]


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 8
	GameClock.minutes = 19 * 60 + 5
	get_window().size = Vector2i(960, 540)
	var screen := VolleyballScreen.new()
	screen.setup([{"name": "Dutch", "look": VolleyballCourt.look_of("hsc_merced_lake_manager")},
		{"name": "Theo", "look": VolleyballCourt.look_of("hsc_merced_lake_housekeeper")}],
		{"name": "Annie Cole", "look": VolleyballCourt.look_of("hsc_merced_lake_cook", true)}, 11)
	screen.set_process(false)
	add_child(screen)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var mind := {}
	var t := 0.0
	var shot := 0
	var dt := 1.0 / 60.0
	while shot < TIMES.size():
		TEST.bot(screen.rally, rng, 0.8, mind)
		screen.rally.step(dt)
		screen._time += dt
		screen._speech.age += dt
		screen._flash.age += dt
		t += dt
		if t >= TIMES[shot]:
			screen._canvas.queue_redraw()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/volleyball_%d.png" % [dir, shot])
			shot += 1
	screen.rally.score = [7, 5]
	screen.rally.phase = VolleyballRally.Phase.OVER
	screen.games = 1
	screen.wins = 1
	screen._canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/volleyball_result.png" % dir)
	get_tree().quit()
