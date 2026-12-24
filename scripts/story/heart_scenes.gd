class_name HeartScenes
extends RefCounted
## What a friend shares with you, once each, as you come to know them: a
## scene at 3 hearts and another at 5 (Friendship). They tell you something
## about their life, ask you something (what you say is up to you, and they
## answer it), and give you a little something. After the 5-heart scene,
## they save you something every SAVE_EVERY days, given the next time you
## talk (SmallTalk).
##
## A heart in their bubble (QuestMarker) says a scene is waiting. They share
## it the next time you talk with them and there's nothing else to say: no
## quest, no news of the story (NPC, Vendor).
##
## For historical people the scenes keep to what's on the record of their
## lives and work, as the rest of their lines do; the invented staff's are
## freer. The Native characters' scenes wait on the tribes' next review
## (SmallTalk.AWAITING_REVIEW), so they have none yet.

## The hearts each scene comes at, in order.
const LEVELS := [3, 5]
## Days between the things a close friend saves for you.
const SAVE_EVERY := 7
## Days before a friend mentions your answer again (and before the first time).
const RECALL_EVERY := 6

## Each person's scenes by hearts: "lines" (theirs), "ask" (their question)
## and "options" (what you can say), "replies" (theirs, one per option),
## "end" (their last word), and what they give you: "gift" (item id ->
## count) and "gear" (gear id -> count). A 5-heart scene also has "saves"
## (the item ids they take turns saving for you) and "saved" (what they say
## when they hand one over).
const SCENES := {
	"galen_clark": {
		3: {
			"lines": [
				"Sit a moment, if you've time. Do you know what a Guardian does all day?",
				"Mostly it's fences, roads and complaints. Somebody's cows in the meadow. Somebody's hotel in the wrong place.",
				"But now and then someone stops at the gate just to say the Valley looks fine today. Those are the days I remember.",
			],
			"ask": "If it were up to you, what would you look after first?",
			"options": ["The big trees", "The meadows", "The people here"],
			"replies": [
				"The Grove, then. They've stood for thousands of years. All they need from us is to be let be.",
				"Good. The meadows fed people here long before the hotels came. Mind them, and they'll mind you.",
				"That's the hardest one, and the one nobody writes into the job. You'd do well at it.",
			],
			"end": "Here, take some of my tea for the road. It grows down by the creek.",
			"gift": {"yerba_buena_tea": 2},
		},
		5: {
			"lines": [
				"I'll tell you something I don't tell the visitors. When I came to these mountains, the doctors had given me a few months.",
				"Bad lungs, they said. I came up here expecting to be buried under the pines.",
				"Instead I walked. Every day a little farther, and every year a little longer. That was a long time ago now.",
			],
			"ask": "What keeps you walking?",
			"options": ["The view from the top", "The people on the way", "Just the walking"],
			"replies": [
				"A fine reason. But you'll find the best views are halfway up, when you stop to catch your breath.",
				"Yes. You meet the Valley's whole history on its trails, if you stop and listen.",
				"Then you've found it already. It took me a few months and a doctor's verdict to learn it.",
			],
			"end": "You've been a true friend to an old man. I'll keep something by the gate for you now and then.",
			"gift": {"roasted_morels": 1},
			"saves": ["yerba_buena_tea", "roasted_morels"],
			"saved": "I put this by for you. Don't argue, it's done.",
		},
	},
	"james_lamon": {
		3: {
			"lines": [
				"My first winter here, I was the only one in the Valley who stayed. Me and the apple trees.",
				"I got so lonesome I took to talking to them. Told them the news, such as it was.",
				"Come spring, the first fellow up the trail asked if I'd gone mad. I said no, but the trees had some opinions.",
			],
			"ask": "Do you ever talk to trees?",
			"options": ["Every day", "Only when nobody's looking", "Not yet"],
			"replies": [
				"Good. They're fine listeners, and they never interrupt.",
				"That's how it starts. Next thing you know, you're asking their advice on the weather.",
				"Give it a winter. You'll come round.",
			],
			"end": "Take some of last year's apples. I dried them myself.",
			"gift": {"dried_apples": 2},
		},
		5: {
			"lines": [
				"You've been a good neighbor. Better than the deer, anyway.",
				"People ask why I stayed when everybody else went down the mountain for the winter. I never had a good answer.",
				"I think it's that the Valley's different when it's empty. Quieter. It sounds like it's breathing.",
			],
			"ask": "Would you ever stay a winter?",
			"options": ["In a heartbeat", "With enough apples", "I'd miss people"],
			"replies": [
				"Then you're as stubborn as me. Bring a good coat.",
				"Ha! Smart. Never winter without a full cellar.",
				"That's fair. I missed them too. But a winter here teaches you to be glad of every face come spring.",
			],
			"end": "I'll set some apples aside for you from now on. Neighbors do that.",
			"gift": {"bread_pudding": 1},
			"saves": ["dried_apples", "bread_pudding"],
			"saved": "Put some aside for you, like I said I would.",
		},
	},
	"bridget_degnan": {
		3: {
			"lines": [
				"John and I started all this with not much more than a stove.",
				"I baked a few loaves in our own kitchen for the workmen, and the next morning there were twice as many at the door.",
				"That's the whole secret of a bakery. Feed one person well, and they'll bring you the rest.",
			],
			"ask": "What's the best thing you ever ate?",
			"options": ["Fresh bread, warm", "Something off a campfire", "Anything after a long climb"],
			"replies": [
				"Now you're talking. There's nothing finer, and anyone who says different hasn't had it hot.",
				"Ah, smoke and a bit of ash. Some of the best meals I've had were cooked on a stick.",
				"Hunger's the best cook there is. I just help it along.",
			],
			"end": "Here, a bit of pudding from the apples Mr. Lamon sends down. Don't tell him mine's better than his.",
			"gift": {"bread_pudding": 1},
		},
		5: {
			"lines": [
				"My mother baked for our whole lane, back in Ireland. Anybody hungry knew which door to knock on.",
				"I suppose I'm still trying to be that door.",
				"You've helped me be it, too, bringing folks round and bringing me news. I'm grateful.",
			],
			"ask": "What do you think the Valley needs most?",
			"options": ["More bakeries", "Good neighbors", "Fewer crowds"],
			"replies": [
				"Bite your tongue! One's plenty, and it's mine.",
				"That's it exactly. A valley's only as good as the people in it who look out for each other.",
				"Maybe so. But every one of those crowds is somebody's family on holiday. I'd rather feed them.",
			],
			"end": "Pilot bread for your pack. It keeps forever, which is more than you can say for me. From now on I'll keep something back for you.",
			"gift": {"pilot_bread": 3},
			"saves": ["pilot_bread", "bread_pudding"],
			"saved": "I kept this back for you. Go on, take it before John eats it.",
		},
	},
	"dick_leonard": {
		3: {
			"lines": [
				"Can I tell you the thing I'm proudest of? It isn't a summit.",
				"It's the belay. In the early days a falling climber got stopped short, and a stop like that can break a rope, or a back.",
				"We taught people to let the rope run a little and catch the fall gently, like catching an egg. A lot of climbers are still climbing because of it.",
			],
			"ask": "What makes a good climbing partner?",
			"options": ["Someone who never falls", "Someone who catches you", "Someone who makes you laugh"],
			"replies": [
				"Everybody falls. The ones who say otherwise just haven't yet.",
				"Exactly right. The summit's the reward. The partner's the reason you got there.",
				"That too. A long day on rock goes better with a good laugh at the belay.",
			],
			"end": "Here, something for your pack. Climbers run on the stuff.",
			"gift": {"trail_mix": 2},
		},
		5: {
			"lines": [
				"I've spent a good part of my life arguing for wild places, in meetings and in courtrooms.",
				"Climbing taught me the rock doesn't care about any of that. It only asks whether you're paying attention.",
				"You pay attention: to the rock, and to the person on the other end of the rope. Don't ever stop.",
			],
			"ask": "Why do you climb?",
			"options": ["For the view", "For the friends", "To see if I can"],
			"replies": [
				"A good reason. The view from a ledge you worked for beats any postcard.",
				"The best reason, if you ask me. Mountains last, and so do the friendships you make on them.",
				"That's how it starts for most of us. Then one day you find you'd go up anyway, just to be there.",
			],
			"end": "I'll keep a bag of something for you at Swan Slab from now on. Holler when you're by.",
			"gift": {"beef_jerky": 2},
			"saves": ["trail_mix", "beef_jerky"],
			"saved": "Here, I put this aside for you. A climber's lunch.",
		},
	},
	"jules_eichorn": {
		3: {
			"lines": [
				"When I was a boy, Ansel taught me the piano. He was a fine pianist before he was ever a photographer.",
				"He'd tell me not to rush the rests. The silence between the notes is part of the music.",
				"I think about that on every climb. The ledges between the hard parts are part of the climb, too.",
			],
			"ask": "Do you play anything?",
			"options": ["A little", "Not a note", "Only the radio"],
			"replies": [
				"Then keep at it. A little every day is how you learn anything, piano or rock.",
				"That's all right. You climb with rhythm anyway. I've seen it.",
				"That counts. Music's music, however it gets to you.",
			],
			"end": "Here, share my lunch. Ansel says I never pack enough. He's wrong: I pack exactly enough for two.",
			"gift": {"chocolate_bar": 1},
		},
		5: {
			"lines": [
				"The summer we climbed the Spire, I was twenty-two. I thought it was the hardest thing I'd ever do.",
				"Then I spent my life teaching music to children, and found out that was harder, and better.",
				"Climbing and teaching are the same thing, really. You show someone a way up, and then you let them go first.",
			],
			"ask": "Who taught you the most?",
			"options": ["A teacher", "A friend", "The mountains"],
			"replies": [
				"Then you were lucky, the way I was with Ansel. Go and thank them, if you can.",
				"Friends are the best teachers. They don't know they're teaching, so they never stop.",
				"They're patient, and they never lie to you. The best teachers I know.",
			],
			"end": "From now on I'll save a share of my lunch for you. Teachers always pack extra.",
			"gift": {"trail_mix": 2},
			"saves": ["chocolate_bar", "trail_mix"],
			"saved": "I packed extra again. This half is yours.",
		},
	},
	"bestor_robinson": {
		3: {
			"lines": [
				"Would you like to see my notebook? Every climb since the early thirties, and everything we carried.",
				"Here's the Spire: every piton we took, every one we used, and a note at the bottom that says more water next time.",
				"People laugh at the lists. Nobody laughs when the list is what gets them home.",
			],
			"ask": "Are you a planner?",
			"options": ["Always", "Sometimes", "I just go"],
			"replies": [
				"Splendid! We'll get along famously. Bring your lists, and I'll bring mine.",
				"Sensible. Plan the big days, and let the small ones surprise you.",
				"Then you'd better have friends who plan. Fortunately, you have one now.",
			],
			"end": "Take some cheese for the trail. It's on the list.",
			"gift": {"cheddar_wedge": 1},
		},
		5: {
			"lines": [
				"When we planned the Spire, I wrote everything down: ropes, pitons, food, water, the hour we'd turn back.",
				"There was one thing I couldn't put on a list, and it mattered most: who was on the other end of the rope.",
				"Dick and Jules were the best plan I ever made. You'd have made the list too.",
			],
			"ask": "What's the most important thing to bring on a climb?",
			"options": ["Enough water", "A good partner", "A way down"],
			"replies": [
				"Spoken like someone who has been thirsty on a wall. Quite right.",
				"That took me twenty years to learn, and you have it already.",
				"The most overlooked thing on any list. A planner after my own heart.",
			],
			"end": "I've put you on my list at the trailhead. There'll be something for you there now and then.",
			"gift": {"pilot_bread": 3},
			"saves": ["cheddar_wedge", "pilot_bread"],
			"saved": "It was on the list: something for you. Here.",
		},
	},
	"jennie_curry": {
		3: {
			"lines": [
				"When David and I opened the camp, we had a handful of tents and a dining fly. People said we'd be broke by August.",
				"We kept the price low, meals and all, so working families could come. Nobody thought it would last.",
				"It's still here. And so am I.",
			],
			"ask": "What makes a good camp?",
			"options": ["A good bed", "Good food", "Good company"],
			"replies": [
				"A clean bed after a long day. You'd be amazed what people will forgive for that.",
				"Now you sound like David. He'd have kept the kitchen open all night if I'd let him.",
				"That's what makes it. The tents are only canvas. It's the people that make it a camp.",
			],
			"end": "Take some greens from the kitchen. They're good for you, so don't make a face.",
			"gift": {"spring_greens": 1},
		},
		5: {
			"lines": [
				"After David died, everybody expected me to sell. A widow running a place this size? Unthinkable, they said.",
				"I ran it for years more. They started calling me Mother Curry, and I decided I liked it.",
				"You've been a great help to this camp. Consider yourself family. Family always eats.",
			],
			"ask": "What would you have done?",
			"options": ["Kept the camp", "Sold it and rested", "Asked for help"],
			"replies": [
				"Of course you would. It showed the first time you walked onto my porch.",
				"And missed all this? No. Resting's for after.",
				"The smart answer, and the one I learned last. I had good help, in the end.",
			],
			"end": "I'll keep a plate back for you from now on. Family always eats at Camp Curry.",
			"gift": {"bread_pudding": 1},
			"saves": ["spring_greens", "bread_pudding"],
			"saved": "I kept a plate back for you, like I promised.",
		},
	},
	"george_anderson": {
		3: {
			"lines": [
				"Want to hear how I got up the Dome? Everybody does, so I've got it polished.",
				"I drilled a hole in the granite and drove in an iron eyebolt. Stood on it, drilled the next. A few feet at a time.",
				"It took days. Folks down in the Valley called me daft. Maybe I was, but I got to the top.",
			],
			"ask": "Would you have tried it?",
			"options": ["Absolutely", "With your iron, maybe", "Not a chance"],
			"replies": [
				"Ha! That's the spirit. A bit of mad in you, like me.",
				"Smart. Never climb a mountain without good iron and a good blacksmith.",
				"Truthful, at least. Most folks say yes and then go white at the first bolt.",
			],
			"end": "Here's something to chew on the trail. Iron for the belly.",
			"gift": {"beef_jerky": 2},
		},
		5: {
			"lines": [
				"Here's what the tourists never ask. When I got to the top of the Dome, there was nobody to tell.",
				"Just me and the wind and a long way down. I stood there and laughed like a fool.",
				"Then I thought: I'll put a rope on it, so others can come up. That's the bit I'm proud of. Not the top. The rope.",
			],
			"ask": "Which is better: getting there first, or showing others the way?",
			"options": ["Getting there first", "Showing the way", "Going together"],
			"replies": [
				"It's a fine feeling, I'll not lie. But it only lasts the one afternoon.",
				"Aye. The top was mine for a day. The rope's been everybody's ever since.",
				"Aye, together. I'd have liked some company up there.",
			],
			"end": "I'll keep some trail food at the forge for you from now on. A friend of the Dome's a friend of mine.",
			"gift": {"pilot_bread": 3},
			"saves": ["beef_jerky", "pilot_bread"],
			"saved": "Kept this by the anvil for you. Still warm from the forge, nearly.",
		},
	},
	"clare_hodges": {
		3: {
			"lines": [
				"It was 1918 when I got this job, and half the young men had gone to the war.",
				"I walked into the superintendent's office and asked for it. He looked at me a long while, then gave me a horse.",
				"I've had a horse and a hat ever since, and a lot of people surprised to be taking directions from me.",
			],
			"ask": "Would you wear the hat?",
			"options": ["In a heartbeat", "If I got the horse too", "It's not my style"],
			"replies": [
				"Good. The hat's the easy part. It's the listening that makes a ranger.",
				"Fair enough. The horse is the best part of the job.",
				"That's fine. You do the work anyway, hat or no hat.",
			],
			"end": "Here, some tea from the station garden. It's good on patrol.",
			"gift": {"yerba_buena_tea": 1},
		},
		5: {
			"lines": [
				"Some people still stop me on the trail to ask where the real ranger is. I tell them they're looking at her.",
				"I don't mind. Every one of them goes home knowing a woman can do this job. That's worth a few odd looks.",
				"Someday there'll be women rangers in every park in the country. I hope they'll know somebody went first.",
			],
			"ask": "What should a ranger care about most?",
			"options": ["The animals", "The visitors", "The land itself"],
			"replies": [
				"They can't speak up for themselves, so somebody has to. Good answer.",
				"They're why the park exists, and they're the ones most likely to get lost. Good answer.",
				"Look after the land and the rest follows. That's the best answer I know.",
			],
			"end": "I'll leave something for you at the station from time to time. Rangers look after their own.",
			"gift": {"spring_greens": 1},
			"saves": ["yerba_buena_tea", "spring_greens"],
			"saved": "Left this at the station for you. Rangers look after their own.",
		},
	},
	"ansel_adams": {
		3: {
			"lines": [
				"I almost didn't get the Monolith picture.",
				"I'd hauled the heavy camera up to the Diving Board and had two plates left. I spent one on the ordinary view.",
				"For the last plate I put on a red filter, to darken the sky the way it felt to me. That was the one. I had to see it before I could take it.",
			],
			"ask": "What would you photograph?",
			"options": ["Half Dome", "The people here", "Something small"],
			"replies": [
				"A good choice, but be warned, it's been done. Find your own way of seeing it.",
				"More people should. I mostly leave them out, and I'm starting to think that's a mistake.",
				"The small things are the hardest. A leaf, a stone. You have to really look.",
			],
			"end": "Here, take a chocolate bar. Darkroom rations. Don't tell Virginia I keep a stash in the studio.",
			"gift": {"chocolate_bar": 1},
		},
		5: {
			"lines": [
				"I've been thinking about what I'll leave behind. Not the prints, though I've worked hard on them.",
				"What I want is for people to come here a hundred years from now and find it as wild as it is today.",
				"The photographs are only a way of asking people to care. You don't need a camera for that. You already do it.",
			],
			"ask": "How should the Valley be remembered?",
			"options": ["Exactly as it is", "Through its people", "By coming back"],
			"replies": [
				"Then help keep it that way. That's a bigger job than any photograph.",
				"Yes. I've spent my life leaving people out of the frame, and they were the story all along.",
				"Yes. A place is remembered by the people who keep coming home to it.",
			],
			"end": "I'll set something aside at the studio for you now and then. A thank-you, from one looker to another.",
			"gift": {"dried_apricots": 2},
			"saves": ["chocolate_bar", "dried_apricots"],
			"saved": "I put this aside at the studio for you. Darkroom rations.",
		},
	},
	"james_mccauley": {
		3: {
			"lines": [
				"You should have heard what folks said when I started cutting the Four Mile Trail. That I'd never get a mule up it, let alone a lady in a long skirt.",
				"Well, I got both up it, and charged them a toll for the privilege.",
				"The mules didn't think much of the toll. The ladies didn't either, but they paid it, for that view.",
			],
			"ask": "Is a view worth paying for?",
			"options": ["Every penny", "It should be free", "Depends on the view"],
			"replies": [
				"A sensible person! I knew I liked you.",
				"You and half the Valley. Maybe you're right. Don't tell the toll box.",
				"Fair. This one's worth it, I promise you.",
			],
			"end": "Here, a bit of cheese from the Mountain House kitchen. Paid for with tolls, so it's half yours.",
			"gift": {"cheddar_wedge": 1},
		},
		5: {
			"lines": [
				"About the Firefall. You've heard folks tell it different ways, and I let them.",
				"The way I tell it, it started with a campfire and a bit of showing off, and it grew into something people cross the country to see.",
				"That's most good things, I think. Somebody does something small, and other folks love it into something bigger.",
			],
			"ask": "What small thing would you start?",
			"options": ["A trail", "A tradition", "A good story"],
			"replies": [
				"Ha! Mind the switchbacks, and charge a fair toll.",
				"Then start it, and let other folks carry it on. That's how the Firefall did it.",
				"The best kind. A story costs nothing, and it never wears out.",
			],
			"end": "I'll keep something by for you at the Mountain House from now on. Toll-free, for a friend.",
			"gift": {"bread_pudding": 1},
			"saves": ["cheddar_wedge", "bread_pudding"],
			"saved": "Kept this by for you at the Mountain House. Toll-free.",
		},
	},
	"enid_michael": {
		3: {
			"lines": [
				"When I started as a naturalist, some of the men thought I'd stick to pressing pretty flowers.",
				"So I learned every bird song, every grass and every lichen I could find, and I wrote it all down, week after week.",
				"Nobody asks me if I'm sure anymore. They just ask me what it is.",
			],
			"ask": "What's your favorite plant in the park?",
			"options": ["Something with flowers", "Something you can eat", "The big trees"],
			"replies": [
				"A fine choice. Just remember the bees saw them first.",
				"A forager! Know it before you pick it, and never take the last one.",
				"Everyone's favorite. Next time, look at the little things growing around their feet, too.",
			],
			"end": "Here, miner's lettuce from the garden. I grow it so nobody's tempted to pick the wild patch bare.",
			"gift": {"miners_lettuce": 2},
		},
		5: {
			"lines": [
				"I've written hundreds of nature notes for this park. Most people read one once and throw it away.",
				"That's all right. A note isn't meant to last. It's meant to make someone look up, just once, and see the bird.",
				"You look up. You always do. That's the best thing anyone has ever done with my notes.",
			],
			"ask": "What should everyone learn about the park?",
			"options": ["The names of things", "How to leave things be", "How to look closely"],
			"replies": [
				"Names are a start. Every plant here had a name long before mine, remember.",
				"The hardest lesson, and the most important. Leave some behind.",
				"That's the whole of natural history, really. The rest is only writing it down.",
			],
			"end": "I'll keep something from the garden for you now and then. A botanist's thank-you.",
			"gift": {"sierra_onion": 2},
			"saves": ["miners_lettuce", "yampah", "sierra_onion"],
			"saved": "From the garden, for you. I picked it carefully.",
		},
	},
	"royal_robbins": {
		3: {
			"lines": [
				"When we climbed the face of Half Dome in '57, we drove pitons the whole way. That was how it was done.",
				"Years later you could see the scars all over the Valley, in every crack where pitons had gone in and out. I didn't like it.",
				"So now I climb with nuts, and I take everything out behind me. The rock should look as if nobody passed.",
			],
			"ask": "How do you like to climb?",
			"options": ["Fast", "Clean", "Any way I can"],
			"replies": [
				"Fast is fine, if you're careful. Just don't let speed make your choices for you.",
				"Good. Then the next party gets the same climb you had.",
				"Honest. Someday you'll care how. Everyone who keeps climbing does.",
			],
			"end": "Here. Dried apricots, the best wall food there is. Don't let Warren tell you it's wine.",
			"gift": {"dried_apricots": 2},
		},
		5: {
			"lines": [
				"I wrote a little book about rockcraft a while ago. People expected rules. Mostly it's about judgment.",
				"Every climb asks you questions. Can I protect this? Should I go on? Is it worth the mark it leaves?",
				"You ask those questions well. I'd trust you on a rope, and I don't say that lightly.",
			],
			"ask": "What's the most important thing a climber carries?",
			"options": ["Good judgment", "The right gear", "A sense of humor"],
			"replies": [
				"That's the whole book in two words. You could have saved me the writing.",
				"Gear matters. But the best rack in the world won't think for you.",
				"Ha. Yes. Especially on a wall with Warren Harding.",
			],
			"end": "I'll leave something at the desk for you. Wall food, for a friend.",
			"gift": {"trail_mix": 2},
			"saves": ["dried_apricots", "trail_mix"],
			"saved": "I left this at the desk for you. Wall food.",
		},
	},
	"john_salathe": {
		3: {
			"lines": [
				"You want to know how I make the pitons? Ja, it is no secret.",
				"The soft iron ones from Europe bent in these hard cracks. So I took the steel from an old Ford axle and forged it.",
				"Hard steel rings when you drive it, like a bell. You hear it, and you know it is good.",
			],
			"ask": "Do you make things with your hands?",
			"options": ["Whenever I can", "I'd like to learn", "I mostly break them"],
			"replies": [
				"Good. A thing you make yourself, you trust.",
				"Then come to the forge sometime and I will show you. It is hot, but it is honest.",
				"Me too, when I started. Breaking is the first lesson.",
			],
			"end": "Here, cheese. A blacksmith needs his strength.",
			"gift": {"cheddar_wedge": 1},
		},
		5: {
			"lines": [
				"When I came to this Valley, I was almost fifty. Everybody said I was too old to start climbing.",
				"But the rock does not ask how old you are. It asks only if you are honest with it.",
				"You are honest with the rock, and with people. This is rare. I am glad to know you.",
			],
			"ask": "Is it ever too late to start something?",
			"options": ["Never", "Sometimes", "Ask me in fifty years"],
			"replies": [
				"Ja! Never. I am the proof.",
				"Maybe sometimes. But not for climbing, and not for friends.",
				"In fifty years, I will ask.",
			],
			"end": "From now on I keep something for you at the forge. A friend's share.",
			"gift": {"miners_lettuce": 2},
			"saves": ["cheddar_wedge", "miners_lettuce"],
			"saved": "From the forge, for you. A friend's share.",
		},
	},
	"warren_harding": {
		3: {
			"lines": [
				"You want to hear about the Nose? Everybody does. Forty-seven days on the wall, spread out over a year and a half.",
				"We'd fix ropes, go down, come back, push a little higher. The rangers hated it: traffic jams in the meadow every weekend.",
				"The last night we drilled bolts up the final headwall in the dark, and topped out at dawn.",
			],
			"ask": "Would you spend a year and a half on one climb?",
			"options": ["If it was the right climb", "No, I'd go fast", "Only with good company"],
			"replies": [
				"Then you understand. Some walls you don't climb, you court.",
				"Ha! That's what the young ones all say. Then they meet El Cap.",
				"That's it exactly. You can stand anything with the right crew.",
			],
			"end": "Here, have some cider. To the Nose.",
			"gift": {"manzanita_cider": 1},
		},
		5: {
			"lines": [
				"People call me a lot of things. Reckless. A clown. A vandal, Royal says, on a bad day.",
				"Maybe. But I climbed what I wanted, the way I wanted, and I never once pretended to be somebody else.",
				"You're like that too, I think. Don't let anybody talk you out of it.",
			],
			"ask": "What do you want people to say about you?",
			"options": ["That I was brave", "That I was kind", "That I had fun"],
			"replies": [
				"Brave's good. Brave and a bit foolish is better. More stories.",
				"Kind. Huh. That's a better answer than mine. Don't tell anybody I said so.",
				"Now you're talking. If it isn't fun, why are you on the wall?",
			],
			"end": "I'll keep a bottle back for you now and then. Cider, don't worry.",
			"gift": {"chocolate_bar": 1},
			"saves": ["manzanita_cider", "chocolate_bar"],
			"saved": "Kept this back for you. To the Nose, and whatever's next.",
		},
	},
	"beverly_johnson": {
		3: {
			"lines": [
				"When Sibylle and I climbed El Cap together in '73, people kept asking where the men were.",
				"We'd say, we're the climbers. They'd look at us as if we'd said we were the moon.",
				"We topped out anyway. After that, they had to find a new question.",
			],
			"ask": "What would you say to them?",
			"options": ["Nothing, just climb", "Come and see", "We're the climbers"],
			"replies": [
				"That's what we did, mostly. The climb said it for us.",
				"A few of them did, through binoculars. They changed their tune.",
				"Exactly that. Say it plain, and then go do it.",
			],
			"end": "Here, have some apricots. Wall food. You'll want it.",
			"gift": {"dried_apricots": 2},
		},
		5: {
			"lines": [
				"When I soloed the Dihedral Wall, ten days alone, I had a lot of time to think.",
				"Mostly I thought about the next move. But at night on the portaledge, I'd think about everyone down in the meadow.",
				"It made me want to come down safe. Having people to come down to is everything.",
			],
			"ask": "Who would you come down for?",
			"options": ["My friends", "My family", "Everyone in this Valley"],
			"replies": [
				"Good. Hang on to them.",
				"Good. Call them when you get down. They worry.",
				"That's a lot of people waiting in the meadow. You'd better not dawdle.",
			],
			"end": "I'll keep some wall food for you. Friends share their rations.",
			"gift": {"chocolate_bar": 1},
			"saves": ["dried_apricots", "chocolate_bar"],
			"saved": "Saved you some of my rations. Count them twice.",
		},
	},
	"john_muir": {
		3: {
			"lines": [
				"Did I ever tell you how I first came to these mountains? I walked, of course, most of the way from San Francisco.",
				"I asked a man the quickest way out of town. He asked where I wanted to go. Anywhere that is wild, I said.",
				"That was the best direction anyone ever gave me.",
			],
			"ask": "Where would you go, if you could go anywhere wild?",
			"options": ["Up the highest peak", "Down to the sea", "Right here"],
			"replies": [
				"Then go, and take a crust of bread. The peaks will feed the rest of you.",
				"The sea's wild in its own way. I'm fonder of glaciers, which are only rivers that took their time.",
				"A wise choice. You could spend a whole life in this one range and never see it all. I mean to try.",
			],
			"end": "Here, share my tea. It's good for long walks and long talks.",
			"gift": {"yerba_buena_tea": 2},
		},
		5: {
			"lines": [
				"People think I came to the mountains to get away from people. That isn't so.",
				"I came to learn, and the best of what I learned I wanted to give away. That's why I write.",
				"But you can't give away a mountain in a book. You have to bring people here one at a time and let them see. You've done that.",
			],
			"ask": "What would you tell someone seeing the mountains for the first time?",
			"options": ["Look up", "Slow down", "Keep a notebook"],
			"replies": [
				"Yes! And then look down, at the flowers. The mountains are in both places.",
				"Yes. The mountains are in no hurry, and neither should we be.",
				"Good. Write down what you see, and what you feel. The second fades faster.",
			],
			"end": "I'll leave something at the trailhead for you now and then: a crust for the trail, from one walker to another.",
			"gift": {"dry_crusts": 3},
			"saves": ["dry_crusts", "yerba_buena_tea"],
			"saved": "I left this at the trailhead for you. Bread and tea, the mountaineer's whole kitchen.",
		},
	},
	"wren_alvarez": {
		3: {
			"lines": [
				"Can I tell you something embarrassing? My first week here, I almost quit.",
				"I didn't know anybody, Marty kept giving me the worst rental shoes to clean, and every climber I met had done ten routes I'd never heard of.",
				"Then you showed up looking for a partner. Now I've got a friend and a belay partner. Best week I've had, after that.",
			],
			"ask": "Did you ever feel like that here?",
			"options": ["Totally", "A little", "Never, I love it here"],
			"replies": [
				"Right?! It's so big here. Everybody looks like they've been here forever.",
				"It gets better. Especially if you have someone to climb with. Hint, hint.",
				"Show-off. ...No, that's great. I'm glad.",
			],
			"end": "Here, have some of my trail mix. I picked out the raisins, but there are still some in there.",
			"gift": {"trail_mix": 2},
		},
		5: {
			"lines": [
				"So, I keep thinking about guiding for the climbing school. Actually doing it. Taking strangers up rock.",
				"I wouldn't even think about it if you hadn't kept dragging me up stuff. You make me braver.",
				"If I ever do it, you're my first client. Free of charge. Forever.",
			],
			"ask": "Do you think I'd be any good?",
			# once she's applied to the school, she says so instead
			"since": {"quest": "wren_reference", "lines": [
				"So, I'm really doing it. The school, the form, strangers on my rope.",
				"I wouldn't have even tried if you hadn't kept dragging me up stuff. You make me braver.",
				"You're my first client. Free of charge. Forever.",
			], "ask": "Do you think I'm any good at it?"},
			"options": ["Definitely", "They'd be crazy not to", "Only if you're back by one"],
			"replies": [
				"You're just saying that. ...Say it again.",
				"That's what I said! Marty said that too. Well, he said probably. Same thing.",
				"Ha! Okay, okay. Correct, but mean.",
			],
			"end": "From now on, if I've got extra snacks, they're yours. That's the partner rule.",
			"gift": {"chocolate_bar": 1},
			"saves": ["trail_mix", "chocolate_bar"],
			"saved": "Partner rule: extra snacks are yours. Here!",
		},
	},
	"ahwahnee_chef": {
		3: {
			"lines": [
				"I left San Francisco over a trout. A man sent it back because it was too fresh.",
				"Too fresh! I put down my knife and walked out. A week later I was here, where the trout come out of the river in front of the hotel.",
				"The guests here can send back whatever they like. The river always sends more.",
			],
			"ask": "How do you like your trout?",
			"options": ["Pan-fried", "Over a campfire", "Back in the river"],
			"replies": [
				"Butter, a little salt, three minutes. Anything more is showing off.",
				"Ah, the oldest kitchen of all. I approve.",
				"Ah! That's Greg talking. The rainbows thank you.",
			],
			"end": "Take these. Morels from my secret place. If you follow me there, I'll deny it.",
			"gift": {"roasted_morels": 1},
		},
		5: {
			"lines": [
				"I've cooked for senators, film stars and one very rude duke. None of them knew what they were eating.",
				"You do. You walk the meadows, you pick carefully, and you bring me things that grew here. That's real cooking.",
				"If I ever write a cookbook, you'll be in the front of it. Probably as a warning about mushrooms. But in it.",
			],
			"ask": "What should go in the cookbook?",
			"options": ["Trout from the Merced", "Something foraged", "The bread pudding"],
			"replies": [
				"Of course. Chapter one, the river.",
				"Yes. The meadow is my real kitchen.",
				"Mrs. Degnan's? Ha! I'd have to ask her permission, and she'd say no.",
			],
			"end": "From now on I'll keep something from the kitchen for you. A cook takes care of the people who feed him.",
			"gift": {"elderberry_sauce": 1},
			"saves": ["roasted_morels", "elderberry_sauce"],
			"saved": "From the kitchen, for you. Don't tell the dining room.",
		},
	},
	"mountain_shop": {
		3: {
			"lines": [
				"Every piece of gear in here, somebody's going to trust their life to it.",
				"So I check every rope that comes in, every carabiner, every sling. Twice.",
				"People think I'm a clerk. I'm the last person who looks at your gear before the mountain does.",
			],
			"ask": "Do you check your own gear?",
			"options": ["Every time", "When I remember", "That's what you're for"],
			"replies": [
				"Good. You can come again.",
				"Remember more. Please. I'd like to keep my customers.",
				"Flattering, but no. Check your own gear.",
			],
			"end": "Here's some jerky. It's the one thing in the shop I don't check.",
			"gift": {"beef_jerky": 2},
		},
		5: {
			"lines": [
				"I've worked this counter a long time. You see a lot of climbers come through, and most of them you never see again.",
				"Not because anything happens. They just move on: other valleys, other walls, other lives.",
				"You stuck around. You come in and tell me what you climbed. That means a lot to a guy behind a counter.",
			],
			"ask": "Will you stick around?",
			"options": ["As long as I can", "Ask me next season", "Where else would I go?"],
			"replies": [
				"Good. I'll keep the coffee on.",
				"Fair. I'll keep the coffee on anyway.",
				"Exactly what I said, twenty years ago. Look at me now.",
			],
			"end": "There'll be something behind the counter for you from now on. Don't tell the other customers.",
			"gift": {"pilot_bread": 3},
			"saves": ["beef_jerky", "pilot_bread"],
			"saved": "Kept this behind the counter for you. Not for sale.",
		},
	},
	"greg": {
		3: {
			"lines": [
				"You know why I guide? It's not the money. There is no money.",
				"It's the look on somebody's face when their first trout comes up out of the water. Every time, like they've seen a ghost.",
				"I've seen that face a thousand times, and I'd drive across the country to see it again.",
			],
			"ask": "Remember your first fish?",
			"options": ["Like it was yesterday", "Barely", "Still waiting"],
			"replies": [
				"That's the face I mean. You've got it right now, just remembering.",
				"Ha! Then it's time for a new first. Try a new river.",
				"It's coming. Dawn or dusk, a light line, and patience. It's coming.",
			],
			"end": "Here, take a couple of my flies. I tie them by the stove in winter.",
			"gear": {"royal_wulff": 1, "elk_hair_caddis": 1},
		},
		5: {
			"lines": [
				"So, about that big brown under the Stoneman Bridge. The one that got away in '71.",
				"I went back last week. Same pool, same fly. It came up, and I let it go on purpose.",
				"Some fish you don't need to catch. You just need to know they're still down there. Same with friends, I guess.",
			],
			"ask": "Would you have kept it?",
			"options": ["For the story", "Never", "Depends how hungry I was"],
			"replies": [
				"The story's better if it gets away. Trust me, I've had years of practice.",
				"Good. Then it's down there for both of us.",
				"Ha! Browns are for eating, after all. But not that one.",
			],
			"end": "I'll keep a fish back for you now and then. Brown trout, for the pot. A guide's promise.",
			"gift": {"brown_trout": 1},
			"saves": ["brown_trout", "beef_jerky"],
			"saved": "Kept one back for you. Fresh this morning.",
		},
	},
	"jo_tolliver": {
		3: {
			"lines": [
				"I'll tell you about my first search. A kid in the high country, lost overnight. We looked for two days.",
				"Found him under a fallen log, dry as toast, eating a candy bar he'd been saving. He asked what took us so long.",
				"I've been doing this ever since. Everybody gets found. That's the only rule.",
			],
			"ask": "What would you do if you got lost?",
			"options": ["Stay put", "Find water", "Keep walking"],
			"replies": [
				"Right answer. Stay put and let us find you. We will.",
				"Not bad. Water first, then shelter, then stay put.",
				"No! That's how a small search turns into a big one. Stay put.",
			],
			"end": "Here, rescue rations. Keep them in your pack for the bad days.",
			"gift": {"pilot_bread": 3},
		},
		5: {
			"lines": [
				"There's a call I don't talk about much. A storm on the Cathedral Range, and two climbers who'd stopped moving.",
				"We got them down, both of them. But for a few hours on that ridge, I didn't know if we would.",
				"I think about it when I'm scared. It reminds me we've done hard things and come home. You've done them with me.",
			],
			"ask": "What gets you through the hard calls?",
			"options": ["The team", "The training", "Knowing they're waiting"],
			"replies": [
				"Same. Nobody carries a litter alone.",
				"Good. When you're scared, your hands still know what to do.",
				"Yeah. Someone out there is waiting to hear footsteps. That's why we go.",
			],
			"end": "From now on I'll leave something at the site for you from now on. Rations, for a teammate.",
			"gift": {"chocolate_bar": 1},
			"saves": ["chocolate_bar", "pilot_bread"],
			"saved": "Left these at the site for you. A teammate's rations.",
		},
	},
	"mateo_reyes": {
		3: {
			"lines": [
				"Here's the cache log. Every rope we've got has its own page: every rescue, every fall, every wash.",
				"When a rope's caught enough falls, it retires. I write thank you on its last page before I cut it up for tie-offs.",
				"Sounds silly. But that rope held somebody's life. It deserves a thank-you.",
			],
			"ask": "Do you name your gear?",
			"options": ["Of course", "That's weird", "Only my rope"],
			"replies": [
				"I knew it. Mine's called Lupe. She's held eleven falls.",
				"Maybe. But it's the good kind of weird.",
				"The rope's the one that matters most.",
			],
			"end": "Here, some jerky from the cache. We always keep extra.",
			"gift": {"beef_jerky": 2},
		},
		5: {
			"lines": [
				"Five years at the site, and I still haven't been up El Cap. My friends back home think that's hilarious.",
				"But every time I'm about to go, the radio goes off. And honestly, I'd rather be on the litter than on the wall.",
				"You're the first person who's never asked me why. You just get it. Thanks for that.",
			],
			"ask": "Will you ever climb it?",
			"options": ["Someday, for sure", "You don't need to", "I'll climb it with you"],
			"replies": [
				"Someday. When the radio's quiet. So, never.",
				"Thanks. I really don't, do I?",
				"...Okay. You're on. I'll bring the yellow shirts.",
			],
			"end": "There'll be something in the cache for you from now on. Don't tell Jo, she counts everything.",
			"gift": {"trail_mix": 2},
			"saves": ["beef_jerky", "trail_mix"],
			"saved": "Found this in the cache with your name on it. Weird, huh?",
		},
	},
	"michael_kochakji": {
		3: {
			"lines": [
				"This is the box that's been here longest. Mailed in June, to a hiker called Mosquito.",
				"Thirty days and it goes back. But Mosquito's mother put a letter in with the food, I can feel it through the cardboard.",
				"So I keep it a little longer every year. Nobody's ever told me not to.",
			],
			"ask": "Would you send it back?",
			"options": ["Keep holding it", "Send it home", "Go and find them"],
			"replies": [
				"That's what I'll do, then. One more week. Every year, one more week.",
				"You're right. Her mother should know it never got opened. That's news too.",
				"Once was enough for you, was it? No. Maybe. I'll ask at the grill.",
			],
			"end": "Here. Out of the hiker box. Somebody left far too much of this behind.",
			"gift": {"trail_mix": 2},
		},
		5: {
			"lines": [
				"I walked the John Muir Trail at twenty. Picked up my box at this counter, and the postmaster that summer was a woman called June.",
				"She gave me a cup of coffee and asked where I was headed after. I said I didn't know. She said: well, I need help sorting.",
				"That was a long time ago. I think about her every time somebody comes in lost and leaves knowing where they're going.",
			],
			"ask": "Will you ever walk it again?",
			"options": ["You should go", "You're needed here", "Walk it with me"],
			"replies": [
				"Maybe I will. I'd have to mail my boxes to myself. I'd sort them very well.",
				"That's what June said, too. I think she was right.",
				"...You mean that. Then I'll put in for a week off next August. Somebody else can hold the boxes.",
			],
			"end": "From now on there'll be something in the hiker box set aside for you. Don't tell the hikers.",
			"gift": {"chocolate_bar": 2},
			"saves": ["trail_mix", "chocolate_bar", "pilot_bread"],
			"saved": "Hiker box had a good week. I put these aside with your name on them.",
		},
	},
	"thomas_hill": {
		3: {
			"lines": [
				"People think an oil painter sits still and waits for the Valley to pose. Not Yosemite. The light moves faster than my brush ever could.",
				"So I paint the cliff first while the shadow is long, and I catch the mist in three strokes before the wind carries it up the canyon.",
				"You have the same eye, you know. You stop at the railing when everybody else has already walked back to their wagon.",
			],
			"ask": "What do you look at first in a new place?",
			"options": ["The light on the rock", "The water and mist", "The people standing there"],
			"replies": [
				"Then you are half a painter already. Granite is just a mirror for the sky.",
				"The hardest thing in the Sierra to get onto canvas. Every drop moves.",
				"A landscape without someone to wonder at it is only half a picture.",
			],
			"end": "Here, take a cup of cider from the studio shelf. Good for cold fingers on a sketching morning.",
			"gift": {"manzanita_cider": 1},
		},
		5: {
			"lines": [
				"I have painted Bridalveil Fall more times than I care to count. Critics in San Francisco ask why I do not find a fresh subject.",
				"I tell them the fall is never the same twice. Spring snowmelt, autumn smoke, winter ice: a man could spend forty years at one railing and still miss a morning.",
				"When I am gone, the studio will be quiet. I am glad someone else is watching the light turn gold down the canyon.",
			],
			"ask": "Will you keep looking once the Register is full?",
			"options": ["Every season", "Whenever the light turns", "I'll bring a camera"],
			"replies": [
				"Good. Spring, summer, fall, winter: the canyon pays you back for every one.",
				"That is how to see Wawona. Five minutes before sunset, drop whatever you are holding.",
				"Tell young Adams his box is clever, but it still needs a little gold in the glaze.",
			],
			"end": "I'll keep something warm for you by the studio stove now and then. For a fellow watcher of the light.",
			"gift": {"elderberry_sauce": 1},
			"saves": ["manzanita_cider", "elderberry_sauce"],
			"saved": "Left this by the studio stove for you. Take it before the evening chill sets in.",
		},
	},
	"francois_matthes": {
		3: {
			"lines": [
				"When the Survey sent me here in 1905, they only wanted a contour map. Draw the lines, pack the plane table, go home.",
				"Instead I looked at the side valleys hanging two thousand feet above the Merced and realized the map was trying to tell a story.",
				"Rivers cut the first notch, yes, and then the ice came down like a giant carpenter's plane. Once you see the tool marks, you can't stop reading them.",
			],
			"ask": "What do you see when you look across from Glacier Point?",
			"options": ["The path of the ice", "A thousand climbs", "Home"],
			"replies": [
				"Precisely! Look at the polished shoulder on Half Dome: the ice reached nearly that high.",
				"Well, every crack you jam a hand into is a joint the granite chose millions of years ago.",
				"Home, yes. Geology is only the very long story of how a home got built.",
			],
			"end": "Here, cheese from my survey pack. You can't read a canyon on an empty stomach.",
			"gift": {"cheddar_wedge": 1},
		},
		5: {
			"lines": [
				"Muir saw the glaciers with his heart before any geologist believed him. Whitney laughed at him, and Whitney was wrong.",
				"My job was the slow part: measuring erratics, pacing moraines, checking every elevation twice so nobody could laugh again.",
				"You walk the park the same way: curious enough to wonder, patient enough to look twice. That is the best kind of science.",
			],
			"ask": "What still puzzles you about these mountains?",
			"options": ["How much time it took", "Why the domes peel", "What comes next"],
			"replies": [
				"Millions of years, and we only get a single season at a time to notice. It keeps a person humble.",
				"Exfoliation! Take the weight off granite and it breathes outward in great curved shells. Like Royal Arches.",
				"More frost, more water, more rockfall. The Sierra is not finished yet. Not by a long way.",
			],
			"end": "I'll set aside some trail rations at the hut for you now and then. Survey issue, for a colleague.",
			"gift": {"yerba_buena_tea": 2},
			"saves": ["cheddar_wedge", "yerba_buena_tea", "dried_apricots"],
			"saved": "Survey rations from the hut, set aside for a colleague.",
		},
	},
	"tie_sing": {
		3: {
			"lines": [
				"The first Survey camp I cooked for, the men ate standing up out of the pot. I put up a table the next morning.",
				"They laughed. Then they sat down. A man who sits down to supper sleeps better, and maps better the next day.",
				"That's all a cook is up here: the reason a hard day ends like a day and not like a march.",
			],
			"ask": "What's the best meal you've had on the trail?",
			"options": ["Something hot after dark", "Something I carried far", "Anything somebody else cooked"],
			"replies": [
				"Hot after dark is half of it. The other half is somebody saying sit down.",
				"Then you know what food weighs. The good cooks up here all learned it on their own backs.",
				"Honest answer. I'll remember it next time you're at my table.",
			],
			"end": "Here. Rolls from this morning. They won't last the week, so don't save them.",
			"gift": {"survey_rolls": 2},
		},
		5: {
			"lines": [
				"The Survey named a peak for me, south of here on the boundary. The surveyors put it on the map while I was cooking their supper.",
				"I've stood under it. It's a fine, plain mountain. It doesn't care who's cooking.",
				"But a name on a map stays put. Some years that has mattered more to me than I'll say at a supper table.",
			],
			"ask": "What would you want your name on, if you could choose?",
			"options": ["A peak", "A trail", "Nothing at all"],
			"replies": [
				"Then climb a lot of them, and somebody will notice.",
				"A trail gets walked every summer. That's a good choice. Better than a peak.",
				"Then do the work and let other people do the naming. That's how mine happened.",
			],
			"end": "When I've a pudding to spare, I'll keep it back for you. Cook's privilege.",
			"gift": {"plum_pudding": 1},
			"saves": ["plum_pudding", "survey_rolls"],
			"saved": "Kept back from the Survey's supper. Cook's privilege.",
		},
	},
	"arthur_bellamy": {
		3: {
			"lines": [
				"Folks rush right past El Portal with their eyes already up on El Capitan. I don't blame them. The canyon opens like a curtain just past the arch.",
				"Still, somebody has to sign for the flour, grease the handcart, and tell the engineer when the bridge timbers are iced over.",
				"Every loaf of bread and coil of rope in that Valley passed over my platform first. Makes a station agent proud.",
			],
			"ask": "What's the best thing that ever came off the train?",
			"options": ["Winter flour", "Mail from home", "Fresh climbers"],
			"replies": [
				"Mrs. Degnan would agree with you! When the snow's deep, a sack of flour is worth more than gold.",
				"Nothing beats watching somebody tear open a letter right there on the planks.",
				"They step off looking up at the cliffs and nearly trip over their own rucksacks. Every single time.",
			],
			"end": "Here, pilot bread from the express crate. Keeps forever, tastes best with company.",
			"gift": {"pilot_bread": 3},
		},
		5: {
			"lines": [
				"My wife says I should retire down to Merced where the winter canyon doesn't freeze the switch locks solid.",
				"Maybe one day. But then spring comes, the redbud lights up the riverbanks, and the first train whistles through the gorge, and I forget all about retiring.",
				"Having you stop by the platform in good weather and foul makes the canyon feel half as steep. I mean that.",
			],
			"ask": "What keeps you coming back down to the station?",
			"options": ["The redbud in spring", "Good conversation", "The express shelf"],
			"replies": [
				"Best show in the lower canyon, and half the park drives right past it.",
				"Well, the kettle's always warm behind the counter whenever you've got five minutes.",
				"An honest customer. Don't worry, I'll keep the good stuff on the bottom shelf for you.",
			],
			"end": "From now on I'll tuck an extra packet behind the freight ledger for you from now on. Station perk.",
			"gift": {"chocolate_bar": 1},
			"saves": ["pilot_bread", "chocolate_bar", "beef_jerky"],
			"saved": "Tucked this behind the freight ledger for you. Station's share.",
		},
	},
	"marit_solberg": {
		3: {
			"lines": [
				"When I was small, in Telemark, the snow came in October and stayed till May. Here, some winters it barely comes at all.",
				"The winter before last, the lifts never opened. Not one day. We groomed the track with what we had and skied the shady bits.",
				"So when it does snow, I don't waste it. Not one morning.",
			],
			"ask": "What would you do on a perfect snow day?",
			"options": ["First chair up Eagle", "The track to Glacier Point", "Cocoa by the fire"],
			"replies": [
				"A downhiller. Fine. Corduroy at nine o'clock is a beautiful thing, I'll admit it.",
				"Twenty-one miles, there and back, and Half Dome across the gorge the whole time. My answer too.",
				"Everybody says the track, and then I find them by the fire at noon.",
			],
			"end": "Here, some chocolate for your pocket. On the track it's worth more than money.",
			"gift": {"chocolate_bar": 2},
		},
		5: {
			"lines": [
				"I teach a hundred people a winter to kick and glide. Most of them I never see again, and that's all right.",
				"But some of them come back the next year, and the next, and one day they're out on the track ahead of me, and I can't catch them.",
				"That's the best thing a teacher gets. You're going to be one of those.",
			],
			"ask": "What keeps you up here every winter?",
			"options": ["The quiet", "The students", "The snow itself"],
			"replies": [
				"Yes. Ten miles out on the track, with no sound but your own skis. You can't buy that.",
				"A five-year-old on her first skis, falling over and laughing. Every time. Every single time.",
				"It's never the same twice. You read it every morning like a letter from the mountain.",
			],
			"end": "I'll keep a thermos and something warm by the wax bench for you, now and then. Instructor's privilege.",
			"gift": {"yerba_buena_tea": 2},
			"saves": ["chocolate_bar", "yerba_buena_tea", "trail_mix"],
			"saved": "From the wax bench. Something warm, for the track.",
		},
	},
	"nic_fiore": {
		3: {
			"lines": [
				"In 1940 I taught skiing to soldiers, for the Canadian army. They were afraid of the hill. I was afraid of the sergeant.",
				"After the war I taught in the Laurentians, and then a letter came: Badger Pass, in California. I took the train all the way across.",
				"I came for one season. That was more than fifty years ago, if anybody's counting. Nobody is counting.",
			],
			"ask": "What scares you most on skis?",
			"options": ["Going too fast", "Falling down", "The chairlift"],
			"replies": [
				"Good! A little fear is a good brake. Turn more, and the hill gets slower. That's the secret.",
				"Everybody falls. I fall. The trick is to get up laughing, so everybody thinks you meant it.",
				"The chair! Ha. Sit back, skis up, and look at the view. It's the only part of skiing where you can rest.",
			],
			"end": "Here, for your pocket. A chocolate on the chairlift fixes almost everything.",
			"gift": {"chocolate_bar": 2},
		},
		5: {
			"lines": [
				"You know, I never earned more than an instructor's wage. People ask me why I stayed.",
				"I'll tell you. A little girl, her first day, she comes down the hill crying, and by four o'clock she won't go home.",
				"Twenty years later she brings me her own daughter. And the daughter cries, and by four o'clock she won't go home. That's why.",
			],
			"ask": "What would you teach, if you could teach anything?",
			"options": ["Skiing", "Climbing", "How to be patient"],
			"replies": [
				"Then you will be a good ski teacher. You only need two things: patience, and cold feet you don't complain about.",
				"Same thing, I think. Somebody is scared, and you stand beside them until they aren't. Then they go up without you.",
				"Ah! That's the only lesson. Everything else is just which hill.",
			],
			"end": "I'll keep a chocolate for you in the ski school hut, now and then. Teacher's privilege.",
			"gift": {"chocolate_bar": 2, "dried_apples": 1},
			"saves": ["chocolate_bar", "dried_apples", "trail_mix"],
			"saved": "From the ski school hut. For the chairlift.",
		},
	},
	"cobble": {
		3: {
			"lines": [
				"You know how you set a stone step? You dig till you hit something that won't move. Then you dig some more.",
				"Then you roll the rock in, a big one, three guys on rock bars, and you bury two-thirds of it. Nobody ever sees the part that holds.",
				"Four hundred steps down that canyon are mine. Nobody walking them knows my name. I like it that way.",
			],
			"ask": "What's the best part of trail work?",
			"options": ["The rock", "The crew", "Nobody knowing"],
			"replies": [
				"Granite doesn't lie. If it's set right, it's set for a hundred years.",
				"Eight people, one camp, no showers, all summer. You end up family or you end up enemies. Usually family.",
				"Ha! You get it. Best kind of work there is: the kind that just quietly holds.",
			],
			"end": "Here. Crew rations. Don't ask how old the jerky is.",
			"gift": {"beef_jerky": 1, "trail_mix": 1},
		},
		5: {
			"lines": [
				"First Megatron was my second summer. Marta and me and a pile of boxes. He was six feet tall and fell over twice.",
				"Every year he got bigger. Every year I lit him. And every year I thought, one day I'll hand this to somebody.",
				"Turns out it was you. Don't make it weird. I'm just saying, I'm glad.",
			],
			"ask": "What do you think about when he goes up?",
			"options": ["The whole summer", "Next year's bear", "Nothing at all"],
			"replies": [
				"Yeah. Every box in him came up on a mule this summer. It all goes up at once.",
				"Always next year. He'll be twelve feet. Thirteen. Don't tell Marta.",
				"Fair. Just the fire, and the cascade, and everybody quiet for once.",
			],
			"end": "I'll keep a can cold in the creek for you. Crew's privilege.",
			"gift": {"king_cobra": 1},
			"saves": ["king_cobra", "beef_jerky", "trail_mix"],
			"saved": "Pulled it out of the creek for you. Still cold.",
		},
	},
	"dara_whitlow": {
		3: {
			"lines": [
				"I grew up in Fresno. You could count the stars on two hands. I thought that was what the sky was.",
				"First time I camped up here I was eleven. I woke up at two in the morning and thought the sky was on fire.",
				"It was only the Milky Way. I've been chasing that night ever since.",
			],
			"ask": "What did you see first, the first time you really looked up?",
			"options": ["The Milky Way", "A shooting star", "Too many to count"],
			"replies": [
				"Me too. Nobody forgets that band, the first time.",
				"Then you got lucky early. Most people wait years for a good one.",
				"That's the right answer. Keep not counting.",
			],
			"end": "Here. My spare thermos tea. Night shift rule: always carry two.",
			"gift": {"yerba_buena_tea": 1, "chocolate_bar": 1},
		},
		5: {
			"lines": [
				"Some nights after the group's gone, I lie down on the infield and just look. No laser, no talk.",
				"The school kids play ball there all day. They don't know the sky over second base is the best in the Valley.",
				"I'd like them to grow up with it still dark. That's the whole reason I take the readings.",
			],
			"ask": "What would you tell a kid about the dark?",
			"options": ["It's not scary", "It's worth saving", "Just look up"],
			"replies": [
				"Right. The dark's where the stars live. Nothing in it but owls and us.",
				"Yes. Lights get switched on one at a time. They can get switched off the same way.",
				"Ha. That's my whole program in two words. You could run it.",
			],
			"end": "I'll keep a thermos for you on program nights. Come find me on the field.",
			"gift": {"yerba_buena_tea": 1},
			"saves": ["yerba_buena_tea", "chocolate_bar"],
			"saved": "Saved you a cup from the field thermos. Still warm, almost.",
		},
	},
	"tina": {
		3: {
			"lines": [
				"My first bike was my brother's, and it was three sizes too big. I rode it standing up for two whole summers.",
				"My dad ran along behind me, holding the seat, all the way down our street. Then I heard him laughing, a long way back.",
				"He'd let go at the first mailbox. I think about that whenever somebody wobbles out of my rack.",
			],
			"ask": "Who taught you to ride?",
			"options": ["Somebody ran behind me", "I taught myself", "I'm still learning"],
			"replies": [
				"Then you know. You never catch them letting go. You only find out later that you've been doing it on your own.",
				"How many skinned knees? I keep bandages under the counter. They're nearly all for grown-ups.",
				"So's everybody. Look where you want to go, not at your front wheel. It works for bikes, anyway.",
			],
			"end": "Here, for your basket. You always get hungry about a mile before you notice.",
			"gift": {"trail_mix": 2},
		},
		5: {
			"lines": [
				"People ask me why it's free. It's a present, that's why. Thousands of people give what they can, and it turns into bikes.",
				"Most of them will never ride one. They'll never hear about the girl last week who'd never had a road without cars on it.",
				"So I keep a list of things like that, for them. On a bad day I get it out and read it.",
			],
			"ask": "What should I write down for today?",
			"options": ["The wind in the trees", "Coasting all the way home", "Having a friend to ride with"],
			"replies": [
				"That's on here about forty times. I'm writing it down again.",
				"Feet still, wheels ticking over. It's the nicest thing a bike ever says to you.",
				"Oh. Well, that one's going at the top.",
			],
			"end": "I'll leave something in the toolbox for you now and then. Look under the patches.",
			"gift": {"chocolate_bar": 1, "dried_apricots": 1},
			"saves": ["trail_mix", "dried_apricots", "chocolate_bar"],
			"saved": "From the toolbox. That's chain grease on the wrapper, not on the food. I checked.",
		},
	},
	"joseph_grinnell": {
		3: {
			"lines": [
				"I was born at Fort Sill, where my father was the agency doctor. As a boy in Pasadena I collected birds and stuffed them, badly.",
				"It took me years to learn that the bird is worth less than the note about it: where it was, when, and what it was doing.",
				"Every specimen in my museum has its page. Without the page, it's just feathers.",
			],
			"ask": "What would you most want written down?",
			"options": ["Where it was", "What it was doing", "The weather"],
			"replies": [
				"The exact place. Not 'near the Valley': which meadow, how far from the river, how high.",
				"Behavior. A dead bird can't tell you it was singing. Your notebook can.",
				"Everyone forgets the weather, and it explains half of what you saw. Good.",
			],
			"end": "Here. A field man's lunch. Eat it standing up, the way we do.",
			"gift": {"pilot_bread": 2},
		},
		5: {
			"lines": [
				"People ask why a park should keep its coyotes and its lions. Storer and I wrote it out for Science in 1916.",
				"A national park ought to be the one place where every animal that belongs here is left alone to be itself. Even the inconvenient ones.",
				"I won't see the end of that argument. You might.",
			],
			"ask": "Which animal would you speak up for?",
			"options": ["The coyote", "The mountain lion", "The pika"],
			"replies": [
				"Good. Everybody wants the deer. Somebody has to want the coyote too.",
				"Seldom seen and always here. A park with lions is a whole park.",
				"The smallest of the lot, at the top of the mountain, with nowhere higher to go. Yes.",
			],
			"end": "I'll leave something in your pack now and then. Field habits.",
			"gift": {"trail_mix": 2},
			"saves": ["pilot_bread", "trail_mix", "beef_jerky"],
			"saved": "From the field kit. Eat before you're hungry.",
		},
	},
}


## The hearts of the scene [param character_id] has waiting for you (3 or
## 5), or 0 if none.
static func ready_for(character_id: String) -> int:
	var scenes: Dictionary = SCENES.get(character_id, {})
	if scenes.is_empty() or character_id in SmallTalk.AWAITING_REVIEW:
		return 0
	var character := QuestLog.get_character(character_id)
	if character and character.needs_tribal_review:
		return 0
	var seen := int(Friendship.scenes.get(character_id, 0))
	var hearts := Friendship.hearts(character_id)
	for level: int in LEVELS:
		if level > seen and hearts >= level and scenes.has(level):
			return level
	return 0


## True once [param character_id] has shared their last scene with you.
static func close(character_id: String) -> bool:
	return int(Friendship.scenes.get(character_id, 0)) >= LEVELS.back()


## Plays the scene [param character_id] has waiting in [param box], as
## [param speaker], with a heart over [param anchor] at the end. Seen from
## the start, so walking off halfway doesn't bring it round again.
static func play(box: DialogueBox, character_id: String, speaker: String, anchor: Node2D = null) -> void:
	var level := ready_for(character_id)
	if level == 0:
		return
	var scene := scene_now(SCENES[character_id][level])
	mark_seen(character_id, level)
	await box.say(_lines(speaker, scene.get("lines", [])))
	var options: Array = scene.get("options", [])
	if not options.is_empty():
		var pick := await box.choose(scene.get("ask", ""), options, speaker)
		remember(character_id, level, pick)
		var replies: Array = scene.get("replies", [])
		if pick >= 0 and pick < replies.size():
			await box.say(_lines(speaker, [replies[pick]]))
	var after := _lines(speaker, [scene.get("end", "")])
	var got := give(scene)
	Friendship.owed.erase(character_id)
	if got != "":
		after.append({"speaker": "", "text": got})
	if anchor and anchor.is_inside_tree():
		Hearts.pop(anchor)
	Sound.play("heart", 0.0, 0.0)
	await box.say(after)


## Counts the [param level]-heart scene as shared.
static func mark_seen(character_id: String, level: int) -> void:
	Friendship.scenes[character_id] = level
	# their gift comes at the end: remembered until then, in case the game is
	# closed before it (see give_owed)
	Friendship.owed[character_id] = level
	if level == LEVELS.back():
		# the first thing they save for you comes a week from now
		Friendship.saved_for_you[character_id] = Friendship.today()
	Friendship.changed.emit()


## Keeps what you answered in that scene (nothing, if you backed out), for
## them to bring up later (see recall_line and later_line).
static func remember(character_id: String, level: int, pick: int) -> void:
	if pick < 0:
		return
	var key := "%s:%d" % [character_id, level]
	Friendship.answers[key] = pick
	Friendship.recalled[key] = Friendship.today()


## What you answered in the [param level]-heart scene, or -1.
static func answer(character_id: String, level: int) -> int:
	return int(Friendship.answers.get("%s:%d" % [character_id, level], -1))


## How they open the 5-heart scene, going by what you said at 3, or "".
static func recall_line(character_id: String) -> String:
	var lines: Array = HeartMemories.MEMORIES.get(character_id, {}).get("recall", [])
	var pick := answer(character_id, LEVELS.front())
	return lines[pick] if pick >= 0 and pick < lines.size() else ""


## In passing, some days after a scene and no oftener than RECALL_EVERY, a
## word about what you answered in it (the newest scene first), or "".
static func later_line(character_id: String) -> String:
	for i in range(LEVELS.size() - 1, -1, -1):
		var level: int = LEVELS[i]
		var pick := answer(character_id, level)
		var lines: Array = HeartMemories.MEMORIES.get(character_id, {}).get("later%d" % level, [])
		if pick < 0 or pick >= lines.size():
			continue
		var key := "%s:%d" % [character_id, level]
		if Friendship.today() - int(Friendship.recalled.get(key, 0)) < RECALL_EVERY:
			return ""
		Friendship.recalled[key] = Friendship.today()
		return lines[pick]
	return ""


## [param scene] as it plays now: a scene with a "since" (quest id, and the
## "lines" and "ask" to use once that quest is under way or done) says those
## instead, so a friend's news never runs behind their story.
static func scene_now(scene: Dictionary) -> Dictionary:
	var since: Dictionary = scene.get("since", {})
	if since.is_empty() or not (QuestLog.active.has(since.quest) or QuestLog.is_completed(since.quest)):
		return scene
	var out := scene.duplicate()
	for key: String in ["lines", "ask"]:
		if since.has(key):
			out[key] = since[key]
	return out


## Hands over what [param scene] gives you and returns "Received ..." (or "").
static func give(scene: Dictionary) -> String:
	var got := PackedStringArray()
	var items: Dictionary = scene.get("gift", {})
	for id: String in items:
		Inventory.add(id, int(items[id]))
		got.append(ItemDB.count_name(int(items[id]), ItemDB.get_item(id).display_name))
	var gear: Dictionary = scene.get("gear", {})
	for id: String in gear:
		Gear.add(id, int(gear[id]))
		var gear_name := Gear.get_gear(id).display_name
		got.append(gear_name if int(gear[id]) == 1 else ItemDB.count_name(int(gear[id]), gear_name))
	return "Received %s." % ", ".join(got) if not got.is_empty() else ""


## Hands over the gifts of scenes the game was closed in the middle of.
static func give_owed() -> void:
	for id: String in Friendship.owed:
		var scene: Dictionary = SCENES.get(id, {}).get(int(Friendship.owed[id]), {})
		if not scene.is_empty():
			give(scene_now(scene))
	Friendship.owed = {}


## What a close friend has saved for you, handed over now if it's been
## SAVE_EVERY days since the last: their line and "Received ...", or [].
static func saved_gift(character_id: String, speaker: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if not close(character_id):
		return lines
	var scene: Dictionary = SCENES.get(character_id, {}).get(LEVELS.back(), {})
	var saves: Array = scene.get("saves", [])
	var last := int(Friendship.saved_for_you.get(character_id, -SAVE_EVERY))
	if saves.is_empty() or Friendship.today() - last < SAVE_EVERY:
		return lines
	Friendship.saved_for_you[character_id] = Friendship.today()
	var id: String = saves[(Friendship.today() / SAVE_EVERY) % saves.size()]
	Inventory.add(id)
	lines.append({"speaker": speaker, "text": scene.get("saved", "")})
	lines.append({"speaker": "", "text": "Received %s." % ItemDB.count_name(1, ItemDB.get_item(id).display_name)})
	return lines


## Every line of [param character_id]'s scenes, for checking them over.
static func all_lines(character_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	var scenes: Dictionary = SCENES.get(character_id, {})
	for level: int in scenes:
		var scene: Dictionary = scenes[level]
		out.append_array(PackedStringArray(scene.get("lines", [])))
		out.append_array(PackedStringArray(scene.get("replies", [])))
		var since: Dictionary = scene.get("since", {})
		out.append_array(PackedStringArray(since.get("lines", [])))
		if since.get("ask", "") != "":
			out.append(since.ask)
		for key: String in ["ask", "end", "saved"]:
			if scene.get(key, "") != "":
				out.append(scene[key])
	for lines: Array in HeartMemories.MEMORIES.get(character_id, {}).values():
		out.append_array(PackedStringArray(lines))
	return out


static func _lines(speaker: String, texts: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for text: String in texts:
		if text != "":
			out.append({"speaker": speaker, "text": text})
	return out
