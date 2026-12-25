class_name ConditionsBoard
extends InfoSign
## The Welcome Center's board of today's conditions: the weather here and up
## high, the roads, the falls and what's on, written fresh each time you
## read it (WelcomeDesk.board_text). Reading it puts the closures on your
## calendar, as a posted closure does.


func interact(_player: Player) -> void:
	var roads: Array = []
	for key: String in Park.SEASONAL:
		if ParkGuide.closes_in_game(key):
			roads.append("road:" + key)
	Calendar.learn_all(roads, "from the Welcome Center")
	get_tree().call_group("hud", "show_info", title, WelcomeDesk.board_text())
