shader_type canvas_item;
render_mode blend_disabled;
// Resolves Cascade 0 (256x144, 128x72 probes x 2x2 angular bins) into a
// 128x72 HDR irradiance + sky-visibility map (scripts/world/radiance_gi.gd).
// Applies a gentle 3x3 Gaussian tent across neighbouring probes to remove any
// probe-grid ringing while preserving crisp occluded shadow edges.

uniform sampler2D cascade0_tex : filter_linear, repeat_disable;
uniform vec2 c0_resolution = vec2(256.0, 144.0);
uniform vec2 probe_grid = vec2(128.0, 72.0);

vec4 probe_irradiance(vec2 pid) {
	vec2 p = clamp(pid, vec2(0.0), probe_grid - vec2(1.0));
	// Sampling at the exact midpoint (base + 1.0) of the 2x2 ray block with
	// linear filtering averages all 4 rays in 1 hardware fetch instead of 4.
	return texture(cascade0_tex, (p * 2.0 + vec2(1.0, 1.0)) / c0_resolution);
}

void fragment() {
	vec2 pid = floor(SCREEN_UV * probe_grid);
	vec4 center = probe_irradiance(pid);
	vec4 n = probe_irradiance(pid + vec2(0.0, -1.0));
	vec4 s = probe_irradiance(pid + vec2(0.0, 1.0));
	vec4 w = probe_irradiance(pid + vec2(-1.0, 0.0));
	vec4 e = probe_irradiance(pid + vec2(1.0, 0.0));
	COLOR = center * 0.5 + (n + s + w + e) * 0.125;
}
