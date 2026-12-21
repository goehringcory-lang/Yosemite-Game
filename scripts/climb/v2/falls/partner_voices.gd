class_name PartnerVoices
extends RefCounted
## What each climbing partner says in their own words, by their id in
## ClimbProfiles.BELAYERS and the same keys as [PartnerLines.LINES] (which
## fills in any key a person has no lines for: the reasons you fell, the
## safety calls about a ledge or a backwards clip and the grades at the belay
## teach, so everyone says those the same way).
##
## The warnings (runout, scared, junk) still have to say what to do: get a
## piece in, breathe, look at the gear. Voices follow docs/WRITING.md; keep
## the lines short enough to read between two moves, and true at any hour
## and in any season.

const VOICES := {
	"wren_alvarez": {
		&"start": ["Okay. Okay. On belay! Smear with your feet, not your hands.", "On belay! I checked your knot twice. Okay, three times."],
		&"runout": ["That's a ways to the last one. Get to the next clip, okay?", "Okay, that's far. That's really far. Clip something!"],
		&"scared": ["Your leg's doing the sewing machine! Clip something and breathe.", "Hey. Hey! Breathe out. Then get that next clip."],
		&"junk": ["Is that one... are you happy with that one?", "I mean, I'd look at that piece again. I'd look twice."],
		&"crux": ["You've got this! Trust the rubber!", "This is the bit! Heels down, breathe, go!", "Okay, I'm not talking. I'm not talking. Go!"],
		&"flavour": [
			"Marty says the rubber sticks if you believe it does. I think it just sticks.",
			"I was late this morning. I ran the whole way. Worth it.",
			"I can hear the dinner line at Curry from here. Focus. Sorry.",
			"You're making that look easy. It isn't fair. Keep going.",
			"Okay, that was neat. Do that again?",
		],
		&"caught": ["Got you! Breathe.", "Got you! See? The rope works!", "I've got you! I didn't even drop my gum!"],
		&"caught_big": ["Oh my gosh! Are you okay?! I've got you!", "Whoa! I left the ground! Hang there. I've got you."],
		&"back_on": ["On belay! Go when you're ready.", "Okay, round two. I've got you."],
		&"belay_clean": ["Not one slip! Did you see that? You were there. You saw it.", "Clean! Okay, that was really good."],
		&"belay_fell": ["You fell off and you got back on. That's the whole job!", "You kept going! I'd have needed a sandwich."],
		&"top": ["We're up! That's a tick! That's a real tick!", "The top! Okay. Okay. I'm going to remember this one."],
	},
	"dick_leonard": {
		&"start": ["You are on belay. The rope runs over the top, so you can't fall far.", "On belay. Always wait to hear that before you climb."],
		&"crux": ["Trust your feet. They are stronger than your fingers.", "Slowly here. Stand up over your foot and the hand comes by itself.", "This is the hard step. Everyone finds it hard."],
		&"flavour": [
			"Holding a falling climber is like catching an egg. You give a little.",
			"Always thank your belayer. It keeps them awake.",
			"Look at your feet twice as often as your hands.",
			"We practiced falling on purpose, back in Berkeley. Best thing we ever did.",
			"There's no hurry. Nobody is keeping time but me.",
		],
		&"caught": ["The rope is tight. Take your time.", "I have you. That is what practice is for.", "There. Like catching an egg."],
		&"back_on": ["Whenever you're ready. You're on belay.", "Have another look at it, then climb."],
		&"belay_clean": ["Not one slip. Very tidy climbing.", "Well climbed. You looked before you moved, every time."],
		&"belay_fell": ["Now you know the rope holds. That's worth a slip or two.", "You slipped, you looked, you tried it another way. Good."],
		&"top": ["Well climbed. Now, what do we say to the belayer?", "That's the top. I'd be glad to hold your rope again."],
	},
	"jules_eichorn": {
		&"start": ["On belay. Take a breath first, like before the first note.", "On belay. Find the rhythm and the rest follows."],
		&"runout": ["That's a long phrase without a rest. Put a piece in.", "You're far above the last piece. Find a crack and place one."],
		&"scared": ["Your leg is playing a trill. Put a piece in, then breathe.", "Too fast. Get a piece in, breathe out, count four."],
		&"junk": ["That one sounds a little flat. Look at it again?", "Hm. Would you hang a piano on that piece?"],
		&"crux": ["Steady, steady. One note at a time.", "Here's the hard bar. Slow it down and play it clean.", "Quiet hands. Let your feet carry the tune."],
		&"flavour": [
			"Rests are part of the music. Take them when they come.",
			"Listen. The whole Valley hums if you're quiet.",
			"My students rush the easy parts too. Everyone does.",
			"That was a lovely phrase, those last few moves.",
			"Ansel would want an hour here, waiting on the light.",
		],
		&"caught": ["Caught you. Easy, now.", "I have you. A wrong note, that's all.", "Got you. Hang there and listen a minute."],
		&"caught_big": ["That was a whole octave! I have you. Are you hurt?", "Down the full scale! Caught you. Take a rest."],
		&"back_on": ["From the same bar, whenever you like.", "On belay. Once more, a little slower."],
		&"belay_clean": ["Not a wrong note, start to finish.", "That was music. Thank you."],
		&"belay_fell": ["You stopped, you started again. That's practicing.", "A few wrong notes. The tune was there."],
		&"top": ["That's it. Hold the last note a moment.", "The top. Listen to how quiet it is."],
	},
	"royal_robbins": {
		&"start": ["On belay. Climb clean. Every piece comes out again.", "On belay. How we climb it matters. Take your time."],
		&"runout": ["You are well above your gear. Place something.", "That is a long fall from there. Find a placement."],
		&"scared": ["You are shaking. Place a piece. Then breathe.", "Stop. Gear first, then breathe, then think."],
		&"junk": ["Would you trust that one? Look again.", "Is that piece good, or only quick?"],
		&"crux": ["Commit to it.", "Look once. Decide. Then do not hesitate.", "Breathe. The feet first."],
		&"flavour": [
			"Leave it the way you found it. The next party deserves that.",
			"Quiet climbing. Good.",
			"A nut takes a little more thought than a piton. That is the point.",
			"Warren would have stopped for lunch by now.",
			"What did you notice on the way up here?",
		],
		&"caught": ["Caught. Clean climbers fall gracefully.", "I have you.", "Caught. What went wrong?"],
		&"caught_big": ["A long one. Are you all right?", "I have you. Hang there. Check your hands."],
		&"back_on": ["On belay. Try it another way.", "Ready when you are."],
		&"belay_clean": ["Clean. No falls, no scars.", "Good style. I mean that."],
		&"belay_fell": ["You fell and you worked it out. That counts.", "Not perfect. Honest, though."],
		&"top": ["Clean. Not a scar on the rock.", "That was done well. Remember how, not how fast."],
	},
	"bestor_robinson": {
		&"start": ["On belay. Food, water, rope, daylight: all on the list. Off we go.", "Ready when you are. It's a long way up and we're on schedule."],
		&"runout": ["Item one: a piece of gear. Soon, please.", "By my count that's a long fall. Place something, would you?"],
		&"scared": ["First a piece, then a breath, then the next move. In that order.", "You're shaking. Get some gear in and breathe. The schedule allows for it."],
		&"junk": ["I'd put a question mark beside that piece.", "Is that one going on the good list or the other list?"],
		&"crux": ["Easy does it. We planned for this part.", "This is the hard bit. I've allowed twenty minutes.", "Steadily, now. One item at a time."],
		&"flavour": [
			"I packed the lunch by weight. You'll thank me later.",
			"Two ropes, one lunch, plenty of daylight. All accounted for.",
			"I made a list for the way down, too. People forget the way down.",
			"I'd call that famously done.",
			"I counted the pitches twice. There are still quite a few.",
		],
		&"caught": ["Held. Try that again.", "Held. I had allowed for one of those.", "I have you. Quite all right?"],
		&"caught_big": ["Good heavens. Held! Count your fingers for me.", "That one wasn't on the list. I have you. Take a minute."],
		&"back_on": ["Splendid. On belay.", "Back to the plan, then. On belay."],
		&"belay_clean": ["A fine lead. Not a minute wasted.", "Splendid! Exactly as planned, which almost never happens."],
		&"belay_fell": ["We allowed for a slip or two. Still on schedule.", "Eventful. I'll put it down as thorough."],
		&"top": ["The top! I shall cross it off with great pleasure.", "A splendid day's work. Now, the list for the way down."],
	},
	"john_salathe": {
		&"start": ["Slow and steady. The rock will wait. You are on belay.", "I have the rope. Go. Do not hurry."],
		&"runout": ["You are too far from the last piece. Put one in.", "That is a long way to fall. Find a good crack for a piece."],
		&"scared": ["You shake like cold iron. Put a piece in. Breathe.", "Stop. One good piece. Then breathe. Then climb."],
		&"junk": ["That one is not good steel work. Look again.", "Would you hang your life on that piece? You are about to."],
		&"crux": ["Squeeze. Breathe out.", "Here it is hard. So you go slow.", "Do not fight the rock. Fit into it."],
		&"flavour": [
			"Good rock rings when you strike it. This is good rock.",
			"You have water? Drink a little. Only a little.",
			"I heat the steel, I wait, I strike. Climbing is the same.",
			"Ja. Like a goat.",
			"In the forge there is noise. Here there is none. I like it here.",
		],
		&"deck": ["If you fall there, you hit the ground. A piece, please."],
		&"ledge": ["There is a ledge under you. Do not fall here."],
		&"back_clip": ["That clip is backwards. The rope can come out. Fix it."],
		&"caught": ["The rope held. Good.", "I have you. Hang and rest.", "I hold you. The steel holds you. Good."],
		&"caught_big": ["That was far. You are whole? Good.", "A big fall. The rope is honest. Rest now."],
		&"back_on": ["Good. Again.", "I have the rope. Climb."],
		&"belay_clean": ["Hm. Not bad.", "Clean work. I would sign it."],
		&"belay_fell": ["You fell, you climbed again. Steel is made this way.", "Hard work. It is done. Eat something."],
		&"top": ["So. We are on top. Now we may smile.", "Good work. You may be tired now."],
	},
	"beverly_johnson": {
		&"start": ["On belay. I checked it. Then I checked it again.", "On belay. Climb like you're alone up there. You aren't."],
		&"runout": ["That's a long way out. Get a piece in.", "Count back to your last piece. Then place one."],
		&"scared": ["Your leg's shaking. Piece in, breathe out. In that order.", "Get one good piece in. Then breathe. You have time."],
		&"junk": ["Look at that piece again. Twice.", "I'd check that one. I always check twice."],
		&"crux": ["Be bold.", "This is it. You've done harder.", "Nice and exact. Feet, then hands."],
		&"flavour": [
			"Nice.",
			"Eat before you're hungry. Drink before you're thirsty.",
			"El Cap teaches you to like your own company.",
			"I counted the rack this morning. Twice. It's all there.",
			"Good. Keep that pace.",
		],
		&"caught": ["I've got you. Get back on it.", "Got you. Nothing hurt? Good.", "Caught. Shake it out."],
		&"caught_big": ["That was a long one. I've got you. Check yourself over.", "Got you. Twice as far as you'd like. You're fine."],
		&"back_on": ["On belay. Go when you're ready.", "Good. Same moves, less grip."],
		&"belay_clean": ["Clean. Nice.", "Good lead. Nothing wasted."],
		&"belay_fell": ["You got back on. That's the part that counts.", "Took a few tries. It's done now. Good."],
		&"top": ["That's the way. I'd rope up with you anywhere.", "Top. Good. Sit down, you've earned it."],
	},
	"warren_harding": {
		&"start": ["Belay's on. Sure you don't want a drink first?", "On belay. It only took us forty-seven days. No pressure."],
		&"runout": ["Nice view from up there? Get some gear in, you crazy fool.", "That's a big ride if you blow it. Put something in."],
		&"scared": ["Your leg's going like a jackhammer. Gear in, then breathe.", "Plug something in and breathe. Bravery's for people with no gear."],
		&"junk": ["I've hung on worse than that. I didn't enjoy it.", "Some fool's going to trust that piece. Oh. It's you."],
		&"crux": ["Send it, you crazy kid!", "Everybody said it couldn't be done. Then some fool did it.", "Go on. Stubborn beats strong."],
		&"flavour": [
			"I had a jug of wine up here once. Best haul bag I ever packed.",
			"Royal would do this quieter. He'd have less fun, too.",
			"You know what's good about El Cap? Nobody can phone you.",
			"I'd tell you it gets easier. I'd be lying.",
			"Some fool drilled all night to get up this thing. Hell of a fool.",
		],
		&"caught": ["Whoa, got you! Hang there.", "Got you. Didn't spill a drop.", "I've got you. Gravity's one up."],
		&"caught_big": ["Now that's a whipper! You still got both shoes?", "Holy smoke! I've got you. Hang there, I need a minute too."],
		&"back_on": ["Back at it. That's the stubborn part. I like it.", "Belay's on. Give it another kick."],
		&"belay_clean": ["Not a slip? You're making the rest of us look bad.", "Clean as a whistle. Don't tell Royal, he'll frame it."],
		&"belay_fell": ["You fell off and kept going. That's how I did the whole thing.", "Ugly and finished beats pretty and stuck. Nice work."],
		&"top": ["You're up. I'll be damned.", "Top of the Captain! Somebody open something."],
	},
	"george_anderson": {
		&"start": ["Aye, on belay. I've drilled holes steeper than this. Go on.", "Rope's in my hand. It'll hold like a forged pin."],
		&"runout": ["That's a long gap. Get to the next bolt.", "You're a good way out. Clip something, and mind your feet."],
		&"scared": ["Your leg's hammering. Get to that bolt, clip it, and breathe.", "Aye, it's bare up there. Next clip, then a breath."],
		&"junk": ["I'd not hang my hat on that one.", "That one wants another look. Bad iron never warns you."],
		&"crux": ["One move at a time.", "Strike once and mean it. Same with your feet.", "Aye, here's the bare bit. Stand on it."],
		&"flavour": [
			"I went up the Dome a hole at a time. You're quicker.",
			"I'll not lie, that was neat footwork.",
			"The Dome doesn't care who's first. I still like that I was.",
			"Tried pine pitch on my feet once. It stuck. Then it wouldn't unstick.",
			"Steady as a drill bit, you are.",
		],
		&"caught": ["Held. Mind the runout.", "Held. Good rope, that.", "Aye, I've got you."],
		&"caught_big": ["By the hammer, that was a drop! You're held.", "Held! You've lost a bit of skin. The Dome keeps it."],
		&"back_on": ["Back to the anvil. Rope's on.", "Aye. Up you go."],
		&"belay_clean": ["Clean as a new-forged pin.", "Not a slip. I'll not say it twice."],
		&"belay_fell": ["Bent, not broken. That's good iron.", "You kept at it. That's all I ever did."],
		&"top": ["Top of the Dome! Every step your own. I'm proud of that.", "Aye. There's nowhere higher to put a bolt."],
	},
	"john_muir": {
		&"start": ["Go up, and the mountains will show you things!", "I have the rope, for what it's worth. Go up, go up!"],
		&"runout": ["You are far above your last holding! Set another before you go on.", "Fix yourself to the mountain, my friend. It won't mind."],
		&"scared": ["You are trembling! Fix the rope to the rock, then breathe that air.", "Be still a moment. Set a piece, then breathe. The mountain is patient."],
		&"junk": ["A squirrel would test that twice before trusting it.", "Is it well seated? Look again. Look closely!"],
		&"crux": ["Mind your feet. They know more than you do!", "Be calm. Every hold you need is there.", "Go gently, go gently. Now!"],
		&"flavour": [
			"Look around. Look!",
			"See how the ice polished this granite! It shines yet.",
			"I have bread in one pocket and tea in the other. We want for nothing.",
			"Every crystal in this rock is singing, if you put your ear to it.",
			"I would not trade this for all the carpets in San Francisco!",
		],
		&"caught": ["Steady! The mountain isn't going anywhere.", "I have you! Rest, and look about you.", "Held! What a fine place to hang."],
		&"caught_big": ["What a flight! Are you whole? I have you!", "Like a pinecone! I have you. Breathe, breathe."],
		&"back_on": ["Up again! The mountain has forgotten it already.", "Go on, go on! I have the rope."],
		&"belay_clean": ["You went up like a squirrel up a sugar pine!", "Beautifully done! The rock hardly noticed you."],
		&"belay_fell": ["You fell, and still you went up. That is a mountaineer!", "The mountain tried you a little. It does that to its friends."],
		&"top": ["Ah! What a temple.", "The top! Sit, sit. Say nothing. Look!"],
	},
}

## Contractions written out for [constant PLAIN] speakers (docs/WRITING.md:
## Salathé never contracts) in the lines everyone shares. Longest first
## where one holds another.
const PLAIN := ["john_salathe"]
const WRITTEN_OUT := {
	"can't": "cannot", "won't": "will not", "n't": " not",
	"I've": "I have", "You've": "You have", "you've": "you have", "could've": "could have", "Could've": "Could have", "would've": "would have",
	"I'm": "I am", "You're": "You are", "you're": "you are", "We're": "We are", "we're": "we are",
	"You'll": "You will", "you'll": "you will", "We'll": "We will", "we'll": "we will", "rock'll": "rock will",
	"it'd": "it would", "that'd": "that would", "You'd": "You would", "you'd": "you would",
	"It's": "It is", "it's": "it is", "That's": "That is", "that's": "that is", "There's": "There is", "there's": "there is",
	"Rock's": "The rock is", "Rope's": "The rope is", "draw's": "draw is", "clip's": "clip is", "hold's": "hold is",
	"leg's": "leg is", "food's": "food is", "Night's": "Night is",
}


## [param who]'s own lines for [param key], or [] if they have none.
static func lines(who: String, key: StringName) -> Array:
	return VOICES.get(who, {}).get(key, [])


## A shared line as [param who] would say it.
static func in_voice(line: String, who: String) -> String:
	if not who in PLAIN or not line.contains("'"):
		return line
	for short: String in WRITTEN_OUT:
		line = line.replace(short, WRITTEN_OUT[short])
	return line
