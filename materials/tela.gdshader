shader_type spatial;
render_mode unshaded;
// Telas desenhadas por código. COLOR.rgb = cor, COLOR.a * 10 = tipo de imagem.
uniform float energy = 1.15;
varying flat vec3 seedp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { seedp = floor((MODEL_MATRIX * vec4(0, 0, 0, 1)).xyz * 3.0); }
vec3 lin(vec3 c) { return OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); }
uniform float fade_near = 2.6;
void fragment() {
	// some suavemente quando está colado na câmera
	if (!IN_SHADOW_PASS && fade_near > 0.0) {
		float k = smoothstep(fade_near * 0.55, fade_near, -VERTEX.z);
		if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= k) discard;
	}
	vec2 uv = UV; vec3 c = lin(COLOR.rgb);
	float kind = floor(COLOR.a * 10.0 + 0.5);
	float s = hash(seedp.xz + UV2 * 7.0);
	float v = 0.2 + 0.14 * (1.0 - uv.y);
	vec3 extra = vec3(0.0);
	if (kind < 1.5) { // painel com barras, gráfico e círculo
		vec2 p = uv * vec2(8.0, 6.0);
		float bar = step(0.2, fract(p.x)) * step(uv.x, 0.48) * step(0.12, 1.0 - uv.y) * step(1.0 - uv.y, 0.12 + 0.35 * hash(vec2(floor(p.x), s * 9.0 + floor(TIME * 0.7))));
		float g = 0.28 + 0.12 * noise(vec2(uv.x * 9.0 + TIME * 0.6, s * 20.0));
		float ln = smoothstep(0.02, 0.0, abs(uv.y - g)) * step(uv.x, 0.92) * step(0.06, uv.x);
		float r = length((uv - vec2(0.74, 0.66)) * vec2(1.6, 1.0));
		float ring = smoothstep(0.02, 0.0, abs(r - 0.2)) + smoothstep(0.015, 0.0, abs(r - 0.12)) * step(0.0, sin(atan(uv.y - 0.66, uv.x - 0.74) + TIME));
		v += bar * 0.7 + ln + ring * 0.9 + step(uv.y, 0.09) * step(0.05, uv.x) * step(uv.x, 0.5) * 0.6;
	} else if (kind < 2.5) { // mapa
		float m = noise(uv * vec2(6.0, 4.0) + s * 30.0) * 0.6 + noise(uv * vec2(15.0, 9.0) + s * 11.0) * 0.4;
		v += smoothstep(0.5, 0.54, m) * 0.55;
		vec2 gl = abs(fract(uv * vec2(8.0, 5.0)) - 0.5);
		v += step(0.47, max(gl.x, gl.y)) * 0.12;
		vec2 dotp = vec2(hash(vec2(s, 1.0)), hash(vec2(s, 2.0))) * 0.7 + 0.15;
		extra = vec3(1.0, 0.35, 0.05) * smoothstep(0.04, 0.02, length((uv - dotp) * vec2(1.6, 1.0))) * (0.6 + 0.4 * sin(TIME * 4.0));
	} else if (kind < 3.5) { // câmera de um corredor
		float s2 = fract(s * 17.3); float s3 = fract(s * 41.7);
		vec2 p = (uv - vec2(0.22 + s * 0.56, 0.3 + s2 * 0.3)) * vec2(1.7 - s3 * 0.7, 1.0);
		float a = max(abs(p.x) * 0.8, abs(p.y));
		float depth = 0.12 / max(a, 0.02);
		float side = step(abs(p.x) * 0.8, abs(p.y));
		v = clamp(a * 1.5, 0.0, 0.8) * mix(0.45, 1.0, side) * (0.6 + 0.4 * step(0.5, fract(depth * (1.5 + s3 * 3.0) + (p.y < 0.0 ? TIME * 0.0 : 0.3))));
		v += step(abs(p.x - (s2 - 0.5) * a), 0.03 + 0.03 * s3) * step(abs(p.y + a * 0.4), 0.09) * 0.5;
		v += smoothstep(0.06, 0.04, a) * 1.1;
		v *= 0.9 + 0.1 * sin(uv.y * 240.0 + TIME * 6.0);
		extra = vec3(1.0, 0.05, 0.05) * smoothstep(0.03, 0.02, length((uv - vec2(0.08, 0.12)) * vec2(1.6, 1.0))) * step(0.5, fract(TIME * 0.8));
	} else if (kind < 4.5) { // batimentos
		float x = fract(uv.x * 2.0 - TIME * 0.25);
		float y = 0.5 - 0.32 * exp(-pow((x - 0.5) * 28.0, 2.0)) + 0.18 * exp(-pow((x - 0.56) * 28.0, 2.0)) - 0.05 * exp(-pow((x - 0.75) * 14.0, 2.0));
		v += smoothstep(0.035, 0.0, abs(uv.y - y)) * 1.2;
		vec2 gl = abs(fract(uv * vec2(10.0, 6.0)) - 0.5);
		v += step(0.47, max(gl.x, gl.y)) * 0.07;
	} else { // texto
		vec2 p = vec2(uv.x * 26.0, uv.y * 11.0);
		float row = floor(p.y);
		float len = 0.25 + 0.6 * hash(vec2(row, s * 13.0 + floor(TIME * 0.4)));
		v += step(0.35, fract(p.y)) * step(0.25, hash(vec2(floor(p.x), row + s * 5.0))) * step(uv.x, len) * step(0.05, uv.x) * 0.75;
	}
	ALBEDO = (c * v + c * c * v * 0.15 + extra) * energy * 1.25;
}
