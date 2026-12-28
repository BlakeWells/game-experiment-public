shader_type canvas_item;
// Leaves out what is below a line, for somebody who is down behind a piece of furniture.
uniform float line = 320.0;
varying float at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

void fragment() {
	if (at > line) {
		discard;
	}
}
