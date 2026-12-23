shader_type spatial;
// Tanque com líquido brilhante e bolhas subindo.
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
vec3 lin(vec3 c) { return OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); }
void fragment() {
	vec3 c = lin(COLOR.rgb);
	vec2 p = vec2(UV.x * 14.0, UV.y * 9.0 - TIME * 0.7);
	vec2 i = floor(p); vec2 f = fract(p) - 0.5;
	float r = hash(i) * 0.3;
	float bub = smoothstep(r, r - 0.08, length(f + (hash(i + 3.0) - 0.5) * 0.4)) * step(0.55, hash(i + 9.0));
	float sw = noise(vec2(UV.x * 10.0 + sin(UV.y * 6.0 + TIME), UV.y * 5.0 - TIME * 0.5));
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = c * 0.2;
	EMISSION = c * (0.45 + sw * 0.7 + bub * 0.9) * mix(0.55, 1.25, facing);
	ROUGHNESS = 0.08;
}
