shader_type canvas_item;
// Chiado de TV em tela cheia, usado nas trocas de cena.
uniform float quanto = 0.0;
uniform float preto = 0.0;
float r(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float n = r(floor(FRAGCOORD.xy / 2.5) + floor(TIME * 40.0) * 7.0);
	float f = step(0.93, r(vec2(floor(UV.y * 60.0), floor(TIME * 20.0))));
	vec3 c = vec3(n * 0.55 + f * 0.25) * vec3(0.92, 0.95, 1.0);
	COLOR = vec4(mix(c, vec3(0.0), preto), quanto);
}
