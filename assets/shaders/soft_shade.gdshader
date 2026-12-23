shader_type canvas_item;
// A soft patch of shade behind words on the open view (ArrivalTitle): deepest
// in the middle and gone well before the rectangle's edges, with no edge of its
// own to see, at the screen's own pixels.

void fragment() {
	vec2 out_from = abs(UV - 0.5) * 2.0;
	// a long, low cushion rather than a box: straight along the line of words,
	// rounded off at the ends
	float r = length(vec2(max(out_from.x - 0.35, 0.0) / 0.65, out_from.y));
	float fade = clamp(1.0 - r, 0.0, 1.0);
	COLOR.a *= fade * fade * (3.0 - 2.0 * fade);
}
