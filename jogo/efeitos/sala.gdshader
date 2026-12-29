// Superfície das salas: cor (textura ou vértice) x iluminação pré-calculada no Blender.
// As luzes são somadas aqui, então dá para acender, apagar e piscar cada grupo.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D cor_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform bool usa_textura = false;
uniform float emissao = 0.0;
uniform sampler2D luz_base : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D luz_e : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D luz_d : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D sujeira : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float forca_base = 1.0;
uniform float forca_e = 0.0;
uniform float forca_d = 0.0;
uniform float ambiente = 0.0;
uniform float exposicao = 1.0;
uniform float contraste = 0.68; // menor que 1 clareia as sombras sem estourar as lâmpadas

// quem está na sala, como cápsulas dos pés à cabeça: é o que faz a sombra deles cair na parede e no chão
uniform int vultos = 0;
uniform vec4 vulto_pe[4];     // lugar e raio
uniform vec4 vulto_cabeca[4]; // lugar e força
uniform vec4 vulto_luz[4];    // de onde vem a luz dele

varying vec3 pos;

float dist2(vec3 a) { return dot(a, a); }

// quanto da luz chega em `q` passando pela cápsula: 1 livre, 0 tapada. Mais longe do corpo, mais macia
float sombra_do_vulto(vec3 q, vec4 pe, vec4 cabeca, vec3 luz) {
	vec3 eixo = cabeca.xyz - pe.xyz;
	vec3 raio = luz - q;
	vec3 w = q - pe.xyz;
	float a = max(dist2(eixo), 0.0001);
	float b = dot(eixo, raio);
	float c = max(dist2(raio), 0.0001);
	float d = dot(eixo, w);
	float e = dot(raio, w);
	float s = clamp((d * c - b * e) / max(a * c - b * b, 0.0001), 0.0, 1.0); // no corpo
	float t = clamp((s * b - e) / c, 0.0, 1.0);                               // no caminho da luz
	s = clamp((t * b + d) / a, 0.0, 1.0);
	float perto = sqrt(dist2(q + raio * t - pe.xyz - eixo * s));
	float macio = 0.06 + 0.16 * t * sqrt(c);
	float direta = 1.0 - smoothstep(pe.w - macio, pe.w + macio, perto);
	// e a sombra de contato, de quem está encostado
	float s2 = clamp(d / a, 0.0, 1.0);
	float encosta = 1.0 - smoothstep(pe.w * 0.6, pe.w * 3.2, sqrt(dist2(w - eixo * s2)));
	return 1.0 - max(direta * 0.80, encosta * 0.55) * cabeca.w;
}

// a textura de sujeira não emenda: espelhada a cada volta, a emenda some
float manchas(vec2 q) { return texture(sujeira, 1.0 - abs(mod(q, 2.0) - 1.0)).r; }

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// o lightmap guarda (luz / 8) elevado a 1/4, para não faltar detalhe no escuro
vec3 ler(sampler2D t, vec2 uv) {
	vec3 v = texture(t, uv).rgb;
	v *= v;
	return v * v * 8.0;
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.0 / 2.2)); // o Godot já entrega a cor do vértice convertida uma vez a mais
	if (usa_textura) {
		c = texture(cor_tex, UV).rgb;
	} else {
		vec3 p = pow(abs(normalize(cross(dFdx(pos), dFdy(pos)))) + 0.001, vec3(4.0));
		p /= p.x + p.y + p.z;
		float s = manchas(pos.zy * 0.55) * p.x + manchas(pos.xz * 0.55) * p.y + manchas(pos.xy * 0.55) * p.z;
		c *= mix(0.42, 1.12, smoothstep(0.25, 0.75, s));
	}
	vec3 l = ler(luz_base, UV2) * forca_base + vec3(0.35, 0.4, 0.6) * ambiente;
	if (forca_e > 0.0) { l += ler(luz_e, UV2) * forca_e; }
	if (forca_d > 0.0) { l += ler(luz_d, UV2) * forca_d; }
	for (int i = 0; i < vultos; i++) {
		l *= sombra_do_vulto(pos, vulto_pe[i], vulto_cabeca[i], vulto_luz[i].xyz);
	}
	l = pow(l, vec3(contraste));
	ALBEDO = (c * l + c * emissao * forca_base) * exposicao;
}
