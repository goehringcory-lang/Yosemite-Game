class_name HeartMemories
extends RefCounted
## What a friend remembers of your answer in each heart scene, in the order
## of its options (HeartScenes.SCENES): "recall" opens their 5-heart scene,
## by what you said at 3; "later3" and "later5" come up in passing some days
## after (HeartScenes.later_line).

const MEMORIES := {
	"james_lamon": {
		"recall": ["Still talking to my trees every day? The west row's been looking smug.", "Nobody's looking out here, if you care to say good evening to a tree.", "You've had a while with my trees now. Said anything to 'em yet?"],
		"later3": ["Told the trees you're a regular talker. They took it well.", "A deer looked up when you passed my orchard. Your secret's out.", "The trees are still waiting to hear from you. They're patient. Mostly."],
		"later5": ["In a heartbeat, you said. Best start laying in firewood, then.", "Strung up more apples today. You did say you'd winter with enough of 'em.", "Winter's long up here. When you miss people, come find your neighbor."],
	},
	"galen_clark": {
		"recall": ["I looked in on the big trees. You'd put them first, and they're standing yet.", "I walked the meadows this morning. You said you'd look after those first.", "You said the people come first. I've been watching you keep your word."],
		"later3": ["A visitor asked me how old the big trees are. I thought of you, minding them.", "The meadow grass is coming along. I expect you've noticed.", "Had a quarrel to settle at the gate. That's the people part. I could have used you."],
		"later5": ["The view from the top, you said. Stop halfway once, for an old man.", "Met a fellow on the trail with a fine tale. The people on the way, just as you said.", "I took the long way round today, for nothing but the walking."],
	},
	"bridget_degnan": {
		"recall": ["I saved you the heel of a warm loaf. You did say nothing beats it.", "I baked one in the coals last night, for your campfire sake. Burnt it, mind.", "You look like you've had a long climb. Sit, and everything will taste grand."],
		"later3": ["Fresh bread's just out. I thought of you before I'd the oven door shut.", "You smell of woodsmoke. Been cooking on a stick again, have you?", "Go on, climb something. Then come back and tell me my bread's the best."],
		"later5": ["More bakeries, you said! I've still not forgiven you.", "Took a loaf round to a sick neighbor. You'd have approved, sure.", "The crowds are in. I'm feeding every one, and thinking how you'd hide."],
	},
	"dick_leonard": {
		"recall": ["Still hunting a partner who never falls? Let me show you why I'd take a catcher.", "You said a partner is someone who catches you. So let me show you how.", "A partner who makes you laugh, you said. He still has to know this part."],
		"later3": ["I fell off a boulder yesterday. So much for partners who never fall.", "Soft catch, remember. Like the egg. You were the one who said catching matters.", "I heard a fine joke at the belay and saved it for you."],
		"later5": ["How was the view from your last ledge?", "Climbed with old friends Sunday. You had it right about that.", "Still seeing if you can? I expect you can."],
	},
	"jules_eichorn": {
		"recall": ["Still playing a little? Listen. This place has a tune.", "Not a note, you told me. You needn't play one to hear this.", "You listen to the radio. Come and hear the station with no dial."],
		"later3": ["Did you play today? A little counts. It all counts.", "You climbed past just now in perfect time. Not a note, indeed.", "Anything good on the radio? I'd settle for a song."],
		"later5": ["Have you thanked that teacher yet? I'd be glad to hear you had.", "I saw you laughing with a friend. There's your lesson for the day.", "The mountains are giving lessons this morning. No charge."],
	},
	"bestor_robinson": {
		"recall": ["Since you always plan, you're down for a quarter past. Splendid punctuality.", "You plan the big days, you said. I've put this down as a big one.", "You just go, you told me. Well, go this way. I've planned it."],
		"later3": ["I've started a second list. I thought you'd want to know.", "Is today a planned day or a surprise? Either way, carry water.", "I wrote your name on a list, so one of us knows where you are."],
		"later5": ["Water: two quarts. I thought of you as I wrote it.", "A good partner, you said. It remains the best item on any list.", "Have you your way down worked out? Of course you have."],
	},
	"jennie_curry": {
		"recall": ["A good bed, you said makes a camp. I've had every mattress turned.", "Good food, you said. Pie's in the oven, so don't dawdle.", "Good company, you said. Well, here I am, and you're very welcome."],
		"later3": ["Oh, my! I fluffed forty pillows today and thought of you.", "Sit and eat something. You're the one who knows food matters.", "The porch is full of company tonight. Do pull up a chair."],
		"later5": ["You'd have kept the camp, you said. Some mornings I need to hear it.", "I put my feet up for ten whole minutes. That was your idea of it.", "I asked for help with the tents today. You're a dear to suggest it."],
	},
	"george_anderson": {
		"recall": ["Ye said absolutely. I've been sizing ye up for a harness ever since.", "With my iron, ye said. I've forged a spare bolt, just in case.", "Not a chance, ye said. Then keep your feet on this good flat ground."],
		"later3": ["I see ye eyeing the Dome. Absolutely, was it?", "My iron's holding. Say the word and it's yours to stand on.", "Still not a chance? Aye, that's maybe the wiser answer."],
		"later5": ["Getting there first, is it? Then off ye go, and don't wait for me.", "Showed a lad the way today. I thought ye'd like that.", "Going together, ye said. I'll not lie, it's better with two."],
	},
	"clare_hodges": {
		"recall": ["In a heartbeat, you said. Here. Stand like a ranger for a minute.", "You wanted the horse too. He's not available. The walk is.", "The hat's not your style. The rounds don't require one."],
		"later3": ["Hat's on the peg if your heart's still beating that way.", "The horse asked after you. He didn't. But he looked up.", "Spotted you without a hat. Very much your style."],
		"later5": ["Counted today: two deer, one coyote, one person who cares about them.", "Three lost visitors found before noon. You'd have been pleased.", "The land's quiet this morning. I left it that way."],
	},
	"ansel_adams": {
		"recall": ["Half Dome, you said. Come and see it the way I wait for it.", "You'd photograph the people. Then watch the light find them.", "Something small, you said. Splendid. Look down as we walk."],
		"later3": ["The Dome was superb at five. Did you catch it?", "I made a portrait today and thought of you. Nobody blinked.", "A lichen held me for twenty minutes. I blame you."],
		"later5": ["Exactly as it is, you said. I exposed a plate for that today.", "Saw someone teaching a child the fall's name. Through its people, yes?", "You've come back again. That's the whole of your answer, kept."],
	},
	"james_mccauley": {
		"recall": ["Every penny, you said! I like you more for it each day.", "It should be free, you said. This one is, and don't spread it around.", "Depends on the view, you said. Well, judge this one, folks. I mean you."],
		"later3": ["Sold three tickets this morning. Told them you'd vouch.", "No toll today. I'm not saying you shamed me into it.", "I've a view here worth a penny and a half. Come argue."],
		"later5": ["Cut any new trail lately? I'll want to set the toll.", "Started your tradition yet? Mine began with less.", "Heard a fine story about you. Had it improved by noon."],
	},
	"enid_michael": {
		"recall": ["You liked the ones with flowers. Come and meet one properly.", "Something you can eat, you said. Then you'd better know it well.", "You chose the big trees. Come and look at the small thing under them."],
		"later3": ["A new flower opened this morning. Please go and say its name.", "Found the miner's lettuce coming up. Never take the last one.", "I counted rings on a fallen limb and thought of your big trees."],
		"later5": ["I taught two children the names today, as you'd have them learn.", "Someone left the flowers where they grew. You'd have been proud.", "Look closely at the next rock you pass, please. There's lichen."],
	},
	"royal_robbins": {
		"recall": ["Fast, you said. Then walk slowly with me once, and look.", "Clean, you said. I'd like to show you a crack that stayed that way.", "Any way you can, you said. There are better ways. Look."],
		"later3": ["How long did your last climb take? More to the point, how did it go?", "Passed a clean crack today. The next party will thank someone.", "Any way you can is a start. Then ask what it cost the rock."],
		"later5": ["Judgment. You named it. I saw you turn around, and I approved.", "Check your gear. You put it first, so check it.", "Warren told a joke. It was not funny. You would have laughed."],
	},
	"john_salathe": {
		"recall": ["Whenever you can, you make things. Good. Come, listen to the steel.", "You want to learn, you said. So. I will show you.", "You mostly break things. Ja. Steel is difficult to break."],
		"later3": ["What have you made this week? Show me when it is finished.", "I have an offcut of axle. It is yours when you wish to learn.", "Have you broken anything today? Bring it to me."],
		"later5": ["Never, you said. I started a new thing this morning.", "Sometimes, you said. Not today. Today it is not too late.", "In fifty years I will ask you. I will be very old."],
	},
	"warren_harding": {
		"recall": ["The right climb, you said. Come look at mine and tell me if it is.", "You'd go fast. Fine. Walk fast, then. The wine's waiting.", "Only with good company. Well, you'll have to settle for me."],
		"later3": ["Found your right climb yet? Don't ask the rangers.", "Saw you hurrying. Still a fast one, huh?", "Company's here. Good is a matter of opinion."],
		"later5": ["Told some fool you were brave. He didn't argue. Much.", "You're kind, it says here. Don't let it get around.", "Had any fun today? I'm keeping score."],
	},
	"beverly_johnson": {
		"recall": ["You'd just climb. Good. Come look at where.", "Come and see, you said. So come and see.", "We're the climbers, you said. Then look at our wall."],
		"later3": ["Nobody asked where the men were today. Quiet morning.", "I told someone to come and see. They came.", "We're still the climbers. I checked twice."],
		"later5": ["Come down safe today. Your friends are counting.", "Call your family. I mean it.", "Everyone in the meadow asked after you. Nice."],
	},
	"john_muir": {
		"recall": ["Up the highest peak, you said! Come, lift your eyes from here first.", "Down to the sea, you said. Every drop at our feet is going there!", "Right here, you said. Oh, there is no better answer. Come and see it."],
		"later3": ["The peaks are singing this morning! You'd hear them best from the top.", "I watched the creek set off for the sea and wished it well for you.", "Still right here? So is the whole of creation, thank goodness."],
		"later5": ["Look up! I say it to everyone now, and give you the credit.", "I slowed down today, and found a water ouzel for my pains.", "I've filled another notebook page. You would have filled two."],
	},
	"wren_alvarez": {
		"recall": ["You said you totally felt that way. Okay, so come see where I hide out.", "A little, you said. Same. Come on, there's a spot for that.", "You never felt like that?! Lucky. Fine, I'll show you where I did."],
		"later3": ["Okay, I met a new person today and didn't hide. Progress, right?", "Do you still feel it, a little? I've got a spare chalk bag and time.", "Still loving it here? Good. It's rubbing off."],
		"later5": ["You said definitely. I've been saying it to myself on the slab.", "Crazy not to hire me, you said. Marty is apparently crazy.", "Back by one, got it. I'm writing it on my hand."],
	},
	"ahwahnee_chef": {
		"recall": ["Pan-fried, you said. Ah, a person of sense.", "Over a campfire, you said. Barbaric. Delicious.", "Back in the river, you said. My friend, you break a chef's heart."],
		"later3": ["The butter is hot. I thought of you and did not burn it.", "You smell of smoke. I will not ask what you did to the fish.", "I let one trout go this morning. Only the one. Do not tell."],
		"later5": ["Page one of the cookbook is trout. You insisted.", "Bring me something foraged. The cookbook has an empty page.", "The bread pudding goes in the book. Madame Degnan will gloat."],
	},
	"mountain_shop": {
		"recall": ["Every time, you said. Good. Watch anyway.", "When you remember, you said. So here's your reminder.", "You said that's what I'm for. Hey, now. Come learn it."],
		"later3": ["Checked your sling today? You said every time.", "This is me, reminding you. Check your gear.", "I'm still for that. Bring it in."],
		"later5": ["Still around. Good. Coffee's in the back.", "It's next season somewhere. I'm asking.", "Where else would you go. Exactly."],
	},
	"greg": {
		"recall": ["Like it was yesterday, huh? Then come look at some water, partner.", "Barely remember it? We've got to fix that. Come on.", "Still waiting? Partner, not for long. Walk with me."],
		"later3": ["Saw a little guy about yea big. Looked like your first one.", "Catch anything you'll remember this time?", "Those fish are waiting on you same as you're waiting on them. Huh?"],
		"later5": ["For the story, you said. He'd make a good one. Still down there.", "Never keep him, you said. He sends his thanks.", "Hungry? Stay away from my bridge, partner."],
	},
	"jo_tolliver": {
		"recall": ["Stay put, you said. Right answer for lost. Walk with me anyway.", "Find water, you said. Good. Walk with me.", "You'd keep walking. Yeah. Walk with me and we'll talk about it."],
		"later3": ["Stay put means stay put. Just checking.", "Carry water so you don't have to go find it.", "If you keep walking, tell someone which way."],
		"later5": ["The team. Yeah. You're on the list.", "Ran drills today. Thought of you.", "Somebody waited up for a climber last night. She came down."],
	},
	"mateo_reyes": {
		"recall": ["Of course you name your gear. Come meet a few of mine.", "Naming gear is weird, you said. Weird, huh? Come anyway.", "Only your rope gets a name. Then you'll understand these."],
		"later3": ["How's the gear family? Everyone accounted for?", "Named a carabiner today. Thought you'd want to disapprove.", "Say hello to your rope for me."],
		"later5": ["Someday, for sure, you said. Still holding you to it for me.", "You said I don't need to. Some days that helps a lot.", "You said you'd climb it with me. Radio's quiet. Just saying."],
	},
	"michael_kochakji": {
		"recall": ["Keep holding it, you said. So I have. Come see.", "Send it home, you said. I've got the label half written.", "Go and find them, you said. Walk with me while I think about it."],
		"later3": ["Mosquito's box is still on the shelf. Don't tell the postmaster.", "I looked up the return address. I haven't done more than look.", "Asked a hiker from the south about Mosquito. No news yet."],
		"later5": ["Trail's in good shape, I hear. You did say I should go.", "Sorted two hundred pieces today. Needed here, apparently.", "Still waiting on that walk. My boots are by the door. I said nothing."],
	},
	"thomas_hill": {
		"recall": ["You look first at the light on the rock. Come, it is just arriving.", "Water and mist, you said. Then you will want to stand here.", "The people, you said. A painter forgets them. Come and remind me."],
		"later3": ["The light was burnt sienna on the cliffs this morning. I saved you none.", "I have been laboring at mist all week, if you please.", "I put a figure into the canvas. That is your doing."],
		"later5": ["Every season, you said. I have stretched four canvases to match.", "The light is turning. I expect you are looking.", "I am told your camera is faster than my brush. I do not care to know."],
	},
	"francois_matthes": {
		"recall": ["You saw the path of the ice. Splendid! Then you will enjoy this.", "A thousand climbs, you said. The joints make them. Observe.", "Home, you said. It has a long history, your home. Come."],
		"later3": ["I found a fine erratic today. It has traveled farther than you.", "Those cracks you climb are joints. I thought of you at every one.", "Is it still home? It has been one for a very long while."],
		"later5": ["How much time? I revised my figure again. Precisely the joy of it.", "A slab peeled off above the road. You asked why. So do I.", "What comes next? Erosion, I am confident. The rest I cannot say."],
	},
	"tie_sing": {
		"recall": ["Something hot after dark, you said. The pot's on. Come.", "Something you carried far. Then you know what food weighs.", "Anything someone else cooked. Good, sit where I can see you."],
		"later3": ["Stew stays hot till you come. After dark is best.", "Carried flour eight miles today. It'll taste of it.", "I cooked, so you'll like it. That was the rule."],
		"later5": ["A peak with your name, you said. Pick a plain one. They last.", "Found a stretch of trail that needs a name. Yours is short enough.", "Nothing at all, you said. I set you a place anyway."],
	},
	"arthur_bellamy": {
		"recall": ["Winter flour, you said. Much obliged, that's my heaviest sack.", "Mail from home, you said. Well now, come see the sorting.", "Fresh climbers, you said. Last train brought three, all hungry."],
		"later3": ["Flour's in, folks say you can smell the bread from here.", "Nothing for you in the mail yet. I looked twice.", "Climbers came in on the morning freight. Green as redbud leaves."],
		"later5": ["Redbud's coming along. I've got an eye on it for you.", "Well now, pull up a crate. Conversation's what you came for.", "Express shelf's been restocked. I thought of you, naturally."],
	},
	"marit_solberg": {
		"recall": ["First chair, you said. Then you wake early. Come and look.", "The track to Glacier Point, you said. Walk the start with me.", "Cocoa by the fire, you said. Snow first. Cocoa after, please."],
		"later3": ["First chair is yours if you beat me. You will not.", "I waxed with blue klister this morning. The track was calling you.", "I made cocoa. You have not earned it yet. Kick, and glide."],
		"later5": ["It is very quiet up here today. You would like it.", "A student fell ten times and laughed. You were right about them.", "Good corduroy this morning. The snow itself, yes?"],
	},
	"nic_fiore": {
		"recall": ["Too fast scares you? Good, we walk. Very slow.", "Falling down, you said. Everybody falls. Come, I show you nothing bad happens.", "The chairlift! My friend, today we walk."],
		"later3": ["You want to go slow? Make the pizza with your skis.", "I fell this morning. On purpose. Mostly.", "The chairlift asked about you. It is very gentle today."],
		"later5": ["You said you'd teach skiing. I have a class at ten. Joking. Maybe.", "Climbing, you said you'd teach. The bunny hill is also a climb.", "Patience, you said. A boy took one hour to stand up. I thought of you."],
	},
	"cobble": {
		"recall": ["Best part's the rock, you said. Come meet one.", "The crew, you said. Good on you. Crew walks this way.", "Nobody knowing, you said. Don't make it weird. Come see."],
		"later3": ["Found a beauty of a rock today. You'd have wept.", "Crew says hi. Crew also says bring snacks.", "Set a step this morning. Nobody saw. Perfect."],
		"later5": ["The whole summer goes up with him, you said. Still thinking about that.", "Saw a good box. Next year's bear starts somewhere.", "Thinking about nothing at all. Highly recommend. You taught me."],
	},
	"dara_whitlow": {
		"recall": ["The Milky Way first, you said. It's up there now. Come on.", "A shooting star, you said. You can't book one. We can still look.", "Too many to count, you said. Let's start with one."],
		"later3": ["The Milky Way rose a little after ten last night. Did you see?", "I saw a slow green one from the east. I wished you'd had it.", "I counted to two hundred, then lost my place. Your fault."],
		"later5": ["It's not scary, you said. A kid believed me tonight.", "I took a reading. Still dark. Worth saving, like you said.", "Just look up. I used your words on a whole group."],
	},
	"tina": {
		"recall": ["Somebody ran behind you, you said. I've thought about that. Come and sit a minute.", "You taught yourself, you said, knees and all. You've earned a sit-down.", "Still learning, you said. I've seen you ride. You can stop saying that."],
		"later3": ["I let go of a kid's seat this morning. She got as far as the third post. I thought of you.", "I put fresh bandages under the counter. No reason. How are your knees?", "I saw you take that last bend. You were looking right where you wanted to go."],
		"later5": ["Wind in the trees again today. I wrote it down. That's forty-one.", "I coasted in from the Chapel this morning without one pedal. You started something.", "You're still at the top of the list, by the way. Nothing's come close."],
	},
	"joseph_grinnell": {
		"recall": ["Where it was. Good. Note this place, then.", "What it was doing, you said. Come and watch something do it.", "The weather. Sound. Note it now: fair, light wind."],
		"later3": ["A junco on the north side of the path, nine forty. Note the place.", "Chipmunk, caching seed. You would have written the verb.", "Cloud by noon yesterday. I entered it and thought of you."],
		"later5": ["Heard a coyote at dusk. It did not need your defense tonight.", "Tracks of a lion, three days old. Say nothing to the stockmen.", "Pika on the talus, carrying hay. Somebody should speak for it."],
	},
}
