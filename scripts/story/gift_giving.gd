class_name GiftGiving
extends RefCounted
## Giving someone a gift (the gift button, G or LB, while facing them): pick
## something from your pack, hear their thanks, and watch a heart rise.
## NPC and Vendor call offer().


## True if [param character_id] can take a gift now and you have something.
static func possible(character_id: String) -> bool:
	return character_id != "" and Friendship.can_gift(character_id) and not Friendship.giftable_items(character_id).is_empty()


## The option text for [param item_id] in [param character_id]'s gift menu,
## tagging favorites you've already discovered.
static func choice_label(character_id: String, item_id: String) -> String:
	var item := ItemDB.get_item(item_id)
	var label := "%s (%d)" % [item.display_name, Inventory.count(item_id)]
	if Friendship.knows_love(character_id, item_id):
		label += " · Favorite"
	return label


## Runs the gift choice with [param player] for [param character_id], who is
## called [param speaker] and stands at [param anchor].
static func offer(player: Player, character_id: String, speaker: String, anchor: Node2D) -> void:
	player.can_act = false
	var box := DialogueBox.open(player)
	if not Friendship.can_gift(character_id):
		var days := Friendship.days_until_gift(character_id)
		await box.say([{"speaker": "", "text": "You've given %s something this week. Try again in %d day%s." % [speaker, days, "" if days == 1 else "s"]}])
	else:
		var items := Friendship.giftable_items(character_id)
		if items.is_empty():
			await box.say([{"speaker": "", "text": "You have no food or forage to give."}])
		else:
			var names := []
			var icons := []
			for id: String in items:
				var item := ItemDB.get_item(id)
				names.append(choice_label(character_id, id))
				icons.append(item.icon)
			names.append("Not now")
			icons.append(null)
			# their face beside the choices, as they wait to see what you have
			var pick := await box.choose("What will you give %s?" % speaker.split(" ")[0], names, speaker, icons)
			if pick >= 0 and pick < items.size():
				var before := Friendship.hearts(character_id)
				var thanks := Friendship.give(character_id, items[pick])
				if thanks != "":
					Hearts.pop(anchor)
					Sound.play("heart", 0.0, 0.0)
					Rumble.play("heart")
					var lines := [{"speaker": speaker, "text": thanks}]
					if Friendship.hearts(character_id) > before:
						var more := "%s likes you a little more (%d of %d hearts)." % [speaker, Friendship.hearts(character_id), Friendship.MAX_HEARTS]
						if HeartScenes.ready_for(character_id) > 0:
							more += " %s has something to tell you." % speaker.split(" ")[0]
						lines.append({"speaker": "", "text": more})
					await box.say(lines)
					_teach_limit(character_id)
	box.close()
	player.can_act = true


## The first-time tip about the weekly limit (Lessons "gifts"): after your
## first gift a card says each person takes one a week, so try someone else.
## It's done by giving a second person something. Old saves that have given
## to a few people never see it.
static func _teach_limit(character_id: String) -> void:
	if Lessons.knows("gifts"):
		return
	if Friendship.gifted.size() >= 3:
		Lessons.learn("gifts")
		return
	Lessons.begin("gifts")
	if Friendship.gifted.size() >= 2:
		Lessons.did("gifts", "other")
