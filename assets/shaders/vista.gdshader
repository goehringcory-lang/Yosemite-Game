shader_type canvas_item;
// The far view past an overlook's rim (Tunnel View, Glacier Point). The
// sprite is the drop: transparent over the land, the lit lip and the cliff's
// shadow drawn in, and everywhere else the marker color, where this shows a
// painting of the view instead. The painting hangs nearly still on the
// screen as you walk, the way something miles off does: it slides by only
// [parallax] of the camera's movement, measured from [anchor], the camera's
// top-left at the overlook, where the screen's top-left shows the painting's
// pixel [offset]. Its waterfalls shimmer, like the title painting's.
//
// The camera is measured in the overlook's own region's pixels (the sprite
// sits at its region's origin), so the painting hangs the same whether the
// region is the one the player is in or the neighbor laid beside it at a
// seam, and nothing jumps as they cross. Where two overlooks showing the same
// painting meet at a seam (Glacier Point and Union Point or Illilouette), Seam
// links them: each also gets the other's framing in its own pixels, and both
// slide from one framing to the other across [blend_width] either side of the
// seam line, so the sky is one picture over both maps.

uniform sampler2D painting : filter_nearest, repeat_disable;
// The game's screen in world pixels.
uniform vec2 screen_size = vec2(960.0, 540.0);
uniform vec2 anchor;
uniform vec2 offset;
uniform vec2 parallax = vec2(0.0, 0.2);
// How far the painting's near-white granite is pulled down (0 none, 1 full).
uniform float tame = 1.0;
// Where the painting shows (the view's haze, merced 235679).
uniform vec3 marker : source_color = vec3(0.137, 0.337, 0.475);
// Up to six falls in painting pixels: top xy, bottom xy; and the half width
// at the top and bottom.
uniform vec4 falls[6];
uniform vec2 fall_widths[6];
uniform int fall_count = 0;
// The neighbor overlook's framing, in this region's pixels, and the seam
// between them: its point and the way out of this map (see Seam.link_vistas).
uniform float linked = 0.0;
uniform vec2 other_anchor;
uniform vec2 other_offset;
uniform vec2 other_parallax;
uniform vec2 seam_point;
uniform vec2 seam_normal;
uniform float blend_width = 320.0;
// The box the drop's marker covers, in this region's pixels (set from
// data/park/vista_drops.json by SeamBackdrop.fit_vista; zero = unknown).
// The painting is held so it covers all of the drop on screen, never its
// last row or column smeared on (seen from beside an overlook, or from the
// next map over).
uniform vec2 drop_min = vec2(0.0);
uniform vec2 drop_max = vec2(0.0);

// How far down the painting its sky goes, in its pixels (OutdoorSky.attach;
// 0 leaves the sky as painted).
uniform float sky_rows = 0.0;

#include "res://assets/shaders/outdoor_sky.gdshaderinc"

varying vec2 world;
// Where this region's origin is in the world (the sprite stands on it).
varying vec2 origin;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	origin = MODEL_MATRIX[3].xy;
}

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	if (own.a > 0.5 && distance(own.rgb, marker) < 0.03) {
		vec2 screen = SCREEN_UV * screen_size;
		vec2 cam = world - screen - origin;
		vec2 size = vec2(textureSize(painting, 0));
		vec2 pan = offset + (cam - anchor) * parallax;
		if (linked > 0.5) {
			vec2 theirs = other_offset + (cam - other_anchor) * other_parallax;
			float d = dot(cam + screen_size * 0.5 - seam_point, seam_normal);
			pan = mix(pan, theirs, smoothstep(-blend_width, blend_width, d));
		}
		if (drop_max.x > drop_min.x) {
			// the part of the drop on screen, which the painting must cover:
			// its bottom and right ends no further than the painting's, its
			// top and left no nearer (those win: the sky over the rim)
			vec2 first = max(drop_min - cam, vec2(0.0));
			vec2 last = min(drop_max - cam, screen_size);
			pan = max(min(pan, size - last), -first);
		}
		vec2 p = clamp(screen + pan, vec2(0.5), size - 0.5);
		vec4 paint = texture(painting, p / size);
		vec3 col = paint.rgb;
		// The painted blue is the hour's sky; its clouds stay, and take the
		// day's tint like the land.
		float air = p.y < sky_rows ? smoothstep(0.1, 0.3, col.b - col.r) * step(col.g, col.b) : 0.0;
		// The paintings' sunlit granite is near white; the world's sun lifts
		// it again and it burns out. Pull the brightest rock down, cooler in
		// the shade side, so it keeps its form (the forest and sky are left;
		// white clouds are marked a hair under solid, tools/art32/views32.py).
		float lum = dot(col, vec3(0.299, 0.587, 0.114));
		float rock = smoothstep(0.62, 0.9, lum) * (1.0 - smoothstep(0.02, 0.12, col.g - max(col.r, col.b)));
		col = mix(col, col * vec3(0.66, 0.67, 0.74), rock * tame * step(0.998, paint.a));
		// the painting is drawn two screen pixels to its pixel
		vec2 q = floor(p / 2.0) * 2.0 + 1.0;
		for (int i = 0; i < fall_count; i++) {
			vec4 f = falls[i];
			float t = (q.y - f.y) / (f.w - f.y);
			float mid = mix(f.x, f.z, t);
			float half_w = mix(fall_widths[i].x, fall_widths[i].y, t);
			if (t < 0.0 || t > 1.0 || abs(q.x - mid) > half_w) {
				continue;
			}
			float stream = floor((q.x - mid) / 3.0);
			float phase = fract(TIME * 0.8 - q.y * 0.018 + hash(stream + float(i) * 7.0));
			if (phase < 0.18) {
				col = mix(col, vec3(0.961, 0.933, 0.878), 0.85);
			} else if (phase < 0.32) {
				col = mix(col, vec3(0.624, 0.847, 0.851), 0.6);
			}
		}
		// Its clouds (marked) are lit as the sky behind them is, or they read
		// as brown smudges against it; they dim with it towards night.
		if (paint.a < 0.998) {
			float day = clamp(dot(sky_mid, vec3(0.3, 0.59, 0.11)) * 1.6, 0.15, 1.0);
			col *= mix(vec3(1.0), sky_undo * day, 1.0 - air);
		}
		if (air > 0.0) {
			vec2 sp = floor(p / 2.0);
			float down = p.y / sky_rows;
			vec3 above = sky_lit(sp, down, SCREEN_UV.x);
			above = air > 0.9 ? sky_stars(above, sp, down) : above;
			col = mix(col, sky_overcast(above, sp) * sky_undo, air);
		}
		COLOR = vec4(col, 1.0);
	} else {
		COLOR = own;
	}
}
