shader_type canvas_item;
// Lights a view painted from the real terrain (tools/vistas/bake.py) for the
// hour, the season and the weather. The bake holds the land in flat light,
// how much sun reaches each pixel at dawn, morning, afternoon and dusk, how
// open it is to the sky, how far away it is, how readily snow lies on it and
// where the water runs. Here the sun and sky colour it, the air blues the
// distance, cloud shadows cross it, the falls shimmer, and the sky above is
// painted with its clouds, sun, moon and stars. VistaPicture sets it up;
// tools/vistas/look.py is the same sums in Python, for previews.

uniform sampler2D albedo_tex : filter_nearest, repeat_disable;
uniform sampler2D light_tex : filter_nearest, repeat_disable;
uniform sampler2D terrain_tex : filter_nearest, repeat_disable;
uniform sampler2D water_tex : filter_nearest, repeat_disable;
uniform sampler2D cloud_tex : filter_nearest, repeat_enable;

// the camera: where the panorama's top left sits on the rect (in the rect's
// own pixels), and how many rect pixels a texel covers
uniform vec2 rect_size = vec2(480.0, 270.0);
uniform vec2 origin = vec2(0.0);
uniform float texel_px = 0.5;
uniform vec2 tex_size = vec2(1320.0, 387.0);
// the projection (tools/vistas/cast.py Proj)
uniform float az0 = 40.0;
uniform float hpx = 12.0;
uniform float vpx = 18.0;
uniform float top_deg = 15.0;
uniform float knee = -14.0;
uniform float squeeze = 0.5;
// the hour
uniform vec4 sun_w = vec4(0.0, 0.6, 0.6, 0.0);
uniform vec3 sun_col = vec3(1.04, 1.0, 0.92);
uniform vec3 amb_col = vec3(0.45, 0.53, 0.74);
uniform vec3 haze_col = vec3(0.72, 0.83, 0.95);
uniform vec3 sky_top = vec3(0.14, 0.38, 0.8);
uniform vec3 sky_mid = vec3(0.38, 0.62, 0.92);
uniform vec3 sky_low = vec3(0.76, 0.87, 0.96);
uniform float night = 0.0;
uniform float alpine = 0.0;
// 0 lets the ground at your feet take the sun (a summit), 1 keeps an
// overlook's near edge in shade, a dark frame round the distance
uniform float near_shade = 1.0;
uniform vec2 sun_at = vec2(180.0, 60.0);  // bearing, height
uniform vec2 moon_at = vec2(140.0, 35.0);
// the season and the weather
uniform float snow_line = 0.86;
uniform float snow_on_trees = 0.15;
uniform float ice_line = 2.0;  // lakes higher than this, on the snow's scale, are frozen
uniform float fall_need = 0.3;
uniform vec3 meadow_tint = vec3(1.0);
uniform float haze_km = 30.0;
uniform float cover = 0.45;
// a small view out of a window draws the clouds nearer (tools/vistas/windows.py)
uniform float cloud_scale = 1.0;
uniform float storm = 0.0;
uniform float photo = 0.0;  // 1 an old black and white print
uniform float still = 0.0;  // 1 freezes everything that moves (for stills)
// beside a climb: how far (m) the eye still is below the top, and how far the
// foot is (see row_seen)
uniform sampler2D reach_tex : filter_nearest, repeat_disable;
uniform float lower = 0.0;
uniform float climb_m = 1.0;
uniform float clock = 0.0;  // seconds, when still

const vec3 LUM = vec3(0.3, 0.55, 0.15);

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float bayer(ivec2 p) {
	return BAYER[(p.y & 3) * 4 + (p.x & 3)] / 16.0 - 0.47;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// one number for each cell of the sky, never the same run of stars twice
// (hash comes round again every 50 cells, which shows in a clear dark sky)
float scatter(ivec2 p) {
	uint h = uint(p.x) * 374761393u + uint(p.y) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 0xFFFFFFu) / 16777216.0;
}

float vnoise(vec2 p) {
	p += 0.0005; // off the cells' edges (see vnoise in seasonal_ground)
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float row_deg(float row) {
	float knee_row = (top_deg - knee) * vpx;
	return row <= knee_row ? top_deg - row / vpx : knee - (row - knee_row) / (vpx * squeeze);
}

// The view beside a climb is painted once, from the height of the route's top.
// From `lower` metres down, what stands d metres off looks lower / d higher
// (as a tangent), so the near walls rise over you and the far country drops
// behind them. Everything in sight from below is in sight from straight above
// it too, so the one picture holds the whole climb, and each line of sight
// takes the nearest thing that reaches up to it. That is a search up the
// column from its foot; reach_tex's third channel holds how high each block
// of rows (and, a row down, each stack of blocks) stands from the foot of the
// climb. From part of the way up it stands no higher than that share of the
// way between there and its height from the top, so whole runs that stand too
// low are passed over at one look.
const int BLOCK = 8;
const int STACK = 64;

float metres(float octaves) {
	return 8.0 * exp2(octaves * 14.0);
}

// no part of the block (or stack) from row `top`, whose height from the foot
// is kept in row `kept`, stands higher than this
float crest(int x, int top, int kept) {
	float foot = texelFetch(reach_tex, ivec2(x, kept), 0).b * 255.0;
	return mix(tan(radians(row_deg(float(top)))), foot > 254.5 ? 1e6 : tan(radians(foot * 0.3 - 30.0)), lower / climb_m);
}

int row_seen(int x, float want) {
	int rows = int(tex_size.y);
	for (int s = (rows - 1) / STACK; s >= 0; s--) {
		int top = s * STACK;
		if (crest(x, top, min(top + 1, rows - 1)) < want) {
			continue;
		}
		for (int b = min(top + STACK, rows) - 1; b >= top; b = (b / BLOCK) * BLOCK - 1) {
			int first = (b / BLOCK) * BLOCK;
			if (crest(x, first, first) < want) {
				continue;
			}
			for (int r = b; r >= first; r--) {
				vec2 far = texelFetch(reach_tex, ivec2(x, r), 0).rg;
				float octaves = (far.r * 65280.0 + far.g * 255.0) / 65535.0;
				if (tan(radians(row_deg(float(r) + 0.5))) + lower / metres(octaves) >= want) {
					return octaves < 1.0 ? r : -1;
				}
			}
		}
	}
	return -1;
}

vec3 tone(vec3 col) {
	// a soft shoulder on the brightness alone, so sunlit granite glows warm
	// instead of burning to white; then richer colour and a firmer contrast
	float lum = dot(col, LUM);
	col *= (1.0 - exp(-1.75 * lum)) / max(lum, 1e-4);
	lum = dot(col, LUM);
	col = clamp(vec3(lum) + (col - vec3(lum)) * 1.22, 0.0, 1.0);
	return col * col * (3.0 - 2.0 * col) * 0.45 + col * 0.55;
}

vec3 sky_colour(float az, float deg, float t, ivec2 cell) {
	float h = clamp(deg / 38.0, 0.0, 1.0);
	vec3 sky = h < 0.35 ? mix(sky_low, sky_mid, h / 0.35) : mix(sky_mid, sky_top, (h - 0.35) / 0.65);
	// the storm's grey
	float grey = dot(sky, LUM);
	sky = mix(sky, vec3(grey) * vec3(0.72, 0.76, 0.82), storm * 0.85);
	// the sun, where it stands at this hour, and its glow
	float day = 1.0 - night;
	vec2 ds = vec2(mod(az - sun_at.x + 180.0, 360.0) - 180.0, (deg - sun_at.y) * 1.5);
	float r = length(ds);
	float glow = exp(-r / 14.0) * 0.55 + exp(-r / 3.0) * 0.5;
	sky += (sun_col * 0.9 + 0.1) * glow * day * (1.0 - storm);
	if (r < 1.1 && day > 0.5 && storm < 0.5) {
		sky = vec3(1.0, 0.98, 0.9);
	}
	if (night > 0.0) {
		// stars, thick along the Milky Way; they twinkle
		float offset = (deg - 24.0 - (mod(az, 360.0) - 190.0) * 0.42) / 9.0;
		float band = exp(-offset * offset);
		float s = scatter(cell);
		float need = 0.9972 - band * 0.006 - alpine * (0.001 + band * 0.004);
		if (s > need && deg > 0.5) {
			float tw = 0.7 + 0.3 * sin(t * (1.5 + s * 40.0) + s * 300.0);
			float big = step(0.9993, s);
			sky += vec3(0.85, 0.9, 1.0) * (0.45 + 0.55 * big) * tw * night * (1.0 - storm) * clamp(deg / 6.0, 0.2, 1.0);
		}
		sky += vec3(0.16, 0.18, 0.3) * band * (0.5 + 0.5 * vnoise(vec2(az, deg) * 0.35)) * night * (1.0 - storm) * (0.45 + alpine * 0.42);
		// the moon
		vec2 dm = vec2(mod(az - moon_at.x + 180.0, 360.0) - 180.0, (deg - moon_at.y) * 1.5);
		float rm = length(dm);
		sky += vec3(0.5, 0.58, 0.8) * exp(-rm / 7.0) * 0.35 * night * (1.0 - storm);
		if (rm < 1.25 && storm < 0.5) {
			float crater = step(0.62, vnoise(dm * 2.3 + 7.0));
			sky = mix(sky, vec3(0.95, 0.94, 0.86) - crater * 0.12, night);
		}
	}
	// the clouds: the strip runs all the way round, its foot at the level line
	vec2 csize = vec2(textureSize(cloud_tex, 0));
	float cy = csize.y - 1.0 - (deg * cloud_scale + 1.5) * 18.0;
	if (cy >= 0.0 && cy < csize.y) {
		float drift = t * 0.12;
		vec3 c = texture(cloud_tex, vec2(fract((az * cloud_scale + drift) / 360.0), (floor(cy) + 0.5) / csize.y)).rgb;
		float a = c.b * step(c.g, max(cover, storm)) * clamp(deg / 6.0, 0.25, 1.0);
		vec3 lit = clamp(sun_col * 0.8 + amb_col * 0.5, 0.0, 1.3);
		vec3 dark = amb_col + sky_low * 0.32;
		// under the sunset the bellies catch the fire and the tops go dusky
		vec3 ccol = mix(dark, lit, c.r) * (1.0 - 0.45 * night);
		ccol = mix(ccol, vec3(dot(ccol, LUM)) * vec3(0.62, 0.65, 0.72), storm * 0.8);
		sky = mix(sky, ccol, a);
	}
	// a storm hangs its own ragged ceiling
	if (storm > 0.0) {
		float n = vnoise(vec2(az * 0.22 + t * 0.02, deg * 0.5)) * 0.6 + vnoise(vec2(az * 0.6, deg * 1.3 + t * 0.03)) * 0.4;
		vec3 ceiling = mix(amb_col * 0.75, vec3(dot(sky_low, LUM)) * 0.8, n);
		sky = mix(sky, ceiling, storm * smoothstep(-2.0, 9.0, deg) * 0.8);
	}
	return clamp(sky, 0.0, 1.0);
}

void fragment() {
	vec2 pos = (UV * rect_size - origin) / texel_px;  // in texels
	ivec2 cell = ivec2(floor(pos));
	float t = mix(TIME, clock, still);
	float az = az0 + (float(cell.x) + 0.5) / hpx;
	float deg = row_deg(float(cell.y) + 0.5);
	float dith = bayer(cell);
	ivec2 src = cell; // the painted texel in sight here
	bool inside = cell.x >= 0 && float(cell.x) < tex_size.x;
	if (lower > 0.0 && inside) {
		src.y = row_seen(cell.x, tan(radians(deg)));
	}
	inside = inside && src.y >= 0;
	bool below = float(src.y) >= tex_size.y;
	vec2 uv = (vec2(src) + 0.5) / tex_size;
	vec4 alb4 = inside && !below ? texture(albedo_tex, uv) : vec4(0.0);
	vec3 col;
	if (below) {
		// the ground at your feet
		col = vec3(0.2, 0.19, 0.16) * amb_col * 0.4;
	} else if (alb4.a < 0.5) {
		col = sky_colour(az, deg, t, cell);
	} else {
		vec4 sun4 = texture(light_tex, uv);
		sun4.a = (sun4.a * 255.0 - 1.0) / 254.0;
		vec4 aux = texture(terrain_tex, uv);
		vec3 wat = texture(water_tex, uv).rgb;
		int mat = int(aux.a * 255.0 / 32.0 + 0.5) - 1;
		bool leafy = mat == 1 || mat == 6;
		bool cloud = mat == 7; // a sea of cloud, filling the land below you
		float d = aux.g * aux.g * 120000.0;
		vec3 alb = alb4.rgb;
		// the season: the meadows' colour, and snow down to its line
		if (mat == 2) {
			alb *= meadow_tint;
		}
		// (on the woods it lies along the boughs that catch the light, and the
		// green shows dark between them)
		float bough = snow_on_trees * mix(0.2, 1.4, smoothstep(0.165, 0.235, dot(alb, LUM)));
		float snow = clamp((aux.b - snow_line) / 0.06, 0.0, 1.0) * (leafy ? bough : 1.0) * (mat == 3 ? 0.0 : 1.0);
		if (mat == 0) {
			// rock too steep to hold it stays bare, and on the slabs it hangs on
			// in ragged tongues; the granite between is winter's, wet and grey
			float cling = vnoise(vec2(src) / vec2(5.0, 16.0)) * 0.6 + vnoise(vec2(src) / vec2(2.0, 5.0)) * 0.4;
			snow *= step(0.02 + cling * 0.15, aux.b);
			float wintry = 1.0 - smoothstep(0.0, 0.5, snow_line);
			alb = mix(alb, vec3(dot(alb, LUM)) * vec3(0.98, 1.0, 1.06), 0.4 * wintry) * (1.0 - 0.07 * wintry);
		}
		// Granite joints follow the panorama's texels through a pan.
		// Lichen-dark runnels and a narrow polished shoulder on the
		// sunward lip. Distant ridges keep their clean silhouettes.
		if (mat == 0 && d < 12500.0) {
			vec2 stone = vec2(src);
			float bend = vnoise(stone / 27.0) * 3.0;
			vec2 seam = vec2((stone.x + bend) / 7.0, stone.y / 48.0);
			float vein = vnoise(seam);
			float joint = smoothstep(0.66, 0.82, vein);
			float shoulder = smoothstep(0.55, 0.67, vein) * (1.0 - joint);
			// (not on the level rock at your feet, nor down the open slopes
			// above the trees)
			float close = (1.0 - smoothstep(2800.0, 12500.0, d)) * smoothstep(60.0, 260.0, d);
			close *= 1.0 - smoothstep(0.5, 0.66, aux.r);
			float grain = hash(stone) - 0.5;
			alb *= 1.0 + close * (grain * 0.09 - joint * (0.18 + storm * 0.12));
			alb += vec3(0.11, 0.093, 0.072) * shoulder * close * dot(sun4, sun_w) * (1.0 - storm);
			snow *= 1.0 - joint * 0.32 * (1.0 - smoothstep(0.5, 0.66, aux.r));
		}
		// a high lake lies under ice in winter: snow blown into streaks, and the
		// blue ice bare between them (the bake marks still water in wat.g)
		bool ice = mat == 3 && wat.r < 0.01 && wat.g > 0.9 && aux.b > ice_line;
		if (ice) {
			float swept = vnoise(vec2(src) / vec2(31.0, 3.4)) * 0.65 + vnoise(vec2(src) / vec2(11.0, 1.9)) * 0.35;
			alb = mix(vec3(0.90, 0.93, 0.98), vec3(0.60, 0.73, 0.83), smoothstep(0.50, 0.60, swept));
		}
		float direct = dot(sun4, sun_w);
		float all_sun = sun_w.x + sun_w.y + sun_w.z + sun_w.w;
		// (the snow keeps its shape in full sun: a little greyer where it turns away)
		alb = mix(alb, vec3(0.93, 0.95, 1.0) * (1.0 - 0.2 * (1.0 - clamp(direct / max(all_sun, 0.01), 0.0, 1.0))), snow);
		// the overlook itself stands in shade, a dark frame round the bright distance
		float frame = mix(1.0, clamp((d - 140.0) / 420.0, 0.0, 1.0), near_shade);
		direct *= 0.3 + 0.7 * frame;
		// cloud shadows drift across the country
		float sa = radians(az);
		vec2 world = vec2(sin(sa), cos(sa)) * d;
		float sh = vnoise(world / 2600.0 + vec2(t * 0.011, t * 0.004)) * 0.65 + vnoise(world / 900.0 - vec2(t * 0.016, 0.0)) * 0.35;
		float shade = cloud ? 0.0 : smoothstep(0.62 - cover * 0.3, 0.74 - cover * 0.3, sh) * clamp(cover * 2.2, 0.0, 1.0) * (1.0 - night);
		direct *= 1.0 - 0.55 * shade;
		direct *= 1.0 - 0.9 * storm;
		// flat planes of light, as a pixel painter lays them
		direct = clamp(floor(direct * 5.0 + 0.5 + dith * 0.3) / 5.0, 0.0, 1.0);
		float skyl = floor(aux.r * 6.0 + 0.5 + dith * 0.3) / 6.0;
		vec3 sky_light = (0.12 + 0.88 * skyl) * amb_col;
		vec3 bounce = sun_col * (0.07 * (1.0 - direct) * all_sun * (1.0 - storm));
		if (cloud) {
			// cool in the shade
			sky_light *= vec3(0.8, 1.0, 1.15);
			bounce = vec3(0.0);
		}
		col = alb * (sun_col * direct * (leafy || mat == 2 ? 1.15 : 1.45) + sky_light * (1.05 - 0.5 * direct) + bounce);
		vec3 white = clamp(amb_col * 1.25 + sun_col * (0.35 + 0.65 * direct) * 0.8, 0.0, 1.2);
		if (mat == 3 && !ice) {
			// water mirrors the sky, and glitters where the sun finds it
			vec3 sky_ref = sky_mid * 0.55 + sky_low * 0.45;
			col = col * 0.35 + sky_ref * 0.62 + sun_col * direct * 0.08;
			float glint = step(0.93, hash(vec2(src) + floor(t * 5.0) * 7.31)) * direct;
			col += white * glint * 0.5;
		}
		// white water, coming down
		float fa = wat.r * clamp((wat.g - fall_need) / 0.12 + 0.5, 0.0, 1.0);
		float run = 0.84 + 0.16 * step(0.5, fract(float(src.y) * 0.19 - t * 2.6 + hash(vec2(float(src.x), 3.0))));
		col = mix(col, white * run, fa);
		float mist = wat.b * 0.5 * (0.85 + 0.15 * sin(t * 1.3 + float(src.x) * 0.4));
		col = mix(col, white, mist * step(fall_need, 0.7));
		col = mix(vec3(dot(col, LUM)) * vec3(0.5, 0.48, 0.5), col, 0.45 + 0.55 * frame) * (0.62 + 0.38 * frame);
		// the air: far things fade toward the sky's blue, red light lost first
		float km = mix(haze_km, 5.0, storm);
		vec3 T = exp(-d * vec3(1.5, 1.0, 0.62) / (km * 1000.0));
		vec3 haze = mix(haze_col, vec3(dot(haze_col, LUM)) * vec3(0.8, 0.84, 0.9), storm * 0.8);
		col = col * T + haze * (1.0 - T);
		// Looking down into banks of low cloud. Use the sightline's
		// drop in metres, so nearby outcrops occlude the drifting layers.
		float drop = -sin(radians(deg)) * d;
		float bank = smoothstep(80.0, 620.0, drop) * smoothstep(500.0, 2400.0, d);
		if (bank > 0.0) {
			vec2 air = world / vec2(1450.0, 680.0);
			float cloud = vnoise(air + vec2(t * 0.018, 0.0)) * 0.7;
			cloud += vnoise(air * 2.8 + vec2(t * 0.035, 1.2)) * 0.3;
			float depth = smoothstep(0.32, 0.80, cloud) * bank;
			vec3 veil = mix(haze, sky_low, 0.48);
			col = mix(col, veil, depth * (0.08 + cover * 0.26 + storm * 0.16));
		}
		col = tone(col);
	}
	col = clamp(col, 0.0, 1.0);
	// a painter's handful of values: each colour keeps its hue, its brightness
	// snaps to steps
	float lum = dot(col, LUM);
	float q = floor(lum * 18.0 + 0.5 + dith * 0.22) / 18.0;
	col = clamp(col * (q / max(lum, 1e-4)), 0.0, 1.0);
	if (photo > 0.0) {
		// printed for full blacks and clean whites
		float grey = smoothstep(0.06, 0.94, dot(col, vec3(0.299, 0.587, 0.114)));
		col = mix(col, vec3(grey) * vec3(1.02, 1.0, 0.96), photo);
	}
	COLOR = vec4(col, 1.0) * COLOR;
}
