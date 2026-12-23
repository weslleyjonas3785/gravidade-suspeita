shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 4.2;
	float a = sin(p.x + TIME * 1.7) + sin(p.y * 1.3 - TIME * 1.3) + sin((p.x + p.y) * 0.8 + TIME * 2.1);
	ALBEDO = mix(vec3(0.05, 0.25, 0.45), vec3(0.45, 0.8, 0.95), smoothstep(1.0, 2.8, a) * 0.55);
	ALPHA = 0.62; ROUGHNESS = 0.08; EMISSION = vec3(0.02, 0.09, 0.14);
}
