class_name RouteWall
extends WallSource
## Thread 2 (wall and routes): every route's pitches as v2 walls. Each route's
## plan is in data/climb/v2/routes/<id>.json (WallPlan); WallBuilder turns a
## pitch plan into the V2Wall the other systems climb on. A route with no
## file gets an automatic plan from its old ClimbProfiles spec. The frozen
## test fixture route ("v2_fixture") still gets the fixture pitch.
##
## The wall is the same every time for a route and pitch: the session seed
## isn't used, so routes can be learned and mentors can describe them.
## WallCheck proves every pitch has a climbable, protectable line.

const FIXTURE := WallSourceStub.FIXTURE
const FIXTURE_ROUTE := WallSourceStub.FIXTURE_ROUTE


## A pitch built ahead of time (LookAhead, on its thread), for the climb to
## take when it gets there.
var _prebuilt: V2Wall
var _lock := Mutex.new()


## Builds pitch [param pitch] now and keeps it for [method build_pitch]. Safe
## to call from a thread; nothing may change the wall it returns.
func prebuild(route: RouteData, pitch: int) -> V2Wall:
	var w := build_pitch(route, pitch, 0)
	_lock.lock()
	_prebuilt = w
	_lock.unlock()
	return w
func attach(p_session: ClimbSession) -> void:
	super(p_session)
	var bus := session.bus
	bus.move_committed.connect(func(m: V2Move) -> void:
		if session:
			RockFeel.grabbed(session, m))
	bus.rested.connect(func(_kind: StringName) -> void:
		if session and session.phase == &"climb":
			RockFeel.rested(session))
	bus.fall_caught.connect(func(_f: V2Fall) -> void:
		if session:
			var last: Dictionary = session.note(&"falls").get("last_fall", {})
			RockFeel.fell(session, str(last.get("cause", "")), str(last.get("from_hold", ""))))


func pitch_started() -> void:
	session.note(id()).clear()


func make_overlay() -> Node:
	var o := RockOverlay.new()
	o.session = session
	return o


func pitch_count(route: RouteData) -> int:
	if route == null or route.id == FIXTURE_ROUTE:
		return super(route)
	var plan := WallPlan.for_route(route)
	return maxi(1, (plan.get("pitches", []) as Array).size())


func build_pitch(route: RouteData, pitch: int, _seed: int) -> V2Wall:
	if route == null or route.id == FIXTURE_ROUTE:
		var f := V2Wall.from_dict(V2Data.load_json(FIXTURE))
		f.route_id = FIXTURE_ROUTE
		f.pitch = pitch
		return f
	_lock.lock()
	var ready := _prebuilt
	if ready and ready.route_id == route.id and ready.pitch == pitch:
		# Handed out once: a wall keeps its own bolts' clips.
		_prebuilt = null
	else:
		ready = null
	_lock.unlock()
	return ready if ready else build(route, pitch)


## The wall for pitch [param pitch] of [param route], without a session.
static func build(route: RouteData, pitch: int) -> V2Wall:
	var plan := WallPlan.pitch(route, pitch)
	if plan.is_empty():
		return WallSourceStub.ladder(route, pitch)
	var w := WallBuilder.build(plan, route.id, pitch)
	if not w.info.has("grade"):
		w.info["grade"] = route.grade
	return w
