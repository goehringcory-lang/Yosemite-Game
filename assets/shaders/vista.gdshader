shader_type canvas_item;
// The far view past an overlook's rim (Tunnel View, Glacier Point). The
// sprite is the drop: transparent over the land, the lit lip and the cliff's
// shadow drawn in, and everywhere else the marker color, where this shows a
// painting of the view instead. The painting hangs nearly still on the
// screen as you walk, the way something miles off does: it slides by only
// [parallax] of the camera's movement, measured from [anchor], the camera's
// top-left at the overlook, where the screen's top-left shows the painting's
// pixel [offset]. Its waterfalls come down, as hard as they run that day.
//
// There are miles of air between the rim and all that, so the land out there
// settles toward the colour of the sky along the horizon, the skyline most;
// and mist hangs over the drop next the rim, as thick as the marker's own
// alpha says (tools/art32/views32.py's MIST). Without them the far side of
// the Valley stood as crisp as the bush at your feet, and no nearer or
// further.
//
// A painting made from the park's real terrain (tools/vistas/overlooks.py) has
// its light kept apart from its colours ([sun_map]): the hour's sun and shade go
// on here, so the shadows swing round through the day and Half Dome holds the
// last of the light; snow lies as far down as it does that day; the falls are
// drawn over the wall behind them, which is all there is of some by fall; how much
// air is before each part is its alpha; and painted clouds drift over.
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
// How hard each runs today, 0 dry rock to 1 the roar of May (SeasonalFalls).
uniform float fall_flow[6];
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

// How much sun reaches each pixel of the painting at dawn, in the morning, in
// the afternoon and at dusk; the first shares its channel with how readily snow
// lies there (42 x dawn's step of five, plus 0 for never, 1 to 40, or 41 for a
// waterfall).
uniform sampler2D sun_map : filter_nearest, repeat_disable, hint_default_white;
uniform bool has_sun = false;
// The painted clouds (tools/vistas/clouds.py), a strip that runs all the way
// round with its foot at the level line: tone, which cloud, and whether.
uniform sampler2D cloud_strip : filter_nearest, repeat_enable, hint_default_black;

// How the sun shines now from those four sides (their sum is how strongly), and
// the colour of the shade beside it with, last, the height snow lies down to
// (OutdoorSky).
global uniform vec4 sky_suns;
global uniform vec4 sky_shade;

// Land with no sun on any of it: under cloud, and at first and last light.
const vec3 SUNLESS = vec3(0.70, 0.74, 0.82);
const vec3 SNOW = vec3(0.90, 0.94, 1.0);
const vec3 WHITE_WATER = vec3(0.97, 0.98, 1.0);

// How much of the land the air hides: along the skyline, and down at the
// foot of the painting (a painting from the terrain knows it pixel by pixel).
const float HAZE_FAR = 0.36;
const float HAZE_DEEP = 0.17;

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

// The painted clouds over [c], [at] pixels across the painting and up from its
// level line, as many as the day has, blown along by the wind.
vec3 clouds_over(vec3 c, vec2 at) {
	vec2 strip = vec2(textureSize(cloud_strip, 0));
	float row = strip.y - 1.0 - at.y;
	if (row < 0.0) {
		return c;
	}
	vec3 puff = texture(cloud_strip, (vec2(floor(at.x + floor(sky_drift.x * 0.5)), floor(row)) + 0.5) / strip).rgb;
	if (puff.b < 0.5 || puff.g > 0.12 + sky_look.y * 0.75) {
		return c;
	}
	vec3 tone = puff.r > 0.62 ? sky_cloud_tone(0) : (puff.r > 0.34 ? sky_cloud_tone(1) : sky_cloud_tone(2));
	// thinner low down, through all that air
	return mix(c, tone, 0.35 + 0.6 * smoothstep(0.0, 110.0, at.y));
}

// The painted land's light with [direct] of the sun on it, of the day's [strong].
vec3 sunlight(float direct, float strong) {
	return SUNLESS * (1.0 - strong) + sky_shade.rgb * (strong - direct) + direct;
}

// The falls over [c] at the painting's pixel [at], in the sun and shade [light];
// [wet] is true where the painting has one. Each column of a fall comes down on its
// own, in lumps; as the creek fails the columns go out one by one, the middle one
// last, and the spray about its foot thins.
vec3 falls_over(vec3 c, vec2 at, bool wet, vec3 light) {
	for (int i = 0; i < fall_count; i++) {
		vec4 f = falls[i];
		float flow = fall_flow[i];
		float tall = f.w - f.y;
		vec2 off = (at - vec2(f.z, f.w - tall * 0.03)) / (tall * vec2(0.2, 0.11));
		float spray = (1.0 - length(off)) * min(flow * 1.6, 1.0);
		if (wet && flow > 0.0 && at.y >= f.y - 3.0 && at.y <= f.w + 3.0) {
			float column = at.x - floor(mix(f.x, f.z, clamp((at.y - f.y) / tall, 0.0, 1.0)) + 0.5);
			float rope = column == 0.0 ? 0.0 : 0.25 + 0.6 * hash(column + float(i) * 31.0);
			if (flow > rope) {
				float lump = hash(floor((at.y - floor(TIME * (9.0 + rope * 6.0))) / 3.0) + column * 17.0 + float(i) * 5.0);
				vec3 water = WHITE_WATER * (lump < 0.22 ? vec3(0.74, 0.84, 0.93) : (lump < 0.5 ? vec3(0.88, 0.94, 0.98) : vec3(1.0)));
				c = mix(c, water * light, 0.75 + 0.25 * flow);
			}
		}
		if (spray > 0.0) {
			c = mix(c, WHITE_WATER * light, ceil(spray * 4.0) * 0.16);
		}
	}
	return c;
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
		// a hair under solid: sky, and the clouds painted in it
		bool in_sky = paint.a < 0.998 && paint.a > 0.96;
		float air = 0.0;
		if (has_sun) {
			air = in_sky ? 1.0 : 0.0;
			vec4 sun = texture(sun_map, p / size);
			float both = floor(sun.r * 255.0 + 0.5);
			float lies = mod(both, 42.0);
			sun.r = floor(both / 42.0) / 5.0;
			bool fall = lies > 40.5;
			// winter's granite, wet and grey between the snow (the viewers' sums,
			// vista_picture.gdshader); the forest keeps its green
			float bare = in_sky || fall ? 0.0 : 1.0 - smoothstep(0.0, 0.06, col.g - max(col.r, col.b));
			bare *= 1.0 - smoothstep(0.1, 0.5, sky_shade.a);
			col = mix(col, vec3(dot(col, vec3(0.3, 0.55, 0.15))) * vec3(0.98, 1.0, 1.06), 0.4 * bare) * (1.0 - 0.07 * bare);
			if (!fall && lies > 0.5 && (lies - 1.0) / 39.0 >= sky_shade.a) {
				col = SNOW * mix(0.86, 1.0, dot(col, vec3(0.6)));
			}
			float strong = dot(sky_suns, vec4(1.0));
			float direct = dot(sun, sky_suns);
			col *= sunlight(direct, strong);
			if (!in_sky) {
				// (falling water catches the light even in the shade)
				col = falls_over(col, floor(p), fall, sunlight(max(direct, strong * 0.85), strong));
			}
		} else {
			// The painted blue is the hour's sky; its clouds stay, and take the
			// day's tint like the land.
			air = p.y < sky_rows ? smoothstep(0.1, 0.3, col.b - col.r) * step(col.g, col.b) : 0.0;
			// The paintings' sunlit granite is near white; the world's sun lifts
			// it again and it burns out. Pull the brightest rock down, cooler in
			// the shade side, so it keeps its form (the forest and sky are left;
			// white clouds are marked a hair under solid, tools/art32/views32.py).
			float lum = dot(col, vec3(0.299, 0.587, 0.114));
			float rock = smoothstep(0.62, 0.9, lum) * (1.0 - smoothstep(0.02, 0.12, col.g - max(col.r, col.b)));
			col = mix(col, col * vec3(0.66, 0.67, 0.74), rock * tame * step(0.998, paint.a));
		}
		// the painting is drawn two screen pixels to its pixel
		vec2 q = floor(p / 2.0) * 2.0 + 1.0;
		for (int i = 0; i < fall_count && !has_sun; i++) {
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
		// the air (see above); a drop with no sky in its painting (the gorge
		// under O'Shaughnessy Dam) is only as deep as the dam is tall
		bool open_air = sky_rows > 0.0;
		vec3 air_colour = sky_overcast(mix(sky_mid, sky_low, 0.7), floor(p / 2.0)) * sky_undo;
		float down_land = clamp((p.y - sky_rows) / max(size.y - sky_rows, 1.0), 0.0, 1.0);
		float haze = open_air ? mix(HAZE_FAR, HAZE_DEEP, floor(sqrt(down_land) * 12.0) / 12.0) : 0.0;
		if (has_sun) {
			haze = 0.04 + 0.96 * clamp((240.0 / 255.0 - paint.a) * 255.0 / 160.0, 0.0, 1.0);
		}
		float mist = clamp((1.0 - own.a) * 2.0, 0.0, 1.0) * (open_air ? 1.0 : 0.55);
		col = mix(col, air_colour, 1.0 - (1.0 - haze) * (1.0 - mist));
		// Its clouds (marked) are lit as the sky behind them is, or they read
		// as brown smudges against it; they dim with it towards night.
		if (in_sky) {
			float day = clamp(dot(sky_mid, vec3(0.3, 0.59, 0.11)) * 1.6, 0.15, 1.0);
			col *= mix(vec3(1.0), sky_undo * day, 1.0 - air);
		}
		if (air > 0.0) {
			vec2 sp = floor(p / 2.0);
			float down = p.y / sky_rows;
			vec3 above = sky_lit(down, SCREEN_UV.x);
			above = air > 0.9 ? sky_stars(above, sp, down) : above;
			if (has_sun) {
				above = clouds_over(above, vec2(p.x, sky_rows - p.y));
			}
			col = mix(col, sky_overcast(above, sp) * sky_undo, air);
		}
		COLOR = vec4(col, 1.0);
	} else {
		COLOR = own;
	}
}
