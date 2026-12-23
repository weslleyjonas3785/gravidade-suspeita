shader_type spatial;
// Alfa do vértice: 0.8 = macacão, 0.6 = macacão escuro, 1 = cor própria.
uniform vec3 cor : source_color = vec3(0.9, 0.45, 0.15);
uniform float fantasma = 0.0;
uniform float choque = 0.0;
vec3 lin(vec3 c) { return OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); }
void fragment() {
	vec3 c = lin(COLOR.rgb);
	if (COLOR.a < 0.7) c = cor * 0.62;
	else if (COLOR.a < 0.9) c = cor;
	if (fantasma > 0.0) {
		c = mix(c, vec3(0.92, 0.96, 1.0), 0.45);
		EMISSION = c * 0.3;
	}
	float f = step(0.5, fract(TIME * 13.0)) * choque;
	ALBEDO = mix(c, vec3(0.02), f);
	EMISSION += vec3(0.35, 0.6, 1.0) * f * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5) * 3.0;
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
}
