class_name PackLoad
extends RefCounted
## The rules of loading the closing string at Glen Aulin (PackScreen draws
## it), the morning after Megatron: five mules at the hitch rail with their
## sawbuck saddles on, and the whole camp in a pile, every piece weighed on
## the scale. A load hangs on each side of each mule; as the packers say,
## every one has to ride even or it rolls by noon: each side within
## [constant EVEN] pounds of the other, and no mule over [constant MAX_MULE].
## The pile always has an answer (it's dealt from one).

const MULES := 5
## Pounds a side may be off from the other.
const EVEN := 4
## Pounds a mule carries all day, both sides.
const MAX_MULE := 150
## Pieces of the camp: [name, light, heavy] in pounds; dealt by weight.
const CARGO := [
	["Megatron's ash (coffee can)", 3, 5],
	["Pie tins, a stack", 4, 7],
	["Lanterns (box)", 8, 14],
	["Sign-out log & office box", 9, 15],
	["Stove pipe", 10, 16],
	["Wool blankets", 14, 22],
	["Linen bag", 16, 24],
	["Empty propane bottle", 18, 26],
	["Kitchen box", 22, 32],
	["Dutch ovens", 24, 34],
	["Crew duffel", 26, 36],
	["Cots, tied", 30, 40],
	["Tent canvas, rolled", 34, 46],
	["Cast-iron griddle", 36, 50],
]

## Every piece: {"name", "lb", "at"} where "at" is the side it hangs on
## (mule * 2 + side, side 0 left and 1 right) or -1 in the pile.
var pieces: Array[Dictionary] = []
## The side the cursor's at (0 .. MULES * 2 - 1), and the piece you're
## holding (an index into pieces, or -1).
var cursor := 0
var held := -1
var _rng := RandomNumberGenerator.new()


func _init(seed := 1) -> void:
	_rng.seed = seed
	_deal()
	held = first_in_pile()


## Deals the pile from a loaded string: each mule's sides about even, cut
## into a piece or two each, then all of it unloaded onto the pile.
func _deal() -> void:
	pieces.clear()
	for m in MULES:
		var side := _rng.randi_range(48, 68)
		for s in 2:
			var total := side + (_rng.randi_range(-2, 2) if s == 1 else 0)
			var parts := 1 if total < 40 or _rng.randf() < 0.3 else 2
			var lbs := [total]
			if parts == 2:
				var a := _rng.randi_range(maxi(4, total / 4), total * 3 / 5)
				lbs = [a, total - a]
			for lb: int in lbs:
				var piece := _piece(lb)
				# where it was dealt from: one answer (for the test's bot)
				piece["home"] = m * 2 + s
				pieces.append(piece)
	# shuffled into a heap
	for i in range(pieces.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t := pieces[i]
		pieces[i] = pieces[j]
		pieces[j] = t


## A piece weighing [param lb], named for its weight.
func _piece(lb: int) -> Dictionary:
	var best: Array = CARGO[0]
	var best_d := 1 << 20
	for c: Array in CARGO:
		var d := 0 if lb >= int(c[1]) and lb <= int(c[2]) else mini(absi(lb - int(c[1])), absi(lb - int(c[2])))
		d = d * 4 + _rng.randi_range(0, 3)
		if d < best_d:
			best = c
			best_d = d
	return {"name": best[0], "lb": lb, "at": -1}


func first_in_pile() -> int:
	for i in pieces.size():
		if int(pieces[i].at) == -1:
			return i
	return -1


func pile() -> Array[int]:
	var out: Array[int] = []
	for i in pieces.size():
		if int(pieces[i].at) == -1:
			out.append(i)
	return out


## Pounds on side [param at] (mule * 2 + side).
func weight(at: int) -> int:
	var lb := 0
	for p: Dictionary in pieces:
		if int(p.at) == at:
			lb += int(p.lb)
	return lb


## The pieces hanging on side [param at], in the order they went on.
func on_side(at: int) -> Array[int]:
	var out: Array[int] = []
	for i in pieces.size():
		if int(pieces[i].at) == at:
			out.append(i)
	return out


## How mule [param m] rides: "" when even and within its weight, else what's
## wrong ("empty", "heavy", "left" or "right": the side it leans to).
func trouble(m: int) -> String:
	var left := weight(m * 2)
	var right := weight(m * 2 + 1)
	if left == 0 or right == 0:
		return "empty"
	if left + right > MAX_MULE:
		return "heavy"
	if absi(left - right) > EVEN:
		return "left" if left > right else "right"
	return ""


func is_done() -> bool:
	if not pile().is_empty() or held >= 0:
		return false
	for m in MULES:
		if trouble(m) != "":
			return false
	return true


func move(dir: int) -> void:
	cursor = clampi(cursor + dir, 0, MULES * 2 - 1)


## Picks another piece from the pile to hold (Up/Down).
func cycle(dir: int) -> void:
	var heap := pile()
	if heap.is_empty():
		return
	var i := heap.find(held)
	held = heap[posmod(i + dir, heap.size())] if i >= 0 else heap[0]


## Hangs the piece you're holding on the side under the cursor; with
## nothing in hand, lifts the last piece off that side instead.
func press() -> void:
	if held >= 0:
		pieces[held].at = cursor
		held = first_in_pile()
		return
	var hung := on_side(cursor)
	if hung.is_empty():
		return
	held = hung[-1]
	pieces[held].at = -1


## For the test's bot: the side the held piece was dealt from (one way to
## load the string even).
func home_side() -> int:
	return int(pieces[held].home) if held >= 0 else -1
