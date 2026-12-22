class_name HeartStages
extends RefCounted
## Where each friend takes you in their heart scenes and what they do there
## (HeartStage plays it; the words are HeartScenes'). James Lamon's two are
## written out beat by beat; the rest are built from a few choices:
##
##   "invite"  said before setting off
##   "go"      where to: a step from where they stand, [spawn name, offset],
##             or one of those by area ({region id: ..., "": ...})
##   "look"    which way the two of you turn when you get there
##   "do"      what they do as they say each of the three lines
##   "react"   what happens for each of your three answers
##   "sit"     (5 hearts) you both sit
##
## A gesture is one or more words (HeartStage.GESTURES), by commas.

## Said instead when it's too late in the day to go anywhere.
const WAIT := {
	"galen_clark": "Come by while there's light. There's something I'd have you see.",
	"bridget_degnan": "Come round in daylight, so. I've something to show you.",
	"dick_leonard": "Come by while it's light. There is something I want to show you.",
	"jules_eichorn": "Come back in daylight. There's something I want you to hear.",
	"bestor_robinson": "Daylight hours only, I'm afraid. Come back and I'll show you.",
	"jennie_curry": "Oh, my, it's late. Come by in daylight, dear, and I'll show you.",
	"george_anderson": "Come back while it's light. I'll not show ye this in the dark.",
	"clare_hodges": "Come back in daylight. I've something to show you.",
	"ansel_adams": "The light's gone. Come back with the sun and I'll show you.",
	"james_mccauley": "Come by in daylight, folks. There's nothing to see for your money now.",
	"enid_michael": "Please come by while it's light. I've something to show you.",
	"royal_robbins": "Come by in daylight. I want you to see something.",
	"john_salathe": "Come when it is light. I will show you something.",
	"warren_harding": "Come by when there's light. I'm not tripping over things for you.",
	"beverly_johnson": "Come by in daylight. I'll show you something.",
	"john_muir": "Come back with the sun! I have something to show you.",
	"wren_alvarez": "Okay, come back when it's light? I want to show you something.",
	"ahwahnee_chef": "Come back by daylight. At this hour I show nothing to anyone.",
	"mountain_shop": "Come back in the daytime. Got something to show you.",
	"greg": "Come find me in daylight, partner. Got something to show you.",
	"jo_tolliver": "Come back in daylight. Something to show you.",
	"mateo_reyes": "Come back in daylight? Something I'd like you to see.",
	"michael_kochakji": "Come by in daylight. There's something I'd like you to see.",
	"thomas_hill": "Do come back by daylight. I have something to show you.",
	"francois_matthes": "Come back by daylight. The evidence cannot be read in the dark.",
	"tie_sing": "Come back in daylight. I want to show you something.",
	"arthur_bellamy": "Well now, come back by daylight. I've something to show you.",
	"marit_solberg": "Come back in daylight, please. I want to show you something.",
	"nic_fiore": "Come back with the daylight, my friend. I show you something.",
	"cobble": "Come back when there's light. Got something to show you.",
	"dara_whitlow": "Come find me by day, or after dark. Between is for supper.",
	"joseph_grinnell": "Return by daylight. There is something to record.",
}

const STAGES := {
	"james_lamon": {
		3: {
			"invite": "Got a minute? Come see my orchard. It's only a step.",
			"wait": "Come by while it's light. I've something to show you.",
			"beats": [
				["walk", Vector2(-84, 0)],
				["cut", "curry_village", Vector2(3112, 1300)],
				["walk_to", Vector2(2822, 1198)],
				["beside"],
				["face", Vector2.UP],
				["pan", Vector2(-10, -40)],
				["pose", CharacterSheet.Col.REACH, 1.4],
				["say", 0],
				["face", Vector2.LEFT],
				["pan", Vector2(-60, -30)],
				["say", 1],
				["pan", Vector2.ZERO],
				["face_you"],
				["say", 2],
				["ask"],
				["react"],
				["reply"],
				["face", Vector2.UP],
				["pose", CharacterSheet.Col.REACH, 0.8],
				["pose", CharacterSheet.Col.ARMS_UP, 0.5],
				["pose", CharacterSheet.Col.REACH, 0.6],
				["hand_over"],
				["end"],
			],
			"react": [
				# every day: the two of you say hello to a tree
				[["face", Vector2.UP], ["you_face", Vector2.UP], ["wave", 1.4], ["you_wave", 1.2], ["emote", "glad"], ["face_you"]],
				# only when nobody's looking: he checks that nobody is
				[["face", Vector2.LEFT], ["wait", 0.5], ["face", Vector2.RIGHT], ["wait", 0.5], ["face", Vector2.LEFT], ["wait", 0.35], ["face_you"], ["emote", "glad"]],
				# not yet: he shows you how it's done
				[["face", Vector2.UP], ["pose", CharacterSheet.Col.REACH, 1.2], ["emote", "question"], ["face_you"]],
			],
		},
		5: {
			"invite": "Walk with me. There's a thing I can only show you where it's quiet.",
			"wait": "Come by while it's light. I've something to show you.",
			"beats": [
				["recall"],
				["walk_to_spot", "north_gate", Vector2(0, 40)],
				["beside"],
				["face", Vector2.UP],
				["you_face", Vector2.UP],
				["wait", 0.4],
				["sit"],
				["pan", Vector2(0, -86)],
				["wait", 2.6],
				["pan", Vector2(0, -40)],
				["say", 0],
				["say", 1],
				["say", 2],
				["wait", 1.4],
				["ask"],
				["react"],
				["reply"],
				["wait", 1.0],
				["pan", Vector2.ZERO],
				["stand"],
				["hand_over"],
				["end"],
			],
			"react": [
				[["emote", "surprised"], ["wait", 0.6]],
				[["emote", "glad"], ["wait", 0.6]],
				[["emote", "thinking"], ["wait", 1.2]],
			],
		},
	},
	"galen_clark": {
		3: {"invite": "Walk with me as far as the north gate. An old man likes company.", "go": ["north_gate", Vector2(40, 30)], "look": Vector2.UP,
			"do": ["sit", "glance", "stand"], "react": ["up,reach,glad", "crouch,you_crouch,glad", "you_wave,wave,glad"]},
		5: {"invite": "Come and sit by the fire ring with me. I've a thing to tell.", "go": ["galen_fire", Vector2(-56, 24)], "look": Vector2.RIGHT, "sit": true,
			"do": ["thinking", "", ""], "react": ["up,you_up,pause", "you_wave,wave", "stand,arms,glad"]},
	},
	"bridget_degnan": {
		3: {"invite": "Step out from the oven with me a minute, would you?", "go": Vector2(-140, 40), "look": Vector2.DOWN,
			"do": ["stir", "arms", "glad"], "react": ["reach,glad", "crouch,stir,glad", "arms,glad"]},
		5: {"invite": "Walk out with me. I've been on my feet since five.", "go": Vector2(-150, -20), "look": Vector2.DOWN, "sit": true,
			"do": ["thinking", "", "glad"], "react": ["surprised,arms", "wave,glad", "thinking,pause"]},
	},
	"dick_leonard": {
		3: {"invite": "Come over here. This is easier to show than to tell.", "go": ["camp_4_fire", Vector2(-64, -24)], "look": Vector2.LEFT,
			"do": ["coil", "coil", "arms"], "react": ["glance,thinking", "you_reach,haul,glad", "glad,you_wave"]},
		5: {"invite": "Take a turn with me. I think better walking.", "go": Vector2(-180, 60), "look": Vector2.UP, "sit": true,
			"do": ["", "up", ""], "react": ["up,you_up,pause", "you_wave,wave,glad", "stand,arms"]},
	},
	"jules_eichorn": {
		3: {"invite": "Come along. There's a quiet spot where you can hear things.", "go": Vector2(-150, -60), "look": Vector2.UP,
			"do": ["reach", "thinking", "up"], "react": ["reach,you_reach,glad", "wave,glad", "crouch,thinking"]},
		5: {"invite": "Walk with me toward the Apron. I want to tell you about a climb.", "go": ["apron_trailhead", Vector2(120, -60)], "look": Vector2.UP, "sit": true,
			"do": ["up", "", "thinking"], "react": ["pause,glad", "you_wave,glad", "up,you_up,sparkle"]},
	},
	"bestor_robinson": {
		3: {"invite": "This way, please. I've allowed four minutes for the walk.", "go": Vector2(-130, 50), "look": Vector2.DOWN,
			"do": ["crouch", "reach", "arms"], "react": ["glad,you_reach", "thinking,glad", "surprised,arms"]},
		5: {"invite": "Come with me. I want to look up at the wall while I say this.", "go": ["apron_trailhead", Vector2(150, -20)], "look": Vector2.UP,
			"do": ["up", "thinking", ""], "react": ["reach,glad", "you_wave,wave", "up,you_up,glad"]},
	},
	"jennie_curry": {
		3: {"invite": "Come along, dear. I'll give you the tour, such as it is.", "go": ["pavilion_door", Vector2(-64, 96)], "look": Vector2.UP,
			"do": ["reach", "arms", "glad"], "react": ["thinking,glad", "stir,glad", "wave,you_wave"]},
		5: {"invite": "Sit with me where the campfire program is. I need the rest.", "go": ["amphitheater", Vector2(-72, 40)], "look": Vector2.UP, "sit": true,
			"do": ["thinking", "", "glad"], "react": ["glad,pause", "surprised,glad", "thinking,you_wave"]},
	},
	"george_anderson": {
		3: {"invite": "Come where ye can see the sky above the river, and I'll tell ye.", "go": Vector2(150, -40), "look": Vector2.UP,
			"do": ["chop", "chop,chop", "arms"], "react": ["glad,you_chop", "chop,glad", "surprised,glance"]},
		5: {"invite": "Walk up by the isles with me. It's a thing for quiet.", "go": ["isles", Vector2(-64, 30)], "look": Vector2.UP, "sit": true,
			"do": ["up", "", "thinking"], "react": ["stand,arms,surprised", "you_wave,wave,glad", "glad,pause"]},
	},
	"clare_hodges": {
		3: {"invite": "Walk my rounds with me. It's a short one.", "go": Vector2(130, 60), "look": Vector2.LEFT,
			"do": ["glance", "arms", ""], "react": ["glad,you_wave", "thinking,glad", "glance,pause"]},
		5: {"invite": "Come on. There's something I don't say in front of the station.", "go": Vector2(-180, 100), "look": Vector2.DOWN,
			"do": ["", "glance", "up"], "react": ["crouch,glad", "wave,glad", "up,you_up,glad"]},
	},
	"ansel_adams": {
		3: {"invite": "Come quickly, while the light's good. I'll explain as we go.", "go": Vector2(-140, 70), "look": Vector2.UP,
			"do": ["up", "crouch", "reach"], "react": ["up,you_up,sparkle", "you_wave,glad", "crouch,you_crouch,glad"]},
		5: {"invite": "Walk out to the meadow with me. No camera this time.", "go": ["cooks_meadow", Vector2(0, 30)], "look": Vector2.UP, "sit": true,
			"do": ["thinking", "", "up"], "react": ["pause,glad", "you_wave,wave", "stand,arms,glad"]},
	},
	"james_mccauley": {
		3: {"invite": "Step this way, folks. That's you. No charge for the walk.", "go": Vector2(-150, 60), "look": Vector2.UP,
			"do": ["arms", "reach", "glance"], "react": ["glad,arms", "surprised,glance", "thinking,glad"]},
		5: {"invite": "Come to the edge of things with me. I've a story to set straight.", "go": Vector2(150, 30), "look": Vector2.UP, "sit": true,
			"do": ["arms", "", "thinking"], "react": ["glad,pause", "wave,you_wave", "surprised,glad"]},
	},
	"enid_michael": {
		3: {"invite": "Come and look, please. You won't see it from there.", "go": {"glacier_point": ["sentinel_dome", Vector2(120, 40)], "": Vector2(120, 80)}, "look": Vector2.DOWN,
			"do": ["crouch", "reach", "crouch"], "react": ["crouch,you_crouch,glad", "reach,you_reach,thinking", "up,you_up,glad"]},
		5: {"invite": "Walk with me. I have a note to write, and you may watch.", "go": {"glacier_point": ["sentinel_dome", Vector2(-130, 60)], "": ["cooks_meadow", Vector2(-80, 30)]}, "look": Vector2.LEFT, "sit": true,
			"do": ["crouch", "", "thinking"], "react": ["reach,glad", "crouch,glad", "glance,sparkle"]},
	},
	"royal_robbins": {
		3: {"invite": "Come look at something.", "go": Vector2(-120, 60), "look": Vector2.UP,
			"do": ["up", "reach", "thinking"], "react": ["thinking,pause", "glad,reach", "glance,reach,you_reach"]},
		5: {"invite": "Walk with me. I want to say this once.", "go": Vector2(140, 80), "look": Vector2.UP, "sit": true,
			"do": ["", "up", ""], "react": ["pause,glad", "reach,glad", "glad,pause"]},
	},
	"john_salathe": {
		3: {"invite": "Come. I show you where the iron rings.", "go": Vector2(120, -40), "look": Vector2.DOWN,
			"do": ["chop", "chop,chop", "reach"], "react": ["glad,you_chop", "chop,you_chop,glad", "surprised,glad"]},
		5: {"invite": "Walk with me. It is a thing I say only sitting down.", "go": ["sar_site", Vector2(-120, 60)], "look": Vector2.UP, "sit": true,
			"do": ["up", "", "thinking"], "react": ["glad,pause", "thinking,glad", "surprised,wave"]},
	},
	"warren_harding": {
		3: {"invite": "Come look at the big stone. It's cheaper than a drink.", "go": ["the_nose", Vector2(60, 90)], "look": Vector2.UP,
			"do": ["up", "coil", "arms"], "react": ["thinking,glad", "surprised,glance", "wave,you_wave"]},
		5: {"invite": "Take a walk with a vandal. Don't tell Royal.", "go": Vector2(140, 40), "look": Vector2.UP, "sit": true,
			"do": ["glance", "", ""], "react": ["glad,pause", "surprised,thinking", "stand,arms,glad"]},
	},
	"beverly_johnson": {
		3: {"invite": "Walk out a bit. You can see the whole thing from there.", "go": Vector2(-140, 50), "look": Vector2.UP,
			"do": ["up", "coil", ""], "react": ["glad,pause", "reach,glad", "arms,you_arms,glad"]},
		5: {"invite": "Sit in the meadow with me a minute.", "go": ["the_nose", Vector2(-40, 60)], "look": Vector2.UP, "sit": true,
			"do": ["up", "thinking", ""], "react": ["you_wave,wave,glad", "thinking,pause", "glance,glad"]},
	},
	"john_muir": {
		3: {"invite": "Come! It is only a little way, and every step is a fine one.", "go": Vector2(-60, 90), "look": Vector2.UP,
			"do": ["arms", "reach", "up"], "react": ["up,you_up,sparkle", "crouch,you_crouch,glad", "arms,you_arms,glad"]},
		5: {"invite": "Walk with me! There are things that can only be said out of doors.", "go": ["soda_springs", Vector2(-80, 60)], "look": Vector2.UP, "sit": true,
			"do": ["", "reach", "arms"], "react": ["up,you_up,sparkle", "pause,glad", "crouch,thinking"]},
	},
	"wren_alvarez": {
		3: {"invite": "Okay, walk with me? I can't say this by the trailhead.", "go": Vector2(130, 40), "look": Vector2.DOWN,
			"do": ["glance", "crouch", "wave"], "react": ["glad,pause", "thinking,glad", "surprised,arms"]},
		5: {"invite": "Come on, come on. I've been waiting to tell you something.", "go": Vector2(-120, -80), "look": Vector2.UP, "sit": true,
			"do": ["", "up", "glad"], "react": ["stand,arms,surprised", "you_wave,wave,glad", "surprised,glad"]},
	},
	"ahwahnee_chef": {
		3: {"invite": "Come. Not by the stove. I will not be overheard.", "go": Vector2(-72, 16), "look": Vector2.DOWN,
			"do": ["stir", "surprised", "arms"], "react": ["stir,glad", "surprised,thinking", "sad,pause"]},
		5: {"invite": "Walk with me. A chef must leave his kitchen once a year.", "go": Vector2(80, 24), "look": Vector2.DOWN,
			"do": ["arms", "", "stir"], "react": ["stir,stir,glad", "reach,glad", "thinking,glad"]},
	},
	"mountain_shop": {
		3: {"invite": "Come round the counter. Watch how I do this.", "go": Vector2(-72, 24), "look": Vector2.DOWN,
			"do": ["coil", "reach", "coil"], "react": ["glad,you_reach", "coil,coil", "thinking,glad"]},
		5: {"invite": "Walk to the window with me. Store can wait.", "go": Vector2(64, 32), "look": Vector2.DOWN,
			"do": ["glance", "", "thinking"], "react": ["glad,pause", "thinking,pause", "glad,wave"]},
	},
	"greg": {
		3: {"invite": "Come down to the water, partner. Easier to talk with fish around.", "go": ["river_bank", Vector2(-48, 40)], "look": Vector2.UP,
			"do": ["arms", "reach", "glance"], "react": ["glad,arms", "reach,you_reach,glad", "coil,you_coil,glad"]},
		5: {"invite": "Walk up to Stoneman Bridge with me. There's somebody down there.", "go": ["stoneman_bridge", Vector2(0, 80)], "look": Vector2.UP, "sit": true,
			"do": ["thinking", "", ""], "react": ["arms,glad", "glad,pause", "surprised,glad"]},
	},
	"jo_tolliver": {
		3: {"invite": "Walk with me. I'll show you how we start a search.", "go": Vector2(-130, 60), "look": Vector2.UP,
			"do": ["glance", "crouch", "arms"], "react": ["sit,pause,stand,glad", "crouch,glad", "surprised,thinking"]},
		5: {"invite": "Come sit by the fire ring. I want to tell you about a ridge.", "go": ["camp_4_fire", Vector2(80, 20)], "look": Vector2.LEFT, "sit": true,
			"do": ["up", "", "thinking"], "react": ["you_wave,wave", "coil,glad", "pause,glad"]},
	},
	"mateo_reyes": {
		3: {"invite": "Come over to the gear. Easier if you can see it.", "go": ["sar_site", Vector2(40, 72)], "look": Vector2.UP,
			"do": ["coil", "coil", "crouch"], "react": ["glad,coil", "surprised,glance", "coil,you_coil,glad"]},
		5: {"invite": "Walk with me? Radio's on my belt. I'll hear it.", "go": Vector2(-120, 60), "look": Vector2.UP, "sit": true,
			"do": ["up", "glance", ""], "react": ["up,you_up,glad", "thinking,pause", "stand,arms,glad"]},
	},
	"michael_kochakji": {
		3: {"invite": "Come over to the shelves. There's something that's been waiting.", "go": Vector2(-64, 16), "look": Vector2.UP,
			"do": ["reach", "haul", "crouch"], "react": ["reach,glad", "haul,thinking", "surprised,pause"]},
		5: {"invite": "Step over here a minute. The mail can sort itself.", "go": Vector2(72, 24), "look": Vector2.DOWN,
			"do": ["thinking", "reach", ""], "react": ["glance,thinking", "glad,pause", "surprised,glad"]},
	},
	"thomas_hill": {
		3: {"invite": "Come and stand where I stand, if you please.", "go": Vector2(-72, 16), "look": Vector2.UP,
			"do": ["reach", "stir", "reach"], "react": ["reach,you_reach,glad", "stir,glad", "thinking,glad"]},
		5: {"invite": "Walk with me to the far wall. I wish to show you the light.", "go": Vector2(80, 16), "look": Vector2.UP,
			"do": ["reach", "", "thinking"], "react": ["stir,glad", "up,you_up,sparkle", "surprised,thinking"]},
	},
	"francois_matthes": {
		3: {"invite": "Come, come. The evidence is best read standing up.", "go": {"taft_point": ["overlook", Vector2(64, 80)], "": Vector2(-72, 20)}, "look": Vector2.UP,
			"do": ["crouch", "reach", "arms"], "react": ["glad,reach", "up,you_up,thinking", "glad,pause"]},
		5: {"invite": "Walk with me. There is a matter of some twenty years to discuss.", "go": {"taft_point": ["overlook", Vector2(-90, 90)], "": Vector2(80, 24)}, "look": Vector2.UP,
			"do": ["thinking", "crouch", ""], "react": ["thinking,glad", "reach,thinking", "up,you_up,glad"]},
	},
	"tie_sing": {
		3: {"invite": "Come sit near the fire. A man should sit to hear a story.", "go": ["survey_fire", Vector2(-48, 10)], "look": Vector2.RIGHT,
			"do": ["stir", "crouch", "stir"], "react": ["stir,glad", "haul,thinking", "glad,you_sit"]},
		5: {"invite": "Walk down to the lake with me. The pot can watch itself.", "go": ["lake", Vector2(40, 48)], "look": Vector2.UP, "sit": true,
			"do": ["up", "", "thinking"], "react": ["up,you_up,glad", "reach,glad", "pause,glad"]},
	},
	"arthur_bellamy": {
		3: {"invite": "Well now, step over here. Station agent's tour, no charge.", "go": Vector2(-64, 16), "look": Vector2.DOWN,
			"do": ["haul", "reach", "arms"], "react": ["haul,glad", "reach,glad", "glad,you_wave"]},
		5: {"invite": "Walk with me. Next train's not for a while.", "go": Vector2(72, 24), "look": Vector2.DOWN,
			"do": ["thinking", "glance", ""], "react": ["glad,pause", "you_wave,wave", "reach,glad"]},
	},
	"marit_solberg": {
		3: {"invite": "Come out on the snow with me, please.", "go": Vector2(-120, 60), "look": Vector2.DOWN,
			"do": ["crouch", "arms", ""], "react": ["arms,glad", "up,you_up,glad", "stir,glad"]},
		5: {"invite": "Walk with me to where you can see the hill.", "go": ["slopes", Vector2(-90, 0)], "look": Vector2.UP, "sit": true,
			"do": ["up", "", "thinking"], "react": ["pause,glad", "wave,you_wave,glad", "up,you_up,sparkle"]},
	},
	"nic_fiore": {
		3: {"invite": "Come, my friend. We walk to where it is flat.", "go": Vector2(120, 40), "look": Vector2.DOWN,
			"do": ["arms", "crouch", "glance"], "react": ["crouch,you_crouch,glad", "sit,surprised,stand,glad", "surprised,glad"]},
		5: {"invite": "Walk with me. I tell you a thing about wages.", "go": ["lodge", Vector2(72, 64)], "look": Vector2.DOWN, "sit": true,
			"do": ["thinking", "glad", ""], "react": ["glad,you_wave", "reach,glad", "pause,glad"]},
	},
	"cobble": {
		3: {"invite": "C'mon. Got a step to show you.", "go": ["junction", Vector2(40, 48)], "look": Vector2.DOWN,
			"do": ["chop", "crouch,haul", "arms"], "react": ["crouch,you_crouch,glad", "wave,you_wave,glad", "glance,glad"]},
		5: {"invite": "Walk out to the water with me. Crew's not invited.", "go": ["pool", Vector2(64, 64)], "look": Vector2.UP, "sit": true,
			"do": ["thinking", "arms", ""], "react": ["up,you_up,pause", "haul,glad", "pause,glad"]},
	},
	"dara_whitlow": {
		3: {"invite": "Walk a little way with me. It's easier under open sky.", "go": Vector2(-130, 90), "look": Vector2.UP,
			"do": ["up", "reach", "up"], "react": ["up,reach,you_up,sparkle", "up,surprised,you_up", "reach,you_reach,glad"]},
		5: {"invite": "Come on out to the grass with me. Let's lie low a while.", "go": ["cooks_meadow", Vector2(60, 40)], "look": Vector2.UP, "sit": true,
			"do": ["up", "", "thinking"], "react": ["you_wave,glad", "pause,glad", "up,you_up,sparkle"]},
	},
	"joseph_grinnell": {
		3: {"invite": "Come. Quietly. We may see something worth a page.", "go": Vector2(140, 60), "look": Vector2.LEFT,
			"do": ["crouch", "reach", ""], "react": ["reach,glad", "crouch,you_crouch,thinking", "up,you_up,thinking"]},
		5: {"invite": "I've a longer walk in mind. Come.", "go": Vector2(-150, 70), "look": Vector2.UP, "sit": true,
			"do": ["thinking", "", "up"], "react": ["glance,glad", "up,thinking", "crouch,glad"]},
	},
}
