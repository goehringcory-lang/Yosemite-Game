shader_type canvas_item;
// The seam woods (SeamBackdrop) are plain pictures. On High the day's sun is
// laid over the whole canvas as a lift (SunLight multiplies the canvas
// modulate by 1 + the sun) and lit sprites divide it back out (lit.gdshaderinc),
// so a plain picture stands brighter than the lit trees beside it: a block of
// too-bright woods at the edge of a map in the morning. This divides the same
// lift out. On Low there is no lift (sun_light is zero) and nothing changes.
global uniform vec3 sun_light;

void fragment() {
	COLOR.rgb /= (1.0 + sun_light);
}
