shader_type canvas_item;
render_mode unshaded, blend_disabled;
// One direction of a soft blur. Used twice for glow and twice for bounced light.
uniform sampler2D source : filter_linear, repeat_disable;
uniform sampler2D light : filter_linear;
uniform sampler2D art : filter_linear;
uniform vec2 direction;
uniform float radius = 2.5;
uniform int mode = 0; // 0 plain, 1 keep only bright parts, 2 light bounced off surfaces
uniform vec3 ambient;

vec3 fetch(vec2 uv) {
	if (mode == 2) { return texture(art, uv).rgb * max(texture(light, uv).rgb - ambient, vec3(0.0)); }
	vec3 c = texture(source, uv).rgb;
	return mode == 1 ? max(c - 0.72, vec3(0.0)) : c;
}

void fragment() {
	int taps = int(ceil(radius * 2.5));
	vec3 sum = vec3(0.0); float total = 0.0;
	for (int i = -taps; i <= taps; i++) {
		float w = exp(-float(i * i) / (2.0 * radius * radius));
		sum += fetch(clamp(UV + direction * float(i), vec2(0.002), vec2(0.998))) * w; total += w;
	}
	COLOR = vec4(sum / total, 1.0);
}
