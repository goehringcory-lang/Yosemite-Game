extends SceneTree
## Writes where the hands and feet of someone on a bike go, for rider.py:
##   POSES_OUT=/tmp/bikes/poses.json godot --headless --path . -s res://tools/blender/bikes/poses.gd
##
## Everything comes from BikePainter's bike and BikeRider's seat, so the rider
## baked in Blender holds the grips and pedals that are painted. Places are in
## the rider's own frame (BikeRider), in pixels: a "row" down it, how far
## "ahead" of the body's middle, and "across" it to their left.


func _init() -> void:
	var out := {"legs": [], "tops": []}
	for way in BikePainter.HEADINGS:
		for kind: String in out:
			var line := []
			for pose: Array in (BikeRider.LEGS if kind == "legs" else BikeRider.TOPS):
				line.append(place(way, pose[0], pose[1]))
			out[kind].append(line)
	var file := FileAccess.open(OS.get_environment("POSES_OUT"), FileAccess.WRITE)
	file.store_string(JSON.stringify(out, " "))
	file.close()
	print("%d headings, %d poses of the legs and %d of the top" % [BikePainter.HEADINGS.size(), BikeRider.LEGS.size(), BikeRider.TOPS.size()])
	quit()


## One picture: the way it faces (FigurePainter32.Facing), and their right and
## left hands and the balls of their feet.
static func place(way: Vector2i, pose: String, step: int) -> Dictionary:
	var stopped := pose.begins_with("stop")
	var corner := BikeRider.seat(way, stopped, pose == "push", step)
	var half := BikePainter.PEDAL_STEPS / 2
	var out := {"pose": pose, "step": step, "facing": BikeRider.facing(way), "tilt": 0.0}
	if way.x == 0:
		var bike := BikePainter.new()
		bike._aim(way)
		out.tilt = BikePainter.DEPTH * way.y
		# the picture's left is their right heading toward us
		var hands := []
		var feet := []
		for side in 2:
			var x := -1.0 if side == 0 else 1.0
			hands.append([_across(way, BikePainter.CX + x * 10.3 - corner.x), bike.bars_end_on() - corner.y - 0.5, BikePainter.SEAT.x - BikePainter.GRIP.x])
			var turn := step + (0 if side == 0 else half)
			feet.append([_across(way, BikePainter.CX + x * 4.8 - corner.x), roundf(bike.pedal_end_on(side, step)) - corner.y - 0.5,
				BikePainter.SEAT.x - BikePainter.pedal(turn).x, float(turn)])
			if stopped and side == 0:
				feet[0] = [_across(way, BikePainter.CX - 7.4 - corner.x), BikePainter.GROUND + 1.0 - corner.y - 0.5, 1.6, -1.0]
		if way.y < 0:
			hands.reverse()
			feet.reverse()
		out["hands"] = hands
		out["feet"] = feet
		return out
	# side on, everything is worked out heading left
	var left := Vector2i(-1, way.y)
	var from := Vector2(corner.x if way.x < 0 else BikePainter.W - BikeRider.FW - corner.x, corner.y)
	var spot := func(p: Vector2, across: float) -> Array:
		var at := BikePainter.lay_on(left, p)
		return [across, roundf(at.y) - from.y - 0.5, BikeRider.MIDDLE - (at.x - from.x - 0.5)]
	var near: Array = spot.call(BikePainter.pedal(step), 4.8) + [float(step)]
	var far: Array = spot.call(BikePainter.pedal(step + half), 4.8) + [float(step + half)]
	if stopped:
		near = spot.call(Vector2(4.0, 1.0), 6.0) + [-1.0]
	var hold: Array = spot.call(BikePainter.GRIP, 9.4)
	var reach: Array = spot.call(BikePainter.GRIP + Vector2(-0.8, -1.0), 9.4)
	# their left side is the near one heading left
	out["hands"] = [reach, hold] if way.x < 0 else [hold, reach]
	out["feet"] = [far, near] if way.x < 0 else [near, far]
	for pair: String in ["hands", "feet"]:
		out[pair][0][0] *= -1.0
	return out


## Pixels to their left of the body's middle, from a column of the frame.
static func _across(way: Vector2i, column: float) -> float:
	return (column - BikeRider.FW / 2.0) * (1.0 if way.y > 0 else -1.0)
