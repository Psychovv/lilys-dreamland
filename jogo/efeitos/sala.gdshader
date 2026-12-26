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

varying vec3 pos;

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
		float s = texture(sujeira, pos.zy * 0.55).r * p.x + texture(sujeira, pos.xz * 0.55).r * p.y + texture(sujeira, pos.xy * 0.55).r * p.z;
		c *= mix(0.42, 1.12, smoothstep(0.25, 0.75, s));
	}
	vec3 l = ler(luz_base, UV2) * forca_base + vec3(0.35, 0.4, 0.6) * ambiente;
	if (forca_e > 0.0) { l += ler(luz_e, UV2) * forca_e; }
	if (forca_d > 0.0) { l += ler(luz_d, UV2) * forca_d; }
	l = pow(l, vec3(contraste));
	ALBEDO = (c * l + c * emissao * forca_base) * exposicao;
}
