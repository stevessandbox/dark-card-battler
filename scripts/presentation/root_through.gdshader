shader_type canvas_item;
// The rear root is the original sprite, fully opaque, behind the body.
// This pass is that same sprite again. It keeps a pixel only where the target's
// current frame is actually drawn, and shows that pixel at overlap opacity.
// UV on TEXTURE is the root cell. The silhouette is a separate frame.

uniform sampler2D silhouette : filter_nearest, repeat_disable;
uniform vec2 atlas_size = vec2(1.0);
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 inv_x = vec2(1.0, 0.0);
uniform vec2 inv_y = vec2(0.0, 1.0);
uniform vec2 inv_origin = vec2(0.0);
uniform vec2 sprite_offset = vec2(0.0);
uniform float flip = 0.0;
uniform float overlap = 0.375;

varying vec2 canvas_position;

void vertex() {
	canvas_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 root_px = texture(TEXTURE, UV);
	if (root_px.a < 0.01) {
		discard;
	}
	vec2 unit_local = vec2(dot(inv_x, canvas_position), dot(inv_y, canvas_position)) + inv_origin - sprite_offset;
	vec2 frame_uv = unit_local / region.zw + vec2(0.5);
	if (flip > 0.5) {
		frame_uv.x = 1.0 - frame_uv.x;
	}
	if (frame_uv.x < 0.0 || frame_uv.y < 0.0 || frame_uv.x > 1.0 || frame_uv.y > 1.0) {
		discard;
	}
	vec2 atlas_uv = (region.xy + frame_uv * region.zw) / atlas_size;
	if (texture(silhouette, atlas_uv).a < 0.5) {
		discard;
	}
	root_px.a *= overlap;
	COLOR = root_px;
}
