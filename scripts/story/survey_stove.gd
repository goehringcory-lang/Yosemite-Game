class_name SurveyStove
extends Station
## The U.S. Geological Survey's camp stove at Ostrander Lake, under Tie
## Sing's cook fly (TieSingKitchen). A Station whose recipes need a stove
## (the plum pudding), usable while one of his stories is under way, and
## every summer and fall once "White Linen on the Rim" is done.


func _init() -> void:
	station = "stove"
	display_name = "The Survey's stove"


func get_prompt() -> String:
	return "Cook: the Survey's stove" if TieSingKitchen.stove_open() else "Look at the stove"


func interact(player: Player) -> void:
	var why := TieSingKitchen.stove_refusal()
	if why != "":
		DialogueBox.say_to(player, [{"speaker": "", "text": why}])
		return
	await super.interact(player)
