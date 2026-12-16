extends Node
## Prints how long the engine + autoloads took before the first scene, in ms.
func _ready() -> void:
	print("BOOT first scene ready at ", Time.get_ticks_msec(), " ms since engine start")
	get_tree().quit()
