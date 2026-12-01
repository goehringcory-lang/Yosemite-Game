// The glow of lamps, fires and lit windows in the night air (AirGlow, High
// graphics), drawn in the 2D canvas. It used to be a WorldEnvironment's
// glow, which sends the whole 2D picture through the 3D pipeline (a copy
// into a float buffer, a depth pass and a full-screen tonemap) and doubled
// the cost of every frame after dusk on slower computers.
//
// The renderer makes the screen's mipmaps, each a Gaussian blur of the one
// before, when a shader asks for them; the wider mips stand in for the
// environment's glow levels. The environment took only what was brighter
// than the threshold and then blurred it; here the blur comes first, so a
// small bright core is already mixed with the dark round it by the time it
// is measured. Each wider mip therefore lowers the threshold, about as much
// as the blur dims a lamp-sized core, and the brightest channel decides how
// much of a pixel glows, as the environment's did.

uniform sampler2D glow_screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// How strong the glow is (AirGlow: 0 by day, about 1.2 at full night).
uniform float glow_intensity = 0.0;
// Only light brighter than this glows (AirGlow raises it in golden hour).
uniform float glow_threshold = 0.72;

// Mip level, weight, and threshold scale for each glow level: a tight one for
// the core, two wide ones for light in the air, and a faint widest one.
const vec3 AIR_GLOW_LEVELS[4] = vec3[4](
	vec3(1.0, 0.6, 1.0),
	vec3(2.0, 1.0, 0.9),
	vec3(3.0, 1.0, 0.75),
	vec3(4.0, 0.5, 0.6)
);
// The glow's overall gain, so full night matches the old environment's.
const float AIR_GLOW_GAIN = 0.35;

// Light must stand this far above the wide surroundings (the screen's
// widest blur) to glow, so a lamp in the dark glows and a sunlit sand flat
// at dusk doesn't, though both are bright.
const float AIR_GLOW_ABOVE = 0.12;
const float AIR_GLOW_WIDE = 6.0;

vec3 air_glow(vec2 uv) {
	vec3 sum = vec3(0.0);
	vec3 wide = textureLod(glow_screen, uv, AIR_GLOW_WIDE).rgb;
	float around = max(wide.r, max(wide.g, wide.b)) + AIR_GLOW_ABOVE;
	for (int i = 0; i < 4; i++) {
		vec3 level = AIR_GLOW_LEVELS[i];
		vec3 m = textureLod(glow_screen, uv, level.x).rgb;
		float bright = max(m.r, max(m.g, m.b));
		float t = max(glow_threshold * level.z, around);
		float over = max(bright - t, 0.0) / max(1.0 - t, 0.05);
		sum += m * over * level.y;
	}
	return sum * AIR_GLOW_GAIN * glow_intensity;
}

// The colour [c] with the glow over it, blended as the light it is (screen):
// it brightens the dark round a lamp and can't push a pixel past white.
vec3 air_glow_over(vec3 c, vec2 uv) {
	if (glow_intensity <= 0.0) {
		return c;
	}
	vec3 g = clamp(air_glow(uv), vec3(0.0), vec3(1.0));
	return vec3(1.0) - (vec3(1.0) - c) * (vec3(1.0) - g);
}
