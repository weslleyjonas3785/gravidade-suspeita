shader_type spatial;
// Piso polido em placas; a cor do vértice escurece junto às paredes.
uniform vec3 base_color : source_color = vec3(0.4);
uniform float tile = 2.4;
uniform float gloss = 0.1;
varying vec3 wpos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = wpos.xz / tile;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 d = min(fract(g), 1.0 - fract(g)) * tile;
	vec2 w = fwidth(wpos.xz) + 0.001;
	float l = min(smoothstep(0.02, 0.02 + w.x * 1.5, d.x), smoothstep(0.02, 0.02 + w.y * 1.5, d.y));
	float n = noise(wpos.xz * 0.9) * 0.6 + noise(wpos.xz * 3.7) * 0.4;
	ALBEDO = base_color * mix(0.9, 1.08, hash(floor(g))) * mix(0.55, 1.0, l) * mix(0.88, 1.06, n) * COLOR.r;
	ROUGHNESS = mix(0.75, gloss + n * 0.14, l);
	METALLIC = 0.1;
	SPECULAR = 0.6;
}
