shader_type canvas_item;
// Warm light added on top of the unit's own colours. The texture keeps its
// shading; only a golden lift is mixed in, and empty pixels stay empty.

uniform float glow_amount = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 warm = vec3(1.0, 0.73, 0.28);
	float lift = clamp(glow_amount, 0.0, 1.0) * tex.a;
	vec3 lit = tex.rgb + warm * lift * 0.34;
	COLOR = vec4(min(lit, vec3(1.0)), tex.a);
}
