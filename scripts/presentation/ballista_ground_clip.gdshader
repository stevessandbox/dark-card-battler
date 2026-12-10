shader_type canvas_item;
// Hides the part of a sprite that sits below the ground line. ground_y is in
// the same canvas space as the battlefield, so the camera can move freely.

uniform float ground_y = 100000.0;

varying vec2 canvas_position;

void vertex() {
	canvas_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	if (canvas_position.y > ground_y) {
		discard;
	}
}
