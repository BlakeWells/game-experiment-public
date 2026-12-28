shader_type canvas_item;
// The gas of the dead: it fills a whole place, lies thickest on the floor and crawls along it. With every level it is thicker
// and stands higher. Drawn in whole pixels and a few steps, like the rest.
#include "res://shaders/smooth_noise.gdshaderinc"

uniform vec2 size;
// From 0 to 3.
uniform float thick;

void fragment() {
	vec2 p = floor(UV * size);
	vec2 drift = vec2(TIME * 6.0, TIME * 1.5);
	float n = smooth_noise((p + drift) / vec2(70.0, 26.0)) * 0.6 + smooth_noise((p - drift * 1.3 + 31.0) / vec2(24.0, 11.0)) * 0.4;
	float up = 1.0 - p.y / size.y; // 0 on the floor, 1 at the ceiling
	float stands = 0.36 + 0.22 * thick;
	float low = 1.0 - smoothstep(stands * 0.35, stands * 1.25, up + (n - 0.5) * 0.35);
	float body = low * smoothstep(0.15, 0.65, n) + 0.12 * thick * low;
	COLOR.a *= floor(clamp(body, 0.0, 1.0) * min(thick, 1.0) * mix(0.85, 1.0, clamp((thick - 1.0) / 2.0, 0.0, 1.0)) * 12.0 + fract(p.x * 0.5 + p.y * 0.25)) / 12.0;
}
