extends Node
## Films the way into the game from the title screen: the opening (the wipe,
## the pan, the logo landing, the menu), then Continue (or New Game) and the
## loading card, into the world. Needs a window (not --headless). Use
## Godot's movie writer:
##   xvfb-run godot --path . --fixed-fps 30 --write-movie /tmp/f/frame.png \
##       res://tools/shots/title_film.tscn
## then ffmpeg -framerate 30 -i /tmp/f/frame%08d.png out.mp4
## Environment:
##   FILM_NEW    1 = New Game (the opening's black words follow), else Continue
##   FILM_WAIT   seconds on the title before choosing (default 9)
##   FILM_TAIL   seconds to keep filming after choosing (default 9)

const SAVE := "user://title_film_save.json"


func _ready() -> void:
	var new_game := OS.get_environment("FILM_NEW") == "1"
	var wait := float(OS.get_environment("FILM_WAIT")) if OS.get_environment("FILM_WAIT") != "" else 9.0
	var tail := float(OS.get_environment("FILM_TAIL")) if OS.get_environment("FILM_TAIL") != "" else 9.0
	Transition.hold_long_frames = false
	SaveManager.save_path = SAVE
	var save := {"clock": {"day": 12, "season": 1, "year": 1, "minutes": 16 * 60 + 40},
		"summary": {"place": "Cook's Meadow", "saved_at": 1000}}
	FileAccess.open(SAVE, FileAccess.WRITE).store_string(JSON.stringify(save))
	var title: TitleScreen = load(TitleScreen.SCENE).instantiate()
	add_child(title)
	await get_tree().create_timer(wait).timeout
	# the timer lives on the tree, so it outlasts the change of scene
	get_tree().create_timer(tail).timeout.connect(get_tree().quit)
	if new_game:
		SaveManager.start_fresh()
		Opening.force = false
		title._start_new()
	else:
		title.select(TitleScreen.Option.CONTINUE)
