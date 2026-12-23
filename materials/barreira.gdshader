shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	vec2 u = UV * vec2(10.0, 8.0);
	float l = smoothstep(0.42, 0.5, abs(fract(u.y - TIME * 0.8) - 0.5)) + smoothstep(0.44, 0.5, abs(fract(u.x) - 0.5)) * 0.5;
	ALBEDO = vec3(1.0, 0.18, 0.1) * (0.22 + l * 0.8 + 0.12 * sin(TIME * 9.0));
}
