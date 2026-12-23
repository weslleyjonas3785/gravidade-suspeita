shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Feixe de luz (UV.y vai da base ao topo).
vec3 lin(vec3 c) { return OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); }
void fragment() {
	float e = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	ALBEDO = lin(COLOR.rgb) * COLOR.a * e * (0.75 + 0.25 * sin(UV.y * 40.0 - TIME * 4.0));
}
