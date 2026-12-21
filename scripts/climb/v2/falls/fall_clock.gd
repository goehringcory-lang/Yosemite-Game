class_name FallClock
extends RefCounted
## When things happen in a fall that is being shown. The rules settle a fall
## in an instant; the drawn body (ClimberMotion), the camera and sounds
## (LookCamera.fall_catch_delay, LookSound) and the overlay (FallsOverlay) all
## play it back on this one clock, so the rope, the thump, the partner's shout
## and the reason come together. Pure numbers, no state.
##
## A fall is a peel (a hand or a foot goes while you still half hold on: long
## enough to see which), then the drop, slowed for a beat by every piece that
## rips, then the catch.

## Seconds of the peel for a short slip and for a big fall.
const PEEL_SHORT := 0.3
const PEEL_LONG := 0.55
## Metres of drop where the peel starts to stretch, and where it is longest.
const PEEL_FROM_M := 0.5
const PEEL_FULL_M := 5.0
const FREE_MIN := 0.22
const FREE_MAX := 1.1
## A piece that rips takes this share of your speed with it before it goes.
const POP_KEEPS := 0.3
const STEPS := 160


## Seconds from coming off to leaving the rock.
static func peel(drop_m: float) -> float:
	return lerpf(PEEL_SHORT, PEEL_LONG, smoothstep(PEEL_FROM_M, PEEL_FULL_M, drop_m))


## Seconds in the air (a little quicker than real gravity).
static func air(drop_m: float) -> float:
	return clampf(sqrt(2.0 * maxf(drop_m, 0.2) / 9.8) / 0.85, FREE_MIN, FREE_MAX)


## Seconds from coming off until the rope catches.
static func catch_time(drop_m: float) -> float:
	return peel(drop_m) + air(drop_m)


## How far you have dropped (0..1) at each of STEPS + 1 even moments of the
## time in the air: gravity, checked at each share in [param pops] (rising).
static func curve(pops: Array) -> PackedFloat32Array:
	var at := PackedFloat32Array([0.0])
	var y := 0.0
	var v := 0.0
	var next := 0
	while y < 1.0 and at.size() < 4000:
		v += 0.01
		y += v * 0.01
		if next < pops.size() and y >= float(pops[next]):
			y = float(pops[next])
			v *= POP_KEEPS
			next += 1
		at.append(minf(y, 1.0))
	var out := PackedFloat32Array()
	for i in STEPS + 1:
		var f := float(i) / STEPS * (at.size() - 1)
		var k := mini(int(f), at.size() - 2)
		out.append(lerpf(at[k], at[k + 1], f - k))
	return out


## The drop so far (0..1) at [param u] (0..1) of the time in the air.
static func dropped(line: PackedFloat32Array, u: float) -> float:
	var f := clampf(u, 0.0, 1.0) * STEPS
	var k := mini(int(f), STEPS - 1)
	return lerpf(line[k], line[k + 1], f - k)


## Seconds after coming off that each of [param fall]'s pieces goes, in the
## order of fall.popped.
static func pop_times(fall: V2Fall) -> Array[float]:
	var out: Array[float] = []
	if fall == null or fall.pop_shares.is_empty():
		return out
	var line := curve(fall.pop_shares)
	for share: float in fall.pop_shares:
		var i := 0
		while i < STEPS and line[i] < share - 0.0001:
			i += 1
		out.append(peel(fall.drop_m) + air(fall.drop_m) * float(i) / STEPS)
	return out
