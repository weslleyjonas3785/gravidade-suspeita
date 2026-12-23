shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Brilho por cima do objeto que está no raio.
uniform vec3 tint : source_color = vec3(0.2, 0.75, 1.0);
void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.8);
	ALBEDO = tint * (rim * 1.1 + 0.12 + 0.06 * sin(TIME * 12.0));
}
