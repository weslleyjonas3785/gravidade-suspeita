shader_type spatial;
// Luz própria usando a cor do vértice (telas, lâmpadas, tanques).
uniform float energy = 1.5;
vec3 lin(vec3 c) { return OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); }
uniform float fade_near = 0.0;
void fragment() {
	// some suavemente quando está colado na câmera
	if (!IN_SHADOW_PASS && fade_near > 0.0) {
		float k = smoothstep(fade_near * 0.55, fade_near, -VERTEX.z);
		if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= k) discard;
	}
	ALBEDO = vec3(0.0);
	EMISSION = lin(COLOR.rgb) * energy;
	ROUGHNESS = 0.4;
}
