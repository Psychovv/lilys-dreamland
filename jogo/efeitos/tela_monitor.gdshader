// Monitores da mesa: chiado azulado com faixa rolando.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float ligada = 1.0;
uniform float semente = 0.0;

float r(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 p = floor(UV * vec2(96.0, 72.0));
	float n = r(p + floor(TIME * 18.0) + semente);
	float faixa = smoothstep(0.12, 0.0, abs(fract(UV.y + TIME * 0.13 + semente) - 0.5));
	float linha = 0.75 + 0.25 * sin(UV.y * 220.0);
	float borda = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x) * smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.88, UV.y);
	ALBEDO = vec3(0.10, 0.22, 0.27) * (0.35 + n * 0.75 + faixa * 0.5) * linha * (0.35 + 0.65 * borda) * ligada + vec3(0.003, 0.004, 0.006);
}
