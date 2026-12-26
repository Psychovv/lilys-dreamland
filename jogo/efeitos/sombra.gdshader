// Sombra de contato: mancha redonda e macia no chão.
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.0);
	ALPHA = 0.78 * pow(1.0 - smoothstep(0.0, 1.0, d), 1.3);
}
