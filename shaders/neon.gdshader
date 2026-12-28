shader_type canvas_item;
// Old neon: the gas wavers a little all the time, and now and then one piece of the tubes grows dim and comes back.
// Everything is soft and slower than a second, for flashing can cause seizures.
uniform float parts = 5.0; // how many pieces from left to right can grow dim
uniform float dim = 0.55;
uniform float seed = 0.0;

void fragment() {
	vec4 tube = texture(TEXTURE, UV);
	float turn = floor(TIME / 4.0 + seed);
	float tired = floor(fract(sin(turn * 12.9898 + seed) * 43758.5453) * parts * 2.0); // half of the time it is none
	float sags = tired == floor(UV.x * parts) ? pow(sin(PI * fract(TIME / 4.0 + seed)), 2.0) * dim : 0.0;
	float wavers = 0.05 * sin(TIME * 2.3 + UV.x * 9.0 + seed) + 0.03 * sin(TIME * 5.1 + seed * 3.0);
	COLOR = vec4(tube.rgb * (1.0 - sags + wavers), tube.a) * COLOR;
}
