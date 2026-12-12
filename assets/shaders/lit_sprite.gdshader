shader_type canvas_item;
// A sprite shaded by real light through its normal map (see lit.gdshaderinc
// and scripts/world/lit_sprites.gd), which sways in the wind if it is a tree
// or a plant (see sway.gdshaderinc and scripts/world/wind.gd).

#include "res://assets/shaders/lit.gdshaderinc"
#include "res://assets/shaders/sway.gdshaderinc"

void vertex() {
	SWAY_VERTEX
	LIT_SUN_VERTEX
}

// Keep the painted colour for lamps. Sunlight on the silhouette is
// additive so even a dark outline can catch a narrow amber edge.
varying vec3 painted;

float exposed_edge(vec2 uv, float alpha) {
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThanEqual(uv, vec2(1.0)))) {
		return 1.0;
	}
	return 1.0 - alpha;
}

void fragment() {
	vec2 uv = sway_uv(UV, TEXTURE_PIXEL_SIZE, sway_foot, TIME);
	COLOR = texture(TEXTURE, uv) * sway_inside(uv) * sway_modulate;
	NORMAL_MAP = texture(normal_map, uv).rgb;
	lit_sun_gain = lit_sun(NORMAL_MAP);
	painted = COLOR.rgb;
	COLOR.rgb *= lit_sun_gain;
	if (sun_light.r > 0.0 && COLOR.a > 0.0) {
		// Weight the two neighbours independently so the edge turns
		// continuously with the sun. Sample in the swaying sprite's UVs.
		vec2 toward = sign(lit_sun_local) * TEXTURE_PIXEL_SIZE;
		vec2 along_x = uv + vec2(toward.x, 0.0);
		vec2 along_y = uv + vec2(0.0, toward.y);
		vec2 gap = vec2(exposed_edge(along_x, texture(TEXTURE, along_x).a),
		                exposed_edge(along_y, texture(TEXTURE, along_y).a));
		float rim = dot(gap, lit_sun_local * lit_sun_local) * relief;
		vec3 light = sun_light * sway_modulate.rgb / (1.0 + sun_light);
		COLOR.rgb += light * rim * (1.0 - clamp(painted, 0.0, 1.0)) * 0.68;
	}
}

void light() {
	LIGHT = lit_light(NORMAL, LIGHT_DIRECTION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, LIGHT_ENERGY, vec4(painted, COLOR.a));
}
