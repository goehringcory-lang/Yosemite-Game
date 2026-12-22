extends Node
## No file or folder may have a name Windows keeps for itself (con, prn, aux,
## nul, com1-9, lpt1-9, with any ending): a repository holding one can't even
## be checked out there, so the Windows build fails. assets/vistas/*/aux.webp
## did this until it was renamed.
## Run: godot --headless --path . res://tests/portable_names_test.tscn
## Exit code is the number of failed checks.

var _reserved := RegEx.create_from_string("(?i)^(con|prn|aux|nul|com[1-9]|lpt[1-9])(\\..*)?$")
var _bad: Array[String] = []


func _ready() -> void:
	_walk("res://")
	for path in _bad:
		print("FAIL  Windows can't hold the name of " + path)
	print("%s: %d failure(s)" % ["OK" if _bad.is_empty() else "FAILED", _bad.size()])
	get_tree().quit(mini(_bad.size(), 125))


func _walk(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for file in dir.get_files():
		if _reserved.search(file):
			_bad.append(path + file)
	for sub in dir.get_directories():
		if _reserved.search(sub):
			_bad.append(path + sub)
		_walk(path + sub + "/")
