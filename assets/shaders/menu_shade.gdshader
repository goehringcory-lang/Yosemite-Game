shader_type canvas_item;
// The soft shade the title's menu sits on, so its words read over the
// painting without a box: clear at the rect's left and top edges, rising
// over [code]reach[/code] (in UI pixels) to [code]tint.a[/code]. Stepped
// per whole UI pixel, so it lies on the same grid as the art.

uniform vec2 rect_size = vec2(160.0, 120.0);
uniform vec4 tint : source_color = vec4(0.102, 0.071, 0.125, 0.55);
uniform vec2 reach = vec2(70.0, 12.0);

void fragment() {
	vec2 px = floor(UV * rect_size) + 0.5;
	float across = smoothstep(0.0, 1.0, clamp(px.x / reach.x, 0.0, 1.0));
	float down = smoothstep(0.0, 1.0, clamp(px.y / reach.y, 0.0, 1.0));
	COLOR = vec4(tint.rgb, tint.a * across * down);
}
