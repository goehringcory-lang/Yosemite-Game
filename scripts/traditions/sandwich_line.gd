class_name SandwichLine
extends RefCounted
## The rules of the sack-lunch line at Merced Lake, the morning after the
## Beach Party (SandwichScreen draws it): last night's dinner tickets on the
## rail, one per guest who ordered a lunch for the trail; for each, bread,
## then the filling, then the extra if the ticket asks for one, then into
## the paper bag with their name on it. A wrong thing on the bread and that
## sandwich goes on the crew's plate (nothing's wasted: the crew eats the
## mistakes) and you start the ticket again. The bell ends it.

signal bagged(ticket: Dictionary)
signal mistake(what: String)

## The bins along the counter, left to right: [id, name, what it is].
const BINS := [
	["wheat", "Wheat", "bread"],
	["sourdough", "Sourdough", "bread"],
	["turkey", "Turkey", "filling"],
	["pbj", "PB&J", "filling"],
	["veggie", "Veggie", "filling"],
	["cheese", "Cheese", "extra"],
	["mustard", "Mustard", "extra"],
	["bag", "Bag it", "bag"],
]
## Who ordered (the tent they're in goes on the ticket too).
const GUESTS := ["Dolores", "the Okafors", "Mr. Brandt", "Ruth", "Sam", "Lee", "Grandpa Joe", "Priya",
	"the Halvorsens", "Bea", "Tomás", "Marguerite", "Ollie", "Dr. Fenn", "June B.", "Walt"]
## Lunches on your share of the rail.
const WANTED := 12

var tickets: Array[Dictionary] = []
## Which ticket you're on, and what's on its bread so far (bin ids).
var current := 0
var stack: Array[String] = []
var cursor := 0
var made := 0
var mistakes := 0
## Seconds left before the bell.
var time_left := 0.0
var _rng := RandomNumberGenerator.new()


## [param seconds] until the bell; [param seed] of 0 or more deals the same
## tickets every time (tests).
func _init(seconds: float, seed := -1) -> void:
	time_left = seconds
	if seed >= 0:
		_rng.seed = seed
	else:
		_rng.randomize()
	for i in WANTED:
		tickets.append(_ticket(i))


func _ticket(i: int) -> Dictionary:
	var bread: String = ["wheat", "sourdough"][_rng.randi() % 2]
	var filling: String = ["turkey", "pbj", "veggie"][_rng.randi() % 3]
	var extra := ""
	if filling != "pbj":
		extra = ["", "cheese", "mustard"][_rng.randi() % 3]
	return {"guest": GUESTS[(i * 5 + _rng.randi() % 3) % GUESTS.size()], "tent": 1 + _rng.randi() % 20,
		"bread": bread, "filling": filling, "extra": extra}


func is_over() -> bool:
	return time_left <= 0.0 or current >= tickets.size()


func ticket() -> Dictionary:
	return tickets[current] if current < tickets.size() else {}


## The bins the ticket wants, in order, ending with the bag.
static func recipe(t: Dictionary) -> Array[String]:
	var out: Array[String] = [t.bread, t.filling]
	if t.extra != "":
		out.append(t.extra)
	out.append("bag")
	return out


## What the ticket says, in words: "Turkey on wheat, mustard".
static func describe(t: Dictionary) -> String:
	var text := "%s on %s" % [name_of(t.filling), name_of(t.bread).to_lower()]
	if t.filling == "pbj":
		text = "PB&J on %s" % name_of(t.bread).to_lower()
	if t.extra != "":
		text += ", " + name_of(t.extra).to_lower()
	return text


static func name_of(id: String) -> String:
	for bin: Array in BINS:
		if bin[0] == id:
			return bin[1]
	return id


func step(delta: float) -> void:
	if not is_over():
		time_left = maxf(time_left - delta, 0.0)


func move(dir: int) -> void:
	cursor = clampi(cursor + dir, 0, BINS.size() - 1)


## Puts the thing in the bin under the cursor on the bread (or bags the
## lunch). Returns true if it was right.
func press() -> bool:
	if is_over():
		return false
	var id: String = BINS[cursor][0]
	var want := recipe(ticket())
	if stack.size() < want.size() and want[stack.size()] == id:
		stack.append(id)
		if id == "bag":
			made += 1
			bagged.emit(ticket())
			stack.clear()
			current += 1
		return true
	mistakes += 1
	stack.clear()
	mistake.emit(id)
	return false


## The bin the ticket wants next (for the hint and the test's bot).
func wants_next() -> String:
	if is_over():
		return ""
	return recipe(ticket())[stack.size()]


static func bin_index(id: String) -> int:
	for i in BINS.size():
		if BINS[i][0] == id:
			return i
	return -1
