// Smooth noise for clouds and smoke. Every corner of its grid is asked for its number from four cells, and all four must get
// exactly the same one. With the usual sin() some graphics cards round each of them differently, which cuts clouds and smoke
// along straight lines, so this counts in whole numbers.
float corner(ivec2 at) {
	uint n = uint(at.x) * 1597334677u ^ uint(at.y) * 3812015801u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float((n ^ (n >> 16u)) >> 8u) / 16777216.0;
}

float smooth_noise(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(corner(i), corner(i + ivec2(1, 0)), f.x), mix(corner(i + ivec2(0, 1)), corner(i + ivec2(1, 1)), f.x), f.y);
}
