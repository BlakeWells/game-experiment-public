shader_type canvas_item;
// A face on the small screen of an old PDA: washed out, lined, with grain, and hard to make out.
// The grain fades from one pattern into the next and rows slip at most HZ times a second: nothing flashes,
// because that can cause seizures.

const float HZ = 2.2;

/** 0 is hardly there, 1 is as usual, 2 is almost only static. */
uniform float worse : hint_range(0.0, 2.0) = 1.0;
/** Setting for people who cannot stand unsteady pictures: 0 holds everything still. */
uniform float restless : hint_range(0.0, 1.0) = 1.0;

float dice(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 at = floor(UV * size);
	float time = TIME * restless;
	float tick = floor(time * HZ);
	float on = smoothstep(0.0, 1.0, fract(time * HZ));

	// Now and then a few rows sit beside where they belong.
	float band = floor(at.y / 5.0);
	float slips = dice(vec2(band, tick));
	vec2 from = at;
	if (slips < 0.09 * worse) {
		from.x += floor((dice(vec2(band, tick + 40.0)) - 0.5) * (4.0 + 8.0 * worse));
	}
	vec4 face = from.x < 0.0 || from.x >= size.x ? vec4(0.0) : textureLod(TEXTURE, (from + 0.5) / size, 0.0);

	vec3 glass = vec3(0.07, 0.105, 0.095);
	float grey = dot(face.rgb, vec3(0.3, 0.6, 0.1));
	vec3 washed = mix(face.rgb, vec3(0.80, 1.0, 0.90) * grey, 0.5);
	vec3 c = mix(glass, washed * 1.08 + glass * 0.5, face.a);

	// Grain, coarser specks, and a soft band that wanders down the glass.
	float grain = mix(dice(at + tick), dice(at + tick + 1.0), on) - 0.5;
	float speck = mix(step(0.965, dice(floor(at / vec2(3.0, 1.0)) - tick)), step(0.965, dice(floor(at / vec2(3.0, 1.0)) - tick - 1.0)), on);
	c += (grain * 0.17 + speck * 0.13) * worse;
	float roll = fract(at.y / size.y - time * 0.11);
	c += 0.045 * worse * smoothstep(0.0, 0.10, roll) * smoothstep(0.24, 0.10, roll);
	c *= mod(at.y, 2.0) < 1.0 ? 1.0 : 0.80;
	vec2 edge = abs(UV - 0.5) * 2.0;
	c *= 1.0 - 0.45 * smoothstep(0.7, 1.35, length(edge));
	COLOR = vec4(max(c, 0.0), 1.0);
}
