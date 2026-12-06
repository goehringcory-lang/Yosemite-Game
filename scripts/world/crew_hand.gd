class_name CrewHand
extends CampSetupHand
## Someone at one of the crews' traditions (CrewTraditionSite): round the
## after-party lantern, on the sand flat for the Fletcher Creek Classic, at
## the sack-lunch table, the packer at the closing string, or a crew member
## walking home. Stands doing one thing (CampSetupHand's poses); talking goes
## to CrewTraditionsField.talk, which knows what the tradition wants.

## Who they are: a CrewTraditions.PEOPLE key, or a character id.
var who := ""
## The site's kind (CrewTraditionsField.state_for), so the talk knows where.
var kind := ""


func interact(player: Player) -> void:
	_talking = true
	velocity = Vector2.ZERO
	_face(player.global_position - global_position)
	_update_frame(false)
	_hop()
	await CrewTraditionsField.talk(self, player)
	_talking = false
	talked_to.emit()
