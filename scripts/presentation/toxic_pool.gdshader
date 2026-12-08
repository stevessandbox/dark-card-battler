shader_type canvas_item;
// Reusable luminance remap. Brightness becomes a four-stop palette; alpha is
// copied unchanged. The defaults below are the retired blood-pool recolour
// experiment. Other effects pass their own abyss, sludge, bile and foam.

uniform vec3 abyss : source_color = vec3(0.05, 0.12, 0.04);
uniform vec3 sludge : source_color = vec3(0.22, 0.48, 0.10);
uniform vec3 bile : source_color = vec3(0.62, 0.78, 0.16);
uniform vec3 foam : source_color = vec3(0.90, 0.95, 0.42);

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float lum = max(src.r, max(src.g, src.b));
	float body = clamp((lum - 0.08) / 0.37, 0.0, 1.0);
	float crest = clamp((lum - 0.42) / 0.35, 0.0, 1.0);
	float shine = clamp((lum - 0.78) / 0.20, 0.0, 1.0);
	vec3 color = mix(abyss, sludge, body);
	color = mix(color, bile, crest);
	color = mix(color, foam, shine);
	COLOR = vec4(color, src.a);
}
