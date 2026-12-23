shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Raio da arma: UV.y vai do cano (0) ao objeto (1).
uniform vec3 tint : source_color = vec3(0.2, 0.75, 1.0);
uniform float amp = 0.1;
uniform float phase = 0.0;
uniform float len = 5.0;
void vertex() {
	float k = sin(UV.y * PI);
	float a = UV.y * len * 2.6 - TIME * 16.0 + phase;
	VERTEX.x += (sin(a) + 0.4 * sin(a * 2.7 + 1.3)) * amp * k;
	VERTEX.z += (cos(a) + 0.4 * cos(a * 2.3)) * amp * k;
}
void fragment() {
	float e = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.3);
	float pulse = 0.7 + 0.5 * sin(UV.y * len * 5.0 - TIME * 30.0);
	ALBEDO = (tint * 1.3 + vec3(0.35) * e) * e * pulse;
}
