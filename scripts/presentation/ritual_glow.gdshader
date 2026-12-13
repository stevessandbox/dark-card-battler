shader_type canvas_item;
// Coloured light added on top of the unit's own colours. The texture keeps
// its shading; only a lift is mixed in, and empty pixels stay empty.

uniform vec3 glow_color : source_color = vec3(0.86, 0.12, 0.16);
uniform float glow_amount = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float lift = clamp(glow_amount, 0.0, 1.0) * tex.a;
	vec3 lit = tex.rgb + glow_color * lift * 0.34;
	COLOR = vec4(min(lit, vec3(1.0)), tex.a);
}
