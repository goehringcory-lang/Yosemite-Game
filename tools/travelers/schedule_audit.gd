extends Node
## Checks every traveler's schedule against the clock: for each plan, season,
## wet/dry day and rotation day, how late each stop is reached compared with
## the time its plan says to set off for the next one, and whether the last
## stop is reached before they go in for the night. Prints only the trouble
## (late by more than LATE_MINUTES, in after home_at, or more than MAX_WALK
## minutes on one leg), then a summary. Run after measure_walks:
## godot --headless --path . res://tools/travelers/schedule_audit.tscn

const LATE_MINUTES := 15.0
const MAX_WALK := 150.0


func _ready() -> void:
	# summer 12 is after every camp has opened; fall 20 after they close
	var trouble := {}
	var days := 0
	var plans := Travelers.plans()
	var ids: Array = plans.keys()
	ids.sort()
	for id: String in ids:
		var plan: Dictionary = plans[id]
		for n in Travelers.stop_lists(plan).size():
			for season in [GameClock.Season.SPRING, GameClock.Season.SUMMER, GameClock.Season.FALL]:
				for wet in [false, true]:
					for date in [1, 12, 20]:
						if not Travelers.travels_on(plan, season, wet, date):
							continue
						days += 1
						var day := Travelers.day_of(id, season, wet, date, n)
						var stops: Array = Travelers.stops_on(plan, n)
						var home_at := float(Travelers._clock(plan.home_at))
						for segment: Dictionary in day:
							if segment.kind == "walk" and segment.to - segment.from > MAX_WALK:
								_note(trouble, id, "leg %s -> %s in %s takes %d min" % [segment.a, segment.b, segment.region, segment.to - segment.from])
							if segment.kind != "stop" or segment.get("rest", false):
								continue
							var i: int = segment.stop
							if i + 1 < stops.size():
								var next_off := float(Travelers._clock(stops[i + 1].at))
								if segment.from > next_off + LATE_MINUTES:
									_note(trouble, id, "reaches stop %d at %s, %d min after the %s it should set off from there on (season %d%s day %d)" % [i, _t(segment.from), segment.from - next_off, _t(next_off), season, " wet" if wet else "", n + 1])
							else:
								if segment.from > home_at:
									_note(trouble, id, "last stop reached at %s, after going in at %s (season %d%s day %d)" % [_t(segment.from), _t(home_at), season, " wet" if wet else "", n + 1])
	print("AUDIT %d plan-days checked, %d plans with trouble" % [days, trouble.size()])
	var keys: Array = trouble.keys()
	keys.sort()
	for id: String in keys:
		print("AUDIT %s" % id)
		for line: String in trouble[id].slice(0, 6):
			print("AUDIT   %s" % line)
		if trouble[id].size() > 6:
			print("AUDIT   ... and %d more" % (trouble[id].size() - 6))
	get_tree().quit()


func _note(trouble: Dictionary, id: String, text: String) -> void:
	var list: Array = trouble.get_or_add(id, [])
	if not text in list:
		list.append(text)


static func _t(minutes: float) -> String:
	return "%d:%02d" % [int(minutes) / 60, int(minutes) % 60]
