shader_type canvas_item;
// Blood on a thing: what is drawn here only shows where that thing has a picture of its own, and follows its surface: folds and
// edges stay dark, cloth soaks it up and spreads it, and on glass and metal it stays wet and runs down.
uniform sampler2D thing : filter_nearest;
uniform vec2 from; // where the picture of the thing begins
uniform vec2 size;
uniform bool turned = false; // the picture is mirrored
uniform int is_made_of = 1; // 0 cloth, 1 wood and the like, 2 glass and metal

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 on = (floor(at) + 0.5 - from) / size;
	on.x = turned ? 1.0 - on.x : on.x;
	vec4 under = texture(thing, on);
	vec4 blood = texture(TEXTURE, UV);
	float spread = 0.0;
	if (is_made_of == 0) {
		vec2 step = TEXTURE_PIXEL_SIZE;
		spread = max(max(texture(TEXTURE, UV + vec2(step.x, 0.0)).a, texture(TEXTURE, UV - vec2(step.x, 0.0)).a), max(texture(TEXTURE, UV + vec2(0.0, step.y)).a, texture(TEXTURE, UV - vec2(0.0, step.y)).a));
	}
	float light = dot(under.rgb, vec3(0.3, 0.59, 0.11));
	vec3 red = blood.rgb * COLOR.rgb;
	if (blood.a < 0.1 && spread > 0.1) {
		red = vec3(0.29, 0.07, 0.086) * COLOR.rgb;
		blood.a = spread * 0.4;
	}
	if (is_made_of == 0) {
		red = mix(red, red * (0.45 + 1.5 * light), 0.8);
		blood.a *= 0.9;
	} else if (is_made_of == 1) {
		red *= 0.7 + 0.7 * light;
	} else {
		red *= 0.95 + 0.4 * light;
		blood.a *= 0.94;
	}
	bool outside = on.x < 0.0 || on.x > 1.0 || on.y < 0.0 || on.y > 1.0;
	COLOR = vec4(red, outside ? 0.0 : blood.a * COLOR.a * step(0.5, under.a));
}
