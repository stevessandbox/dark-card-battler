shader_type canvas_item;
render_mode unshaded;

uniform sampler2D grass_a : repeat_enable, filter_linear_mipmap;
uniform sampler2D grass_b : repeat_enable, filter_linear_mipmap;
uniform sampler2D dirt_core : repeat_enable, filter_linear_mipmap;
uniform sampler2D dirt_edge : repeat_enable, filter_linear_mipmap;
uniform sampler2D mud_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D cobble_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 ground_origin;
uniform vec2 ground_size;
uniform vec4 road_a;
uniform vec4 road_b;
uniform vec4 mud_a;
uniform vec4 mud_b;
uniform vec4 cobble_a;
uniform vec4 cobble_b;

varying vec2 world_pos;


void vertex() {
	world_pos = ground_origin + UV * ground_size;
}


float hash(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}


float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 fraction = fract(point);
	fraction = fraction * fraction * (3.0 - 2.0 * fraction);
	float a = hash(cell);
	float b = hash(cell + vec2(1.0, 0.0));
	float c = hash(cell + vec2(0.0, 1.0));
	float d = hash(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, fraction.x), mix(c, d, fraction.x), fraction.y);
}


vec3 tile_pair(sampler2D tex, vec2 world, float scale) {
	vec2 p = world / scale;
	vec2 f = fract(p);
	vec2 g = fract(p + vec2(0.5));
	vec2 uv_a = mix(vec2(0.12), vec2(0.88), f);
	vec2 uv_b = mix(vec2(0.12), vec2(0.88), g);
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float weight = smoothstep(0.0, 0.22, edge);
	vec2 grad = dFdx(world) / scale * 0.76;
	vec2 dy = dFdy(world) / scale * 0.76;
	vec3 a = textureGrad(tex, uv_a, grad, dy).rgb;
	vec3 b = textureGrad(tex, uv_b, grad, dy).rgb;
	return mix(b, a, weight);
}


float rect_mask(vec2 world, vec4 rect, float wobble, float feather) {
	if (rect.z < 2.0 || rect.w < 2.0) {
		return 0.0;
	}
	vec2 center = rect.xy + rect.zw * 0.5;
	vec2 half_size = rect.zw * 0.5;
	vec2 delta = abs(world - center) - half_size;
	float dist = length(max(delta, 0.0)) + min(max(delta.x, delta.y), 0.0);
	float n = value_noise(world / 28.0) * 0.5 + value_noise(world / 74.0) * 0.3 + value_noise(world / 160.0) * 0.2;
	dist += (n - 0.5) * wobble;
	return 1.0 - smoothstep(0.0, feather, dist);
}


void fragment() {
	vec2 world = world_pos;
	vec3 plain = tile_pair(grass_a, world, 96.0);
	vec3 flowers = tile_pair(grass_b, world + vec2(40.0, 22.0), 112.0);
	vec3 grass = mix(plain, flowers, smoothstep(0.62, 0.9, value_noise(world / 360.0)));
	grass *= 0.96 + 0.07 * value_noise(world / 480.0);

	float dirt_w = max(rect_mask(world, road_a, 34.0, 22.0), rect_mask(world, road_b, 26.0, 18.0));
	vec3 dirt = mix(tile_pair(dirt_edge, world, 100.0), tile_pair(dirt_core, world, 108.0), smoothstep(0.4, 0.85, dirt_w));

	float mud_w = max(rect_mask(world, mud_a, 48.0, 34.0), rect_mask(world, mud_b, 40.0, 30.0));
	vec3 mud = tile_pair(mud_tex, world, 96.0);

	float stone_w = max(rect_mask(world, cobble_a, 22.0, 16.0), rect_mask(world, cobble_b, 18.0, 14.0));
	vec3 stone = tile_pair(cobble_tex, world, 90.0);

	vec3 color = mix(grass, dirt, dirt_w);
	color = mix(color, mud, mud_w);
	color = mix(color, stone, stone_w);
	COLOR = vec4(color, 1.0);
}
