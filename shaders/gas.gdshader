shader_type canvas_item;
// Bad air: one thick, slow cloud, darkest where it comes out. Drawn in whole pixels and a few steps, like the rest.
#include "res://shaders/smooth_noise.gdshaderinc"

uniform vec2 size;

void fragment() {
	vec2 p = floor(UV * size);
	vec2 drift = vec2(TIME * 5.0, TIME * 2.0);
	float n = smooth_noise((p + drift) / vec2(46.0, 24.0)) * 0.6 + smooth_noise((p - drift * 1.4 + 31.0) / vec2(19.0, 11.0)) * 0.4;
	vec2 out_ = (p / size - vec2(0.5, 0.62)) / vec2(0.5, 0.5);
	float thick = clamp(1.15 - dot(out_, out_), 0.0, 1.0) * smoothstep(0.2, 0.8, n);
	COLOR.a *= floor(thick * 9.0 + fract(p.x * 0.5 + p.y * 0.25)) / 9.0;
}
