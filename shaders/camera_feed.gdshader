shader_type canvas_item;
// The picture of a cheap wall camera: flat, grey-green, dark away from the lamps, with grain and lines.

uniform vec4 lamps[12]; // x, y, reach, brightness (below 0: a glow, not a cone)
uniform int lamp_count = 0;
uniform float grain = 0.0;
uniform sampler2D drawn : hint_screen_texture, filter_nearest;

float dice(vec2 at) {
	return fract(sin(dot(at, vec2(12.99, 78.23)) + grain) * 43758.55);
}

void fragment() {
	vec2 at = floor(SCREEN_UV / SCREEN_PIXEL_SIZE);
	vec3 c = textureLod(drawn, SCREEN_UV, 0.0).rgb;
	float light = 0.2;
	for (int i = 0; i < lamp_count; i++) {
		vec2 off = at - lamps[i].xy;
		float far = length(off) / max(lamps[i].z, 1.0);
		if (lamps[i].w > 0.0) {
			float cone = smoothstep(0.95, 0.35, abs(off.x) / max(off.y + 6.0, 1.0)) * step(0.0, off.y);
			light += 0.75 * lamps[i].w * cone * (1.0 - smoothstep(0.3, 1.1, far));
		} else {
			light += 0.4 * -lamps[i].w * (1.0 - smoothstep(0.0, 1.6, far));
		}
	}
	float grey = dot(c, vec3(0.3, 0.6, 0.1)) * min(light, 1.0);
	grey += (dice(at) - 0.5) * 0.07;
	grey *= mod(at.y, 2.0) < 1.0 ? 1.0 : 0.86;
	vec2 edge = abs(SCREEN_UV - 0.5) * 2.0;
	grey *= 1.0 - 0.35 * smoothstep(0.6, 1.3, length(edge));
	COLOR = vec4(max(grey, 0.0) * vec3(0.78, 0.98, 0.9), 1.0);
}
