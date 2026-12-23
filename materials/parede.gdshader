shader_type spatial;
// Parede em painéis: rodapé escuro, faixa colorida e placas em cima.
uniform vec3 upper_color : source_color = vec3(0.5);
uniform vec3 lower_color : source_color = vec3(0.2);
uniform vec3 stripe_color : source_color = vec3(1.0, 0.6, 0.1);
uniform float height = 7.0;
varying vec3 wpos;
varying vec3 wn;
float line(float v, float w) { float f = fwidth(v) + 0.0005; return 1.0 - smoothstep(w, w + f * 1.5, abs(v)); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5453); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	float u = dot(wpos.xz, vec2(-wn.z, wn.x));
	float y = wpos.y;
	float pw = 2.6;
	float cell = floor(u / pw);
	float du = (fract(u / pw) - 0.5) * pw;
	float seam = line(abs(du) - pw * 0.5, 0.025);
	float low = 1.0 - smoothstep(1.28, 1.3, y);
	float seam_h = max(line(y - 3.0, 0.025), line(y - 5.0, 0.025));
	vec3 c = mix(upper_color * mix(0.92, 1.06, hash(vec2(cell, floor((y - 1.0) / 2.0)))), lower_color, low);
	c = mix(c, c * 0.4, max(seam, seam_h * (1.0 - low)));
	// parafusos nos cantos das placas
	vec2 b = vec2(abs(abs(du) - pw * 0.5 + 0.18), abs(abs(y - 2.1) - 0.72));
	c = mix(c, c * 0.45, (1.0 - smoothstep(0.03, 0.045, length(b))) * (1.0 - low));
	c = mix(c, stripe_color, line(y - 1.36, 0.05));
	float ao = mix(0.45, 1.0, smoothstep(0.0, 0.9, y)) * mix(0.5, 1.0, smoothstep(0.0, 1.6, height - y));
	ALBEDO = c * ao;
	ROUGHNESS = mix(0.55, 0.4, low);
	SPECULAR = 0.4;
}
