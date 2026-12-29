// Vidraça velha do escritório: sujeira, reflexo fraco da sala e as trincas.
// As linhas de cada pancada vêm em trincas.png (R, G, B; o A é o buraco) e o tom de cada pedaço em lascas.png (ferramentas/pinturas.py).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled;

uniform int trincas : hint_range(0, 3) = 0; // 1 e 2: trincado, 3: aberto
uniform float claro = 1.0; // quanto a luz do escritório está acesa
uniform float atras = 0.0; // e a do outro lado
uniform sampler2D linhas : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform sampler2D lascas : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform sampler2D sujeira : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float reflexo = 0.05;
uniform float po = 0.05; // a poeira

uniform vec2 boca = vec2(0.0); // onde quem está atrás respira, nas medidas do vidro
uniform float bafo : hint_range(0.0, 1.0) = 0.0; // quanto já embaçou

// o que se vê refletido, nas medidas do próprio vidro (a sala fica em +z): lâmpada e as três telas
const vec3 LAMPADA = vec3(0.0, 0.84, 5.48);
const vec3 TELAS[3] = { vec3(0.80, -0.50, 0.21), vec3(0.28, -0.50, 0.21), vec3(0.58, -0.06, 0.17) };
const float LONGE = 5.68;

varying vec3 p;
varying vec3 olho;

void vertex() {
	p = VERTEX;
	olho = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float manchas(vec2 q) { return texture(sujeira, 1.0 - abs(mod(q, 2.0) - 1.0)).r; }

float riscos(vec2 uv) {
	vec3 t = texture(linhas, uv).rgb;
	float r = trincas > 0 ? t.r : 0.0;
	r = trincas > 1 ? max(r, t.g) : r;
	return trincas > 2 ? max(r, t.b) : r;
}

void fragment() {
	vec2 uv = UV;
	vec3 tom = texture(lascas, uv).rgb;
	float lasca = trincas == 0 ? 0.5 : (trincas == 1 ? tom.r : (trincas == 2 ? tom.g : tom.b));

	// poeira: junta nas beiradas e escorre, com um pedaço que alguém limpou com a mão
	float n = manchas(uv * vec2(1.3, 0.8) + 0.13);
	float n2 = manchas(uv * vec2(3.1, 0.55) + 0.4);
	vec2 b = min(uv, 1.0 - uv) * vec2(2.6, 1.6);
	float beira = 1.0 - smoothstep(0.0, 0.32, min(b.x, b.y) + (n - 0.5) * 0.25);
	float limpo = smoothstep(0.16, 0.34, length((uv - vec2(0.50, 0.42)) * vec2(1.25, 1.0)) + (n2 - 0.5) * 0.12);
	float suja = mix(0.25, 1.0, limpo) * smoothstep(0.25, 0.85, n * 0.55 + n2 * 0.5) + beira * 0.9;

	// reflexo: cada lasca aponta para um lado
	vec3 v = normalize(p - olho);
	vec3 r = vec3(v.xy, abs(v.z));
	r.xy += (lasca - 0.5) * vec2(0.30, -0.22) * (trincas > 0 ? 1.0 : 0.0);
	vec2 q = p.xy + r.xy / r.z * LONGE;
	vec3 luzes = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		vec2 d = abs(q - TELAS[i].xy) - vec2(1.0, 0.76) * TELAS[i].z;
		luzes += vec3(0.25, 0.55, 0.75) * (1.0 - smoothstep(-0.05, 0.05, max(d.x, d.y))) * 0.8;
	}
	float lamp = length(p.xy + r.xy / r.z * LAMPADA.z - LAMPADA.xy);
	luzes += vec3(1.0, 0.78, 0.50) * (1.6 * exp(-lamp * lamp * 90.0) + 0.30 * exp(-lamp * lamp * 2.0));
	// a cabeça e os ombros de quem olha tapam o reflexo
	vec2 eu = p.xy + r.xy / r.z * (olho.z - 0.1) - olho.xy;
	luzes *= smoothstep(0.13, 0.19, length(eu * vec2(1.15, 0.9))) * smoothstep(0.9, 1.1, length((eu + vec2(0.0, 0.52)) / vec2(0.34, 0.30)));
	float raso = 1.0 + 5.0 * pow(1.0 - abs(v.z), 3.0);

	vec3 luz_aqui = vec3(1.0, 0.82, 0.62) * claro;
	vec3 luz_la = vec3(0.77, 0.84, 0.72) * atras;
	vec3 c = luzes * reflexo * raso * claro * (0.6 + lasca * 0.8);
	c += suja * po * (luz_aqui * 0.55 + luz_la * 0.9);
	float a = suja * 0.30 + 0.04;

	if (bafo > 0.0) {
		// o bafo do outro lado: cresce a cada respirada e encolhe devagar
		float sopro = pow(0.5 + 0.5 * sin(TIME * 1.5), 2.0);
		float d = length((p.xy - boca) * vec2(1.0, 1.25)) + (n - 0.5) * 0.16;
		float nevoa = (1.0 - smoothstep(0.05, 0.20 + 0.16 * bafo + 0.07 * sopro, d)) * bafo * (0.55 + 0.45 * sopro);
		c += nevoa * 0.24 * (luz_la + luz_aqui * 0.35);
		a = max(a, nevoa * 0.62);
	}

	if (trincas > 0) {
		// cada pedaço pega a luz de um jeito
		c += (lasca * lasca) * 0.030 * (luz_aqui * 0.7 + luz_la);
		a += abs(lasca - 0.5) * 0.22;
		// a trinca: um lado claro, o outro escuro, com brilhos que falham
		vec2 e = vec2(1.0, 1.5) / vec2(1664.0, 1024.0) * 1.6;
		float l = smoothstep(0.05, 0.60, riscos(uv));
		float relevo = riscos(uv + e) - riscos(uv - e);
		float falha = smoothstep(0.30, 0.75, manchas(uv * vec2(5.2, 3.2)));
		c += l * (0.05 + 0.30 * falha + 0.40 * max(relevo, 0.0)) * (luz_aqui * 0.50 + luz_la * 0.30);
		a = max(a, l * (0.35 + 0.45 * max(-relevo, 0.0)));
	}
	if (trincas > 2) {
		// o buraco, com o corte do vidro brilhando na borda
		float tem = smoothstep(0.35, 0.65, texture(linhas, uv).a);
		float corte = tem * (1.0 - smoothstep(0.55, 0.92, textureLod(linhas, uv, 2.6).a));
		c = (c + corte * 0.34 * (luz_aqui * vec3(0.6, 0.85, 0.75) + luz_la)) * tem;
		a = max(a, corte * 0.5) * tem;
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}
