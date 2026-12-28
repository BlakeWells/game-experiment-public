shader_type canvas_item;
// Bends a plant row by row in whole pixels, so it stays crisp pixel art.
uniform float strength = 2.4;
uniform float speed = 0.9;
uniform float still = 0.0; // the part from the bottom that stays put, a pot
uniform float push = 0.0; // set by script when somebody walks past

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	float height = max(1.0 - UV.y - still, 0.0) / (1.0 - still);
	float wind = sin(TIME * speed + height * 1.4) + 0.5 * sin(TIME * speed * 2.3 + 1.7 + height * 2.0);
	float bend = round((wind * strength + push) * pow(height, 1.5));
	vec2 uv = UV - vec2(bend / size.x, 0.0);
	COLOR = (uv.x < 0.0 || uv.x > 1.0) ? vec4(0.0) : texture(TEXTURE, uv);
}
