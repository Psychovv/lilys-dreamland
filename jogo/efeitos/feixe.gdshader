shader_type spatial;
// O feixe de uma lâmpada no ar empoeirado: soma um pouco de luz, mais forte perto dela e no meio do cone.
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.85, 0.6);
uniform float forca = 1.0;

varying float altura; // 1 na lâmpada, 0 embaixo
varying vec3 lugar;

float h(vec3 p) { return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55); }
float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	altura = 1.0 - UV.y * 2.0; // a lateral do cilindro usa a metade de cima do UV
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float meio = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2); // some na borda do cone
	float fumaca = 0.55 + 0.9 * ruido(lugar * 2.1 + vec3(TIME * 0.05, -TIME * 0.03, TIME * 0.04)) * ruido(lugar * 5.0 - vec3(TIME * 0.07));
	ALBEDO = cor * forca * meio * pow(clamp(altura, 0.0, 1.0), 1.6) * fumaca;
}
