// Pele dos bonecos. A cara de 3D em tempo real vem de peça limpa, clara por igual e com brilho de plástico.
// Aqui a sombra das dobras (calculada no Blender, canal R da textura orm) pesa também na luz direta,
// a mesma sujeira das paredes cobre o corpo e o brilho quase some.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "res://efeitos/chapa.gdshaderinc"

uniform sampler2D cor_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D sujeira : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float dobras = 0.70;  // quanto a sombra das dobras escurece, 0 a 1
uniform float encardido = 0.55; // 0 é novo de fábrica
uniform float claro = 0.72;   // teto do branco: nada no corpo é mais claro que isto

uniform float desbota = 0.0;   // 1 tira toda a cor viva
uniform float ouro = 0.0;      // 1 troca toda a cor por dourado velho
uniform vec4 furos[3];        // rasgos: centro (na peça) e raio. O metal de dentro não é cortado

varying vec3 p;
varying vec3 n;

void vertex() {
	p = VERTEX;
	n = NORMAL;
	VERTEX = atras_da_chapa(VERTEX, MODEL_MATRIX);
}

void fragment() {
	vec3 orm = texture(orm_tex, UV).rgb;
	vec3 e = pow(abs(n) + 0.001, vec3(4.0));
	e /= e.x + e.y + e.z;
	float s = texture(sujeira, p.zy * 1.7).r * e.x + texture(sujeira, p.xz * 1.7).r * e.y + texture(sujeira, p.xy * 1.7).r * e.z;
	s = smoothstep(0.25, 0.75, s);
	// rasgos no plástico, com a borda irregular e queimada. Dentro da peça oca, quase preto
	float corte = 1.0;
	for (int i = 0; i < 3; i++) {
		if (furos[i].w > 0.0) {
			vec3 q = p - furos[i].xyz;
			corte = min(corte, length(q) - furos[i].w * (0.55 + 0.75 * s + 0.12 * sin(q.y * 160.0 + q.x * 90.0)));
		}
	}
	float couro = 1.0 - smoothstep(0.25, 0.4, orm.b);
	if (corte < 0.0 && couro > 0.5) {
		discard;
	}
	float dobra = mix(1.0, smoothstep(0.0, 0.70, orm.r), dobras);
	vec3 c = texture(cor_tex, UV).rgb * claro;
	// a sujeira junta onde a luz não chega
	c *= mix(vec3(1.0), vec3(0.50, 0.44, 0.36), encardido * (1.0 - s) * mix(1.0, 0.6, dobra));
	// cor de brinquedo novo perde a força; quanto mais viva, mais perde
	float cinza = dot(c, vec3(0.35, 0.5, 0.15));
	float viva = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	c = mix(c, vec3(cinza) * vec3(1.05, 0.97, 0.86), clamp(desbota * (0.7 + viva * 1.6), 0.0, 0.85));
	c = mix(c, vec3(0.92, 0.60, 0.15) * (0.10 + 0.95 * cinza) * (0.55 + 0.45 * s), ouro);
	c *= mix(1.0, mix(0.12, 1.0, smoothstep(0.0, 0.016, corte)), couro);
	if (!FRONT_FACING) {
		c = vec3(0.045, 0.038, 0.034) * (0.4 + s);
	}
	ALBEDO = c * dobra;
	ROUGHNESS = clamp(orm.g + 0.22 + 0.2 * (1.0 - s), 0.0, 1.0);
	METALLIC = orm.b;
	SPECULAR = 0.22;
	AO = orm.r;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
}
