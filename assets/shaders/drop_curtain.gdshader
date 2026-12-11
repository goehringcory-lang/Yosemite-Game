shader_type canvas_item;
// The woods coming down over an overlook's drop (SeamBackdrop's curtains).
// Seen from inside the overlook's map the camera never looks past its edge
// and nothing here shows: the far view is all there is. Seen from beside it
// (the next map over), the camera looks past the map's edge, and the far
// painting would hang cut off along a ruled line with the woods above it;
// so the woods reach in over the drop [reach] pixels from each open edge
// (SeamBackdrop sets it every frame from how far the view overshoots that
// edge), dithered over the last [soft] pixels, and only over the far view
// itself (the marker colour of the drop's own picture [mask]), never over
// the rim and the land in front of it.

// The drop's own picture, where it lies (the curtain's pixels) and its size.
uniform sampler2D mask : filter_nearest, repeat_disable;
uniform vec2 mask_at;
uniform vec2 mask_size;
uniform vec3 marker : source_color = vec3(0.137, 0.337, 0.475);
// The overlook's map: x, y, width, height.
uniform vec4 map_rect;
// How far in the woods reach from the map's top, right, bottom and left
// edges (0 where nothing is seen past an edge, or the edge isn't open).
uniform vec4 reach = vec4(0.0);
uniform float soft = 48.0;
// Where another map lies over an edge instead (its ground blends over the
// overlap), the woods thin out across that many pixels toward the edge.
uniform vec4 thin = vec4(0.0);

varying vec2 local;

void vertex() {
	local = VERTEX;
}

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i.y * 4 + i.x]) + 0.5) / 16.0;
}

// the sun's lift on the canvas, taken off as the woods around it have it (unlit_woods.gdshader)
global uniform vec3 sun_light;

void fragment() {
	// on the art's two-pixel grain
	vec2 q = floor(local / 2.0) * 2.0 + 1.0;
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
	vec4 f = clamp((reach - e) / soft, 0.0, 1.0) * open;
	float show = max(max(f.x, f.y), max(f.z, f.w));
	vec4 t = mix(vec4(1.0), clamp(e / max(thin, vec4(1.0)), 0.0, 1.0), step(0.001, thin));
	show *= min(min(t.x, t.y), min(t.z, t.w));
	if (bayer4(floor(q / 2.0)) >= show) {
		discard;
	}
	COLOR.rgb /= (1.0 + sun_light);
}
