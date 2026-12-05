shader_type canvas_item;
// Far scenery hung above a map (Tuolumne's High Sierra skyline): the day's
// sun and lamps light the scene in front of it, not mountains miles away,
// so no Light2D adds to it. The DayNight tint still darkens it at night
// (CanvasModulate is not a light; `render_mode unshaded` would drop it too).

// SunLight stands in for the sun's add by lifting the canvas modulate by
// 1 + the sun (see lit.gdshaderinc); the mountains never took that add, so
// the lift comes back out here.
global uniform vec3 sun_light;

// Where the next area's map lies over the part of the painting hung past
// this map's edge while a seam between them is open (see Seam.open): the
// painting is not drawn over that map's ground, thinning out over [hide_soft]
// pixels in from the rect's edges. x, y, end x, end y in the sprite's pixels;
// none while hide_soft is 0.
uniform vec4 hide = vec4(0.0);
uniform float hide_soft = 0.0;

// The far mountains hang back as you walk: the painting slides along with
// the view by [lag] of the camera's movement across (a sliver: they are
// miles off), measured from [anchor], the spot (in the sprite's pixels)
// where the camera's middle shows the painting where it hangs. With the
// anchor at the map's middle and the painting as wide as the map, the
// view never reaches past its ends. 0 hangs it still (Mount Hoffmann, whose
// reflection in May Lake must stay under it). In half pixels, so it moves
// on the screen's own grid.
uniform float lag = 0.0;
uniform float anchor = 0.0;
// The game's screen in art pixels.
uniform vec2 screen_size = vec2(960.0, 540.0);

varying vec2 local;
varying vec4 tint;

void vertex() {
	local = VERTEX;
	tint = COLOR;
}

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i.y * 4 + i.x]) + 0.5) / 16.0;
}

void fragment() {
	if (hide_soft > 0.0) {
		vec2 q = floor(UV / TEXTURE_PIXEL_SIZE / 2.0) * 2.0 + 1.0;
		vec4 e = vec4(q.x - hide.x, q.y - hide.y, hide.z - q.x, hide.w - q.y);
		float inside = min(min(e.x, e.y), min(e.z, e.w));
		if (inside > 0.0 && bayer4(floor(q / 2.0)) < clamp(inside / hide_soft, 0.0, 1.0)) {
			discard;
		}
	}
	if (lag > 0.0) {
		float cam = local.x - (SCREEN_UV.x - 0.5) * screen_size.x;
		float shift = round((cam - anchor) * lag * 2.0) / 2.0;
		vec2 uv = UV - vec2(shift * TEXTURE_PIXEL_SIZE.x, 0.0);
		if (uv.x < 0.0 || uv.x > 1.0) {
			discard;
		}
		COLOR = texture(TEXTURE, uv) * tint;
	}
	COLOR.rgb /= 1.0 + sun_light;
}

void light() {
	LIGHT = vec4(0.0);
}
