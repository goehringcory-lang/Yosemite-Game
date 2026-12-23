shader_type canvas_item;
// The woods coming down over an overlook's drop (SeamBackdrop's curtains).
// Seen from inside the overlook's map the camera never looks past its edge
// and nothing here shows: the far view is all there is. Seen from beside it
// (the next map over), the camera looks past the map's edge, and the far
// painting would hang cut off along a ruled line with the woods above it;
// so the woods reach in over the drop [reach] pixels from each open edge
// (SeamBackdrop sets it every frame from how far the view overshoots that
// edge), ending ragged as leaves over the last [soft] pixels, and only over
// the far view itself (the marker colour of the drop's own picture [mask]), never over
// the rim and the land in front of it.

// The drop's own picture, where it lies (the curtain's pixels) and its size.
uniform sampler2D mask : filter_nearest, repeat_disable;
uniform vec2 mask_at;
uniform vec2 mask_size;
uniform vec3 marker : source_color = vec3(0.137, 0.337, 0.475);
// The overlook's map: x, y, width, height.
uniform vec4 map_rect;
// How far in the woods reach from the map's top, right, bottom and left
// edges (0 where nothing is seen past an edge, or the edge isn't open), and
// the stretch of each that faces the woods (from and to along it): beside
// that, where another map lies against the edge, they fall away round its end.
uniform vec4 reach = vec4(0.0);
uniform vec2 open_from_to[4];
// How far round the ends of those stretches they reach (no further than the
// view sees past the end: with none of the stretch in sight, not at all).
uniform vec4 round_end = vec4(0.0);
uniform float soft = 48.0;
// The other maps (left, top, right, bottom). Where one lies over this map's
// edge (its ground blends over the overlap), the woods thin out across the
// overlap toward the edge.
uniform int other_count = 0;
uniform vec4 other[8];

varying vec2 local;

void vertex() {
	local = VERTEX;
}

float hash21(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float vnoise(vec2 p) {
	p += 0.0005; // off the cells' edges (see vnoise in seasonal_ground)
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
			mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 0..1, in sprays of leaves: solid clumps with torn edges, not scattered dots
float leaves(vec2 p) {
	float n = 0.62 * vnoise(p / 9.0) + 0.38 * vnoise(p / 3.2 + 17.0);
	return clamp((n - 0.5) * 1.7 + 0.5, 0.01, 0.99);
}

// the sun's lift on the canvas, taken off as the woods around it have it (unlit_woods.gdshader)
global uniform vec3 sun_light;

void fragment() {
	vec2 q = floor(local) + 0.5;
	vec4 e = vec4(q.y - map_rect.y, map_rect.x + map_rect.z - q.x, map_rect.y + map_rect.w - q.y, q.x - map_rect.x);
	vec4 open = step(0.001, reach);
	bool inside = all(greaterThan(e, vec4(0.0)));
	if (inside) {
		vec2 uv = (q - mask_at) / mask_size;
		vec4 m = texture(mask, uv);
		if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0))) || m.a < 0.5 || distance(m.rgb, marker) > 0.03) {
			discard;
		}
	} else if (dot(open, step(e, vec4(0.0))) < 0.5) {
		// past an edge nothing is seen beyond
		discard;
	}
	// how far from the stretch of each edge that faces the woods
	vec4 along = vec4(q.x, q.y, q.x, q.y);
	vec4 beside = max(max(vec4(open_from_to[0].x, open_from_to[1].x, open_from_to[2].x, open_from_to[3].x) - along,
			along - vec4(open_from_to[0].y, open_from_to[1].y, open_from_to[2].y, open_from_to[3].y)), vec4(0.0));
	beside *= reach / max(round_end, vec4(1.0));
	vec4 off = sqrt(max(e, vec4(0.0)) * max(e, vec4(0.0)) + beside * beside);
	vec4 f = clamp((reach - off) / soft, 0.0, 1.0) * open;
	float show = max(max(f.x, f.y), max(f.z, f.w));
	for (int i = 0; i < other_count; i++) {
		vec4 o = other[i];
		if (q.x < o.x || q.y < o.y || q.x >= o.z || q.y >= o.w) {
			continue;
		}
		vec4 past = step(vec4(o.y, map_rect.x + map_rect.z + 1.0, map_rect.y + map_rect.w + 1.0, o.x), vec4(map_rect.y - 1.0, o.z, o.w, map_rect.x - 1.0));
		vec4 overlap = vec4(o.w - map_rect.y, map_rect.x + map_rect.z - o.x, map_rect.y + map_rect.w - o.y, o.z - map_rect.x);
		// (one that only comes near the edge has treetops standing up over it)
		past *= step(1.0, overlap);
		vec4 t = mix(vec4(1.0), clamp(e / max(min(overlap, vec4(96.0)), vec4(1.0)), 0.0, 1.0), past);
		show *= min(min(t.x, t.y), min(t.z, t.w));
	}
	if (leaves(floor(local)) >= show) {
		discard;
	}
	COLOR.rgb /= (1.0 + sun_light);
}
