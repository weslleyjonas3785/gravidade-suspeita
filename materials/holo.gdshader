shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Globo holográfico girando.
uniform vec3 tint : source_color = vec3(0.1, 0.55, 1.0);
float h3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float lon = (UV.x + TIME * 0.02) * TAU; float lat = (UV.y - 0.5) * PI;
	vec3 d = vec3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon));
	float m = n3(d * 2.1 + 4.0) * 0.65 + n3(d * 5.0) * 0.35;
	float land = smoothstep(0.52, 0.55, m);
	vec2 g = abs(fract(vec2(UV.x + TIME * 0.02, UV.y) * vec2(24.0, 12.0)) - 0.5);
	float grid = smoothstep(0.46, 0.495, max(g.x, g.y));
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float front = FRONT_FACING ? 1.0 : 0.35;
	float scan = 0.85 + 0.15 * sin(UV.y * 220.0 - TIME * 5.0);
	ALBEDO = tint * (0.10 + land * 0.75 + grid * 0.3 + rim * 1.1) * front * scan + vec3(0.25) * land * front * 0.4;
}
