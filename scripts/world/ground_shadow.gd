class_name GroundShadow
extends RefCounted
## The soft two-tier oval under a person's feet, as under everyone in Stardew
## Valley, so people stand grounded instead of floating. Drawn in whole 2x2 art
## pixels in a cool deep shadow tone matching SunShadows.

const OUTER := Color(0.06, 0.06, 0.13, 0.2)
const CORE := Color(0.05, 0.05, 0.11, 0.22)


static func draw_under(ci: CanvasItem, at := Vector2.ZERO) -> void:
	# Soft outer penumbra
	ci.draw_rect(Rect2(at + Vector2(-8, -4), Vector2(16, 2)), OUTER)
	ci.draw_rect(Rect2(at + Vector2(-10, -2), Vector2(20, 4)), OUTER)
	ci.draw_rect(Rect2(at + Vector2(-8, 2), Vector2(16, 2)), OUTER)
	# Deeper contact shadow directly under the boots
	ci.draw_rect(Rect2(at + Vector2(-6, -2), Vector2(12, 4)), CORE)


## The same soft two-tier shadow sized to an animal [param w] wide, centred
## on [param center] (its lowest row just under the feet): an oval of whole
## pixels, deeper under the body (Wanderer.draw_shadow, the pack string).
static func oval(ci: CanvasItem, center: Vector2, w: float, strength := 1.0) -> void:
	var rows := 3 if w < 18.0 else 4
	var half := rows / 2.0
	for r in rows:
		var t := (r + 0.5 - half) / half
		var hw := roundf(w / 2.0 * sqrt(maxf(1.0 - t * t * 0.85, 0.0)))
		var y := center.y - rows + 2 + r
		ci.draw_rect(Rect2(Vector2(center.x - hw, y).round(), Vector2(hw * 2.0, 1)), Color(OUTER, OUTER.a * 0.85 * strength))
		var core := roundf(hw * 0.62)
		if core >= 2.0:
			ci.draw_rect(Rect2(Vector2(center.x - core, y).round(), Vector2(core * 2.0, 1)), Color(CORE, CORE.a * 0.6 * strength))
