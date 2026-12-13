shader_type canvas_item;
// Recolours the painted orb while keeping its shading. Bright pixels stay
// near the highlight colour, midtones take the spell colour, and the
// original alpha keeps the pixel edges.

uniform vec3 orb_color : source_color = vec3(0.82, 0.09, 0.13);
uniform vec3 highlight_color : source_color = vec3(1.0, 0.9, 0.88);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float luma = max(tex.r, max(tex.g, tex.b));
	float highlight = smoothstep(0.72, 1.0, luma);
	vec3 body = orb_color * luma;
	vec3 lit = mix(body, highlight_color * luma, highlight);
	COLOR = vec4(lit, tex.a);
}
