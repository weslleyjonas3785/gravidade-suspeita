shader_type spatial;
// Móveis: cor no vértice. Alfa < 1 = metal (mais brilho).
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec3 lin(vec3 c) { return OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); }
uniform float fade_near = 2.6;
void fragment() {
	// some suavemente quando está colado na câmera
	if (!IN_SHADOW_PASS && fade_near > 0.0) {
		float k = smoothstep(fade_near * 0.55, fade_near, -VERTEX.z);
		if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= k) discard;
	}
	float metal = clamp((1.0 - COLOR.a) * 2.0, 0.0, 1.0);
	ALBEDO = lin(COLOR.rgb) * mix(0.62, 1.0, smoothstep(-0.1, 1.1, wpos.y));
	METALLIC = metal * 0.45;
	ROUGHNESS = mix(0.62, 0.32, metal);
	SPECULAR = 0.45;
}
