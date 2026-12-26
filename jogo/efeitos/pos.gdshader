shader_type canvas_item;
// Acabamento da imagem: granulação, vinheta, desvio de cor e, nas câmeras, linhas e chiado.
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
uniform float camera = 0.0;    // 1 quando está no monitor
uniform float chiado = 0.0;    // 0 a 1
uniform float escuro = 0.0;    // 0 a 1
uniform float vermelho = 0.0;
uniform float grao = 0.055;
uniform float vinheta = 0.7;
uniform float desvio = 0.0012;
uniform float claridade = 0.86; // menor que 1 abre as sombras

float r(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	// curvatura leve de monitor antigo
	uv += d * dot(d, d) * 0.07 * camera;
	float t = floor(TIME * 24.0);
	float pulo = step(0.985, r(vec2(floor(uv.y * 40.0), t))) * (0.25 * chiado + 0.010 * camera);
	uv.x += pulo * (r(vec2(t, floor(uv.y * 40.0))) - 0.5);
	float k = desvio * (1.0 + camera * 1.2 + chiado * 9.0 + vermelho * 5.0);
	vec3 c;
	c.r = textureLod(tela, uv + d * k * 3.0, 0.0).r;
	c.g = textureLod(tela, uv, 0.0).g;
	c.b = textureLod(tela, uv - d * k * 3.0, 0.0).b;
	c = pow(max(c, vec3(0.0)), vec3(claridade));
	float n = r(floor(FRAGCOORD.xy / 1.5) + t * 3.0);
	float cinza = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, mix(vec3(cinza), c, 0.55) * vec3(0.90, 1.04, 0.98), camera);
	c *= 1.0 - camera * 0.16 * (0.5 + 0.5 * sin(FRAGCOORD.y * 2.1));
	float faixa = smoothstep(0.10, 0.0, abs(fract(uv.y - TIME * 0.09) - 0.5));
	c += faixa * 0.035 * camera;
	c = mix(c, vec3(r(floor(FRAGCOORD.xy / 2.5) + t * 5.0)) * 0.6, clamp(chiado, 0.0, 1.0));
	c += (n - 0.5) * (grao + camera * 0.05);
	c = mix(c, c * vec3(1.35, 0.35, 0.35), vermelho);
	c *= 1.0 - smoothstep(0.18, 0.95, length(d * vec2(1.0, 0.92)) * 1.28) * vinheta;
	c *= 1.0 - escuro;
	COLOR = vec4(c, 1.0);
}
