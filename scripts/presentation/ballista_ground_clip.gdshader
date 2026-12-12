shader_type canvas_item;
// Hides the half of a sprite on one side of the ground line. ground_y is in
// the same canvas space as the battlefield, so the camera can move freely.
// clip_sign 1 keeps pixels above the line. -1 keeps pixels below it, for a
// shaft that arrives from the lower side of the screen. Ballista leaves this
// at 1.

uniform float ground_y = 100000.0;
uniform float clip_sign = 1.0;

varying vec2 canvas_position;

void vertex() {
	canvas_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	if (clip_sign * (canvas_position.y - ground_y) > 0.0) {
		discard;
	}
}
