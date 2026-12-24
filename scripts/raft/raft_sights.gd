class_name RaftSights
extends RefCounted
## The three great views from the river, looked up at from the raft: the real
## thing, painted from where the raft is (tools/vistas/bake.py raft), over the
## bow with a paddle across it (tools/vistas/near.py river), and a line from
## whoever's along. River.sights says where on the river each comes.

const VIEWS := {
	"half_dome": {
		"title": "Half Dome from the Merced",
		"painted": {"view": "raft_half_dome", "center": "half_dome", "rise": [-9.0, 1.5]},
		"words": {
			"raft_opal": "It's behind you when you put in and behind you all the way down. I row backwards some days, just for that.",
			"greg": "Huh. Would you look at that. You could fit about a million trout in there, stacked. I worked it out once.",
			"jennie_curry": "I've pointed at it over breakfast ten thousand times, dear. I don't believe I ever sat down and looked.",
			"john_muir": "See how it stands, down there in the water as well as up here! The river has carried it all day and never tired.",
			"": "Half Dome stands at the head of the Valley, and again in the river, upside down.",
		},
	},
	"yosemite_falls": {
		"title": "Yosemite Falls from the Merced",
		"painted": {"view": "raft_yosemite_falls", "center": "yosemite_falls", "rise": [-10.0, 3.0]},
		"words": {
			"raft_opal": "Two thousand four hundred and twenty-five feet, top to bottom. And then it joins us, like it's nothing.",
			"greg": "All that water, partner, and it ends up right here under us, taking it easy. I like that. I like that a lot.",
			"jennie_curry": "Guests ask me when it's turned on. I tell them May, dear, and that there's no extra charge.",
			"john_muir": "It sways like a thing alive! From the ledge behind it I once saw the moon through the falling water.",
			"": "Upper fall, cascades and lower fall, one over another, with the meadow in front.",
		},
		"dry": {
			"raft_opal": "It's a wet spring and a short summer up there. By August it's mostly a stain and a good story.",
			"greg": "Gone fishing. That's what that means. The falls went fishing, partner.",
			"jennie_curry": "Closed for the season, dear. It has been very good about opening again.",
			"john_muir": "The fall is asleep. Come back with the snow behind it, and you will hear it from here.",
			"": "The streak down the wall is where the falls will be, once there's snow to melt again.",
		},
	},
	"sentinel_rock": {
		"title": "Sentinel Rock from the Merced",
		"painted": {"view": "raft_sentinel_rock", "center": "sentinel_rock", "rise": [-20.0, -3.0]},
		"words": {
			"raft_opal": "That's the one that tells me we're nearly down. Three thousand feet of sign, and people still miss the beach.",
			"greg": "Looks like the dorsal fin on something, doesn't it? I try not to think about the rest of it.",
			"jennie_curry": "It looks like a gentleman waiting to be asked to dance. It's waited very politely.",
			"john_muir": "All else was planed away and that left standing! The glacier tried its strength on it and went by.",
			"": "Sentinel Rock stands straight up out of the pines, close enough to lean back for.",
		},
	},
}


## True once Yosemite Falls is down to a stain on the wall, late in summer.
static func falls_dry() -> bool:
	return Seasons.waterfall_flow("yosemite") < 0.18


## Shows [param id] full screen, and waits until it's been looked at.
static func show(player: Player, id: String) -> void:
	var view: Dictionary = VIEWS[id]
	var with := Rafting.mate
	var words: Dictionary = view.words
	if view.has("dry") and falls_dry():
		words = view.dry
	var weather := Weather.today()
	var moment := {
		"title": view.title, "painted": view.painted, "hour": GameClock.minutes / 60.0,
		"cover": float(weather.get("clouds", 0.25)), "season": GameClock.season, "foreground": "river", "mood": "happy", "dry": falls_dry(),
	}
	var name: String = Rafting.MATES.get(with, {}).get("name", "")
	await Backcountry.show_view(player, moment, {"who": name, "text": words.get(with, words[""])})
