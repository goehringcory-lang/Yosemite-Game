# Writing guide

The reference for the final editing pass on Valley Days' written words. It has four parts: house style (settled), line craft, a voice sheet for every speaker, and a drift list of concrete things to fix.

**How to use it.** Edit toward the voice sheet, not toward your own ear. The sheet describes what each person's strongest existing lines already do. When a line is fine, leave it alone. Trim, split and fix; do not add story beats, new facts or new jokes.

## Frozen text: do not edit

- **Native characters (no longer frozen):** `tenaya`, `maggie_howard` (Tabuce), `lucy_telles`, `maria_lebrado`, `carrie_bethel`. Their lines, bios, quests (`tenaya_ahwahnee`, `tabuce_acorns`, `tabuce_chuckah`, `lucy_basket`, `lebrado_villages`, `bethel_trade`) and Register pages may be updated where they need it (a typo, house style, a fact that's wrong, a line that reads badly), with the same care as new lines (Cory, 2026-12-16). New lines for them are welcome too (see QUESTS.md).
- **Chef Marchand's carved-oak lines** in `ahwahnee_chef_larder` are approved (see CAST.md). Leave them.
- **Real names stay as written:** Kauk, Chongo, Ranger Dick Ewart, Brian and Jenn Shoor, Michael Kochakji, and every historical name. So do creator-chosen proper nouns such as Megatron, King Cobra, Huff, Space Camp and Sunrise Prom.
- **Drug references** in the Crow and Huff scenes stay.
- **Eras overlap on purpose.** Galen Clark quotes Jo Tolliver; Hill teases "young Adams." That is the game's premise, not an error. "Anachronism" in this guide means diction (an 1870s speaker using modern slang) or a visitor tagged to one decade describing things from another, never who knows whom.

## 1. House style (settled)

| Point | Rule |
|---|---|
| Spelling | American. |
| around / round | "around" in narration, objectives, journal and item text. In dialogue, "round" is allowed only for the British and Irish-born (Muir, Anderson, McCauley, Degnan, Hill) and in fixed idioms ("come round"). |
| Compass words | Closed: southeast, northwest. |
| The Valley | "the Valley" and "Valley floor" capitalized for Yosemite Valley. Existing practice, keep it: "this valley", "a valley", "the whole valley" stay lowercase, and so does Hetch Hetchy's valley. |
| Guardian | The office is capitalized. |
| The Register | Capitalized when it is the book ("write it in the Register"). |
| Dashes | No em or en dashes in prose. Use a colon, a comma or a full stop. |
| Ranges | "1968 to 1969", "8 PM to 2 AM". |
| Units | Feet and miles. Rope lengths in meters. |
| Numbers | Signs, objectives and UI use numerals with commas (3,000 feet). Dialogue spells numbers out ("three thousand feet", "forty-seven days"). Years, grades (5.10b) and clock times stay numerals everywhere. Short years in speech take an apostrophe: '58. |
| Salathé | Always with the accent: Salathé, Steck-Salathé. |
| El Cap | Only in climbers' speech. Everyone else, and all narration and UI, says El Capitan. |
| Register notes | Player-facing text never shows "Dramatized" or "Documented". |

## 2. Line craft

### Dialogue lines

The box shows at most 220 characters at a time (`DialogueBox.PAGE_CHARS`, about four rows) and cuts longer lines at the last sentence break. Small talk and heart scenes already sit at a median of 70 to 90 characters with none over 180. Quest lines run longer, and 35 of them are over 220.

- **Target:** 60 to 140 characters, one or two sentences. **Ceiling:** 180. Nothing over 220: if the box would split it, split it yourself, as separate array entries, where the thought turns.
- **One job per line.** A line is a fact, a feeling, or an instruction. When it does two, split it. The instruction goes last so it is what the player is holding when the box closes.
- **Quest intros:** three lines is the norm, four the limit (the median is three; a few run to six). Order: who I am or what is wrong, why it matters to me, what I need. The Guardian aside, where there is one, takes one line.
- **Small talk:** one page, one thought, and it ends on the image or the joke. No second sentence that explains the first.
- **Heart scenes:** three lines, a question, a one or two sentence reply, a closing line. Do not lengthen them.
- **Emphasis:** word choice first. Capitals for one word per scene at most (Wren and Dot are the only regular users). No stacked punctuation except Wren's "?!".

### What counts as over-explaining

- **Restating the tracker.** The objective already says what, how many and where. The speaker says why. Counts and places belong in dialogue only once, in the ask, and again in the reminder.
- **Game numbers in a character's mouth.** "Worth at least 25 energy" and "will mean a quarter more" are UI talk. In voice it is "a proper field lunch" or "enough for two days"; the number lives in the objective or the reward toast.
- **Explaining the joke.** "It's hot as an oven in the bakery by ten. Mind you, it is an oven." works because it stops. If a line carries on after the laugh, cut what follows.
- **Saying the moral.** One aphorism per scene at most. If a line ends with "That's the whole secret" or "That's the job", try it without that sentence first.
- **Praising the player twice.** One "well done" per turn-in. The "done" line reacts to what was brought; the outro looks ahead.
- **History lectures.** One date or number per line. The Register and the journal carry the rest.

### Objectives, reminders, journal, items

- **Objective** (quest list): imperative, verb first, numerals for counts, the place last. Name the person in full the first time. Aim for 60 characters or fewer, 80 at most (40 of 204 are over 80 today). A parenthesis is only for a where or when hint. Model: `Bring James Lamon 3 yampah roots`, `Tick the Glacier Point Apron, 5.7 (the slab above Curry Village)`. One objective is one action; "then tell X" belongs in the next step.
- **Reminder** (the giver, while a step is open): in voice, one or two sentences, what and where only. It may repeat the ask. It does not retell the intro.
- **Done** lines: react first, then hand over. No recap of what the player just did.
- **Out of season:** one line, says when to come back, in voice.
- **Journal:** the game talks to the player as "you", in plain contracted sentences. Things done are past or present perfect ("You found the lost Guardian", "You've stood on every summit in the log"). Hints are imperatives or hearsay with a place and season, never a pin ("Greg at Curry Village knows every hole on the Merced"). Empty states are one short sentence. Counts and lists use numerals and the " · " separator already in use. No first-person diary voice.
- **Item descriptions:** one or two sentences, 50 to 130 characters. First what it looks like or where it grows, then what to do with it, as a short imperative ("Cook it."). Present tense, no speaker's voice, no jokes that need a second read. Gear may run to three sentences when the third states the effect.
- **Narration lines** (speaker ""): present tense, one sentence, "around" not "round", numerals.

## 3. Voice sheet

Each entry: diction, sentence shape, contractions, deliberate tics, and what they never say. Anchor lines are the existing lines to pull others toward.

### Nineteenth-century Valley (1850s to 1890s)

- **Galen Clark** (Guardian, New England-born): measured, courteous, dry. Medium sentences that end on a quiet turn. Contractions yes. Tics: "mind", "an old man", and the habit of crediting who was here first. Calls people Mr. and Mrs. Never slang, never hurry. Anchor: "In my notes I've written you down as reliable. That's my highest mark."
- **James Lamon** (settler): plain farm talk, short and wry. Drops the subject ("Put some aside for you"). "A man could do worse", "Thank you kindly". Subjects are apples, deer, snow, the roof. Never abstract, never a date.
- **George Anderson** (Scottish blacksmith): blunt, proud, iron in every image. Short sentences. Scots is light: "Aye", "I'll not lie", "the bit I'm proud of", "hangs about". Says "the Dome", never "Half Dome's cables". No dialect spelling.
- **James McCauley** (Irish trail builder and innkeeper): a showman who brings everything back to the toll. Exclamations, "I'll argue that with anybody", "folks", "a fine thing". Cheerful about money, never apologetic.
- **Bridget Degnan** (Irish baker): warm, brisk, teasing. Light Irish syntax: "You've a good face", "sure", "Go on", "a bit of". Bread, oven, her husband John. Never complains without a joke attached.
- **Thomas Hill** (English-born painter): rounded, formal, a little grand. Few contractions: full forms are the default ("I have painted", "I do not"), and a contraction is the exception inside a quick aside. Pigment words (burnt sienna, vermilion, glaze). "If you please", "my thanks". Says "autumn" as readily as "fall". Never "folks", never "you've got".
- **John Muir** (Scottish naturalist): rapturous and exact at once. Exclamations, long rolling sentences beside very short ones, nature that sings, writes and calls. "Mountaineer", "botanize", bread and tea. Contractions light. May say "round". Never cynical, never technical climbing terms. His one line of self-correction about Native people (`muir_glacier` outro) is fixed text.

### Early park (1900s to 1930s)

- **François Matthes** (Dutch-born USGS geologist): precise, delighted by evidence. Formal with light contractions; full forms when he concludes ("The Sierra is not finished yet"). Survey nouns (plane table, trimline, erratics, joints). "Precisely!", "Splendid!". Never folksy.
- **Joseph Grinnell** (zoologist): clipped field-note imperatives: date, place, height, weather. "Write it down." "I've a longer walk in mind." Values a record over a story. Dry, no exclamation marks, no sentiment beyond one flat closing line ("I won't see the end of that argument. You might.").
- **Clare Marie Hodges** (first woman ranger, 1918): level, practical, deadpan. Reports in lists of three ("two bears, one lost camper, and a deer in the station garden"). Gives orders plainly: "That's not a suggestion." "Folks" for visitors. Never gushes, never apologizes.
- **Enid Michael** (ranger-naturalist): exact and gently corrective. Always turns the player's eye to something small. "Know it before you pick it, and never take the last one." "Please" on instructions. Light contractions. Never vague about a species.
- **Jennie Curry** ("Mother Curry"): hostess and boss in one. Counts things (cots, soup bowls, pie plates), mentions David, feeds people. "Oh, my!", "You're a dear." Firm underneath. Never coarse.
- **Ansel Adams**: light and time, measured in minutes and plates. Courteous, musical, self-mocking. "Splendid!" Medium sentences, contractions yes. Calls him "Jules", her "Virginia". Never brags about a print.
- **Dick Leonard** (Berkeley lawyer, RCS): the patient instructor. Explains by analogy ("like catching an egg"), repeats the rule ("Always thank your belayer"). Friendly, tidy, complete sentences. Never reckless or showy.
- **Jules Eichorn** (climber, music teacher): everything is music: keys, rests, rhythm, pitch. Gentle and young. "Ansel" by first name. Short lyrical sentences. Never technical for long.
- **Bestor Robinson** (lawyer, planner): lists, counts, hours of daylight. "Splendid!", "Quite right", "famously". A little pompous and aware of it. Every answer returns to the plan or the list. Never improvises.
- **Lucien Marchand** (Ahwahnee chef): imperious and funny. French shows in rhythm, not spelling: declarative verdicts, "Ah!", an occasional "my friend". Full forms for verdicts and scolding ("There is always a washtub bass"); contractions only in quick kitchen asides. Never "yeah", never unsure about food.
- **Arthur Bellamy** (El Portal station agent): genial railroad talk: freight, timetables, the gorge. "Folks", "Well now", "Much obliged". Drops the article at the start of a line ("Last freight's cleared the siding"). Says El Capitan in full. Never in a hurry.

### Mid-century climbers (1940s to 1960s)

- **John Salathé** (Swiss blacksmith): **no contractions, ever.** Short declaratives, steel and honesty. "Ja" at most once per line, and not in every line. Occasional present-for-future ("From now on I keep something for you"). Says El Capitan and "the Sentinel". Never slang, never idiom-heavy American phrasing.
- **Warren Harding**: wry, self-mocking, anti-pious. Fragments and punchlines, wine and stubbornness. "Royal" by first name, "El Cap", "some fool", "crazy". Contractions always. Never earnest for more than one sentence, never preaches.
- **Royal Robbins**: spare and principled. Short declaratives, questions about how, not what ("How did you climb it?"). "Style", "clean", "the next party". Dry humor only at Warren's expense. Rare contractions in statements of principle. Never exclaims.
- **Beverly Johnson**: calm, exact, understated. Counts things twice. "Nice." "Good." Short sentences. Says "El Cap", "wall food", "rations". Warm in one closing line, never more. Never dramatic about danger.

### 1960s and 1970s staff and regulars

- **Wren Alvarez** (new shop hire, then guide): fast, eager, self-interrupting. Short bursts, restarts ("Okay. Okay."), confessions about being late. Marty, slab, "trust the rubber". The only speaker who may use "?!". Keep the energy, but in period: "Oh my gosh", "neat", "far out" at most; not present-day internet cadence.
- **Marty Kessler** (Mountain Shop): deadpan, dry, counts stock. Short flat sentences, soft underneath. "Hey, now." Coffee in the back. Calls himself "a guy behind a counter". Never exclaims.
- **Greg** (fishing guide): loose and sly, fish as people. "Huh?", "partner", "about yea big", "little guys". Run-on enthusiasm, then a two-word stop. Never technical without a joke.
- **Jo Tolliver** (rescue lead): terse and procedural. Imperatives ("Stay put.", "Carry a light."). The creed, used sparingly: "Everybody gets found." "Yeah." and "Same." are hers. Never sentimental for more than one line.
- **Mateo Reyes** (rescue cache): careful and gentle, a quartermaster's eye. Drops the article ("Radio's on day and night"). Gear has pages and names (the rope called Lupe). "Weird, huh?" Never boasts.
- **Michael Kochakji** (Tuolumne post office): kind, droll, sees the hikers through their boxes. Understatement, says less than he knows ("...I said nothing."). Postal words: general delivery, postmark, the mail truck. Never loud.
- **Marit Solberg** (Norwegian ski teacher): crisp instruction in beats ("Kick, and glide."). Wax and snow words (klister, corn snow, corduroy). One Norwegian word at most ("Takk"). Light contractions, "please" on rules. Never mushy about snow.
- **Cobble** (trail crew): gruff, funny, crew plural ("we", "crew does that too"). Stone, rock bars, mosquitoes, Megatron. "Good on you", "Don't make it weird." Fragments. Never polished, never mystical.
- **Ranger Dick Ewart**: every sentence ends ", anyway." No exceptions, including one-clause sentences. Otherwise plain trail-leader instructions. **The tic is deliberate. Keep every one.**
- **Ranger Pruitt, Ranger Okafor, patrol and naturalist rangers:** one-sentence regulations with the reason attached. Polite, flat, contracted. No jokes except Pruitt's dry single line.
- **High Sierra Camp crews:** managers are brisk hosts (times, bells, the string); cooks are dry and count eggs; helpers are young and joke about the work. Brian and Jenn Shoor's lines about each other are theirs alone.
- **Packers (Hank Lyle, June Okada):** mule wisdom, short, deadpan. "Well. One."
- **Dot Pemberton** (scope watcher): running commentary on parties, shouted place names ("the Great Roof!"), possessive about the scope. Capitals allowed once.
- **Doris Pell, Fran and Walt Iverson, Kenji Mori** (loop hikers): one trait each: the tally, the organizer, the carrier, the straggler with a camera. Four to eight words a line.
- **Switchback and the thru-hikers:** miles, food, feet. Trail names. Dry about being lost.

### Present day

- **Chongo:** physics as scripture, deadpan cosmic. "Man" once a line at most, chapter citations. Never hurried.
- **Crow:** low and watchful, short sentences, the creek and the ravens. "Well. They know a name." Never explains himself.
- **Dara Whitlow** (Yosemite Conservancy naturalist, invented): unhurried, warm, exact. Turns numbers into time and distance ("That light left Vega twenty-five years ago"). "Please" on light etiquette ("Red light only, please"). Short sentences, contractions. Never "amazing", never a lecture: one fact a line, then look up. The stargazers with her are one trait each (the list-making kid, the amateur with his own scope, the honeymooner, the retired teacher).
- **Tina** (Yosemite Conservancy's Bike Share, invented): sunny and quick, hands never still. Short sentences, bike words (squeak, clunk, flat, the back wheel). The bikes are people to her: they're "she", and one's called Fourteen. A rule always comes with its reason ("Please stay off the dirt: a tire track in a meadow can last for years"). The jokes are on herself or the bikes, never on the rider. She says it's free once, and says who paid for it. Never flirty, never a slogan.
- **Huff crew (Rico, Macy, Devon, Tessa):** shift talk and the party after ten. Modern casual is correct here and only here. Each owns one object: Rico the speakers, Tessa the lights, Devon the cooler, Macy the clearings.

### Everyday visitors by decade

One trait, one line. Diction follows the decade on their card: 1880s stage travelers are formal and astonished ("Trout!"); 1900s to 1930s visitors are polite and exclamatory; 1950s campers are family-plain; 1970s climbers are laconic and broke. Contractions for everyone after 1900. A visitor describes only what exists in their decade.

## 4. Drift list

Grouped by kind. Each item gives the file, the text, and the direction. Items marked *(decide)* need a call from the creator before editing.

### Facts that disagree

1. **Cobble's count.** `data/characters/staff/cobble.tres` bio: "fifteen summers" and "has lit Megatron every year since the first one". `scripts/story/heart_scenes.gd`: "First Megatron was my second summer. Marta and me and a pile of boxes." `data/quests/cobble_megatron_match.tres`: "Fourteen years I've lit him" and "the same one Marta made with me my first summer". `scripts/story/small_talk.gd`: "Fourteen summers I've had nobody to hand the torch to." Fifteen summers with Megatron from the second gives fourteen, so the numbers can stand; the line that breaks it is "my first summer" in the quest intro. Make it the first Megatron year.
2. **Wawona naturalist (1920s card)** in `scripts/world/travelers.gd`: "Over the South Fork bridge to the History Center", "Every cabin in this yard was moved here piece by piece to save Yosemite's pioneer history" (the center dates from around 1960), and "before the stages stir up the dust". Also "Galen Clark guarded these giant trees back in 1857": Clark's bio has him Guardian from 1866; 1857 is when he explored the grove. *(decide: change the decade on the card or the lines.)*
3. **Bear boxes before their time.** `visitor_housekeeper.tres` (1940s): "Keep your food in the bear box." `visitor_store_shopper.tres` (1950s): "Keep everything in the bear box." Era-true would be the car or the cabin shelf, as the 1950s Camper already says.
4. **Pavilion cook (1950s)**, `visitor_pavilion_cook.tres`: "Three hundred hungry climbers and one stove." Three hundred campers, not climbers, in that decade.
5. **Clare Hodges (1918)**, `data/quests/hodges_pack_setup.tres`: "That's Leave No Trace, and there are wilderness rangers out there who check." The phrase is from the 1980s. She can describe the practice ("you leave it like nobody slept there") without the brand; the quest title can keep it.
6. **Jules Eichorn**, `heart_scenes.gd`: "The summer we climbed the Spire, I was twenty-two." The first ascent of Higher Cathedral Spire was in April 1934. "The spring" or "the year". *(verify)*
7. **Beverly Johnson**, `small_talk.gd`: "Rain on a portaledge fly." and `heart_scenes.gd`: "at night on the portaledge". Her 1978 solo predates portaledges; hammock or bivouac. *(verify)*
8. **Donohue Pass** is misspelled once: `travelers.gd`: "Tomorrow it's up Lyell Canyon toward Donahue Pass."
9. **Arthur Bellamy**, `small_talk.gd`: "Spring's my favorite month in the gorge". Season, not month.

### Voice drift

10. **Salathé contracts in small talk.** `small_talk.gd`: "You drive a piton like you're listening to it. Good. Steel tells you when it's right." and "The steel doesn't mind the cold." His quest and heart scenes use none. Expand all of them. Also thin "ja": it is in three of his small-talk lines and four heart-scene lines.
11. **Thomas Hill swings between two voices.** Formal in `heart_scenes.gd` ("I have painted Bridalveil Fall more times than I care to count") and `hill_last_canvas.tres` ("No, do not worry. I will not crush them"); loose in `small_talk.gd` ("You've got a painter's patience. Most folks walk right past", "Turpentine's open") and `hill_painters_light.tres` ("I'd like a second opinion", "A painter shouldn't skip lunch"). Pull toward the formal one.
12. **Chef Marchand, same split.** `marchand_prom_gown.tres`: "There is a gown in there that has not danced since 1956... or I will know." `small_talk.gd`: "I'm the only man in the Valley who's warm." Keep full forms for his verdicts; allow contractions only in asides.
13. **Wren reads as the 2010s.** `heart_scenes.gd`: "Ha! Okay, rude. Correct, but rude.", "Best week ever, after that.", "Like, actually doing it." `small_talk.gd`: "That's so cool. Way cooler than selling chalk bags." `wren_first_client.tres`: "Maybe that's a thing." Keep the pace and the self-interruption, change the idiom.
14. **"Sent" for a climb, in the 1970s.** `small_talk.gd`: Wren "You sent %s?!", Mateo "Heard you sent %s", Kochakji "Word at the grill is you sent %s". Period words are "did", "got up" or "ticked" (Marty already says "ticked"). Kochakji is not a climber and should not have the slang at all.
15. **Camp kid (1950s)**, `travelers.gd`: "Do eggs go bad if you walk slow? Asking for me." A present-day meme. End on the question.
16. **Thru-hiker (1970s)**, `travelers.gd`: "Zero day in Tuolumne." Later trail slang; "Rest day" or "Layover day".
17. **Stiff, uncontracted visitor lines** among contracted neighbors. `visitor_ranger.tres`: "That is where the rock came off." `visitor_shop_climber.tres`: "I would take a good afternoon on the slabs any day." and "Never trust a rope that is older than you are." `visitor_tourist.tres`: "I have taken forty photographs", "I have been promised a wonder." `visitor_store_shopper.tres`: "Somebody has been picking from the old orchard, I think." Contract them, except the 1930s Tourist's "I have been promised a wonder", which earns its formality.
18. **"Thank you kindly" from four people.** `small_talk.gd`: Lamon, Anderson, Matthes, Grinnell. It belongs to Lamon and Anderson. Matthes and Grinnell need their own thanks.
19. **Non-climbers saying El Cap.** `scripts/story/happenings.gd` (Dot Kimura, photographer): "watch the east edge of El Cap". Also UI: `scripts/story/achievements.gd`: "On Top of El Cap".
20. **American speakers saying "round".** `small_talk.gd`: Wren "I'd turn him round again", Jo "turned a party round on the Apron". And one objective, which is narration: `clark_grove_fire.tres`: "Clear the fuel from round 4 sequoias by the Grizzly Giant".

### The same phrase from many mouths

21. **"That's the whole ___."** About 25 uses across speakers: Dot ("That's the whole job"), Greg ("That's the whole thing", "this is the whole secret"), Degnan ("That's the whole secret of a bakery"), Hill ("That is the whole secret of Wawona"), Jo ("That's the whole lecture"), Marty ("That's the whole festival"), Mateo ("That's the whole message"), Robbins ("That's the whole book in two words"), Enid ("That's the whole of natural history"), Leonard ("that's the whole game on slab"), camp managers ("That's the whole idea"), and more in `wren_reference`, `lost_guardian`, `kochakji_camp_mail`, `kochakji_general_delivery`, `hodges_pack_setup`, `solberg_kick_and_glide`, `ansel_monolith`, `happenings.gd`, `festivals.gd`, `guided_hikes.gd`. Keep it for Greg, Jo and Robbins. Cut or rephrase the rest.
22. **"Ha!" opens 30 replies in `heart_scenes.gd`**, from nearly every speaker including Salathé, Matthes and Hill. Keep it for Lamon, Anderson, McCauley, Harding, Jo and Cobble. Robbins's flat "Ha." is his own and stays.
23. **Grading the player's answer.** `heart_scenes.gd`: Hodges "Good answer." twice and "That's the best answer I know"; Salathé "Ha! Good answer."; Jo "Right answer."; Lamon, Harding and Cobble "That's the right answer"; Anderson "Best answer of all."; Adams "The best answer."; Matthes "A fine answer."; Hill "Well answered." Let Hodges keep the run of three. The others should answer the content.
24. **"Secret."** Adams "Do you want to know a secret", Marty "Want to know a shop secret?", Degnan "the whole secret of a bakery", Curry and Harding both "That's the real secret.", Clark "you've found the secret already", Hill "the whole secret of Wawona", Greg "this is the whole secret". Two per game is plenty.
25. **Heart-scene openers.** "Do you know how/why/what" (Clark, Degnan, Hodges, McCauley, Marchand), "Want to know/see/hear" (Anderson, Marty, Mateo, Kochakji), and a near twin: Clark "I'll tell you something I don't tell the visitors." and Anderson "I'll tell you the part I don't tell the tourists." Vary the entry; change one of the twins.
26. **"From now on ... now and then"** in one sentence. `heart_scenes.gd`: Marty "From now on there'll be something behind the counter for you now and then."; the same doubling for Jo, Mateo and Bellamy. Pick one. "Now and then" appears 18 times in the file's closing lines overall.
27. **The stayed-for-a-season story.** Lamon "I came for a season and stayed for that sound."; Mateo "I came here to climb El Cap and stayed for the people." and "came to Camp 4 to climb and never left the site"; Kochakji "Never left, really."; Hotel guest "I came for a week. I've stayed three."; and five camp helpers with the identical "I came up for one summer, six years ago." Keep Lamon's and Kochakji's. Give Mateo one, not two.
28. **High Sierra Camp crews share idle lines word for word** across all five camps (`data/characters/staff/hsc_*`): every cook says "If you smell cinnamon, that's me.", every helper "I came up for one summer, six years ago.", every manager "Dinner's at six. You'll hear the bell." A player walking the loop hears each five times. *(decide: one distinct line per person, written from the camp's own `CAMP_LINES` facts, or accept the repeats.)*
29. **"Never the same twice."** Hill (`heart_scenes.gd`: "the fall is never the same twice"), Marit ("It's never the same twice."), the Day hiker (`travelers.gd`), and the Landscape painter ("it's never the same"). Hill keeps it.
30. **"Bring more than you think."** Harding ("Bring more food than you think. Then bring more again."), Salathé ("Bring more than you think."), the Hetch Hetchy angler ("Bring more water than you think."), Ewart ("Drink more water than you think you need, anyway."). Harding and Ewart keep theirs.
31. **Friend-level lines built on one frame.** `small_talk.gd`: Leonard "You hold a rope like you mean it." and Marit "You stand on your skis like you mean it now."; "I can tell" closes lines for Bestor, Enid (twice), Greg and Marit; Eichorn "You're on that list now." and Jo "You're on that list."; Clark, Marty and Kochakji all say "regular"; Hodges, Marchand and Cobble all say "You'd make a fine/decent ___." One owner each.
32. **Small repeats between two people.** "After my own heart" (Degnan, Bestor); "thought I'd gone mad" (Lamon, Anderson, three scenes apart); "That's what I'd have packed" (Eichorn, Bestor, both as their gift thanks); "Honest." as a reply (Lamon, Bestor, Anderson, Robbins, Marit, Greg, Bellamy).
33. **Midday light and five o'clock.** Hill "I clean my brushes till five o'clock"; Adams "I spend the middle of the day in the darkroom and come out at five"; Photographer "The middle of the day is for lunch"; Landscape painter "gold around five". Adams keeps the darkroom; Hill needs a different summer line.
34. **Harding tells the last night four times.** `small_talk.gd` (fall), `heart_scenes.gd` (3 hearts), `harding_summit.tres` outro, and his Register page in `register_pages.gd`. The punchline "El Cap looked in (much) better shape than I did" is in both the outro and the Register page. Keep the full telling in the quest outro, the joke in the Register, and make the small-talk line about something else from November.
35. **Two rangers, one sentence.** "Every footprint shows for a season." in `travelers.gd` (patrol ranger) and `visitor_ranger.tres`. And the camp managers' "Every camp is a day's walk from the next." matches Ewart's idle line minus "anyway"; leave Ewart's, change the managers'.
36. **"Winter's for ___."** The season lines in `small_talk.gd` lean on one frame: Leonard "Winter's for mending ropes", Eichorn "Winter's for piano", Harding "Winter's for telling the El Cap story", Enid "Winter's for writing up", Kochakji "Spring's for sorting", Cobble "Summer's for stone", Marit "Fall's for waxing". Fine a few times; recast half.

### Capitals, terms, mechanics

37. **The Valley, lowercase.** Clark's idle line: "The valley had keepers long before that." `eichorn_apron.tres`: "just to watch the valley wake up". `scripts/ui/end_credits.gd`: "%d days in the valley", "Your time in the valley". Bios in `galen_clark.tres` (three times) and `john_muir.tres`. Greg's "the real show in this valley" is correct as it stands.
38. **The Register.** `clark_register.tres`: "This is my register." `heart_scenes.gd` (Hill's question): "Will you keep looking once the register is full?" Objectives use "the Register". Capitalize Hill's; Clark's "my register" can stay as a common noun. *(decide)*
39. **The Pavilion.** `small_talk.gd` (Jennie Curry): "Lunch at the pavilion!" Capitalized everywhere else.
40. **Game numbers spoken aloud.** `matthes_reading_ice.tres`: "pack a proper field lunch worth at least 25 energy" and the reminder "Pack trail food worth at least 25 energy." `hill_last_canvas.tres`: "Any gift you share around the park will mean a quarter more."
41. **Numbers in objectives.** Most use numerals ("Bring James Lamon 3 yampah roots"); a few spell out: `cobble_megatron_match.tres` "Bring Cobble twelve cans of King Cobra", and "Pack food worth 40 energy for sixteen pitches" (`bestor_arches.tres`, `wren_long_way.tres`). Numerals.
42. **En dashes in life dates.** The `years` field ("1814–1910") is shown in the journal's People chapter (`journal.gd`, the `character.years` line). *(decide: keep as a typographic label, or change all twenty to "1814 to 1910".)*
43. **Names that collide** *(decide; invented names only)*: Dot Pemberton (scope) and Dot Kimura (`happenings.gd`), both in El Capitan Meadow; Kenji Moore (Sunrise helper) and Kenji Mori (loop hiker); Ranger Pruitt, Walt Pruitt (Vogelsang cook) and Walt Iverson; June Okada (packer) and Kochakji's "postmaster... a woman called June".
