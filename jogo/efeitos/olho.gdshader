// Olho de vidro: íris com fibras e fundo, córnea molhada, veias finas e a sombra da pálpebra.
// Tudo é desenhado pelo ângulo em relação à frente (+Z do modelo).
shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://efeitos/chapa.gdshaderinc"

uniform vec3 iris : source_color = vec3(0.15, 0.5, 0.85);
uniform float tamanho = 1.0;      // 1 = normal, 0.4 = íris pequena (susto)
uniform float pupila = 1.0;       // 1 = normal, menor = alfinete, maior = dilatada
uniform float brilho = 0.0;       // olhos acesos no escuro
uniform vec3 cor_brilho : source_color = vec3(1.0, 0.95, 0.85);
uniform float apagado = 0.0;      // 1 = visto pela câmera: o globo quase some no escuro
uniform float oco = 0.0;          // 1 = órbita vazia, só com um ponto branco no meio
uniform float silhueta = 0.0;     // 1 = sem reflexo nenhum, só o contorno do boneco
uniform float velho = 0.0;        // 0 = limpo, 1 = amarelado e cheio de veias
varying vec3 dir;
varying vec3 olhar; // direção da câmera, nas coordenadas do olho

float acaso(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float onda(float x) { float i = floor(x); return mix(acaso(i), acaso(i + 1.0), smoothstep(0.0, 1.0, x - i)); }

void vertex() {
	dir = VERTEX;
	olhar = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;
	VERTEX = atras_da_chapa(VERTEX, MODEL_MATRIX);
}

void fragment() {
	vec3 d = normalize(dir);
	vec3 o = normalize(olhar);
	// a íris fica um pouco atrás da córnea: desliza conforme o lado de onde se olha
	vec3 di = normalize(d - (o - d * dot(o, d)) * 0.10 * smoothstep(0.75, 0.2, acos(clamp(d.z, -1.0, 1.0)) / tamanho));
	float a = acos(clamp(di.z, -1.0, 1.0)) / tamanho;
	float w = fwidth(a) + 0.012;
	float volta = atan(di.y, di.x) / TAU + 0.5;
	float f1 = onda(mod(volta * 90.0, 90.0)) * step(volta * 90.0, 89.0);
	float f2 = onda(mod(volta * 34.0 + 7.0, 34.0));
	float t = clamp((a - 0.25) / 0.37, 0.0, 1.0); // 0 na pupila, 1 na borda
	// branco: mais escuro embaixo da pálpebra e nas laterais, com veias que somem perto da íris
	float g = acos(clamp(d.z, -1.0, 1.0));
	vec3 branco = mix(vec3(0.62, 0.57, 0.50), vec3(0.60, 0.50, 0.34), velho * 0.75);
	float ang = atan(d.y, d.x);
	float veia = pow(1.0 - abs(sin(ang * 7.0 + sin(g * 9.0 + ang * 3.0) * 0.55 + sin(g * 23.0) * 0.18)), 14.0);
	branco = mix(branco, vec3(0.50, 0.13, 0.10), veia * smoothstep(0.62, 1.25, g) * (0.30 + 0.45 * velho));
	branco = mix(branco, vec3(0.40, 0.25, 0.23), smoothstep(0.80, 1.45, g) * 0.75);
	branco *= mix(1.0, 0.34, smoothstep(0.12, 0.72, d.y));
	// íris: anel claro perto da pupila, fibras e contorno escuro
	vec3 ir = iris * mix(1.55, 0.72, smoothstep(0.15, 0.85, t));
	ir *= 0.62 + 0.55 * f1 * (0.5 + 0.5 * f2) + 0.25 * f2;
	ir = mix(ir, iris * 1.5 + vec3(0.09, 0.07, 0.02), (1.0 - smoothstep(0.05, 0.42, t + f1 * 0.18)) * 0.6);
	ir = mix(ir, iris * 0.10, smoothstep(0.72, 0.98, t));
	ir *= mix(1.15, 0.55, smoothstep(-0.25, 0.42, d.y / max(tamanho, 0.3)));
	vec3 c = mix(ir, branco, smoothstep(0.62 - w, 0.62 + w * 1.6, a));
	float furo = 1.0 - smoothstep(0.26 * pupila - w, 0.26 * pupila + w, a);
	c = mix(c, vec3(0.003), furo);
	c *= mix(0.80, 0.10, apagado);
	c = mix(c, vec3(dot(c, vec3(0.333))), 0.35 * apagado);
	c *= 1.0 - oco;
	ALBEDO = c;
	ROUGHNESS = 0.06;
	SPECULAR = mix(0.75, 0.3, apagado) * (1.0 - oco);
	// reflexos fixos, para o olho nunca ficar "morto" no escuro: uma janela em cima e um ponto embaixo
	float k = mix(0.75, 1.0, tamanho);
	vec2 q = (d.xy - vec2(-0.20, 0.25) * k) / vec2(0.080, 0.068);
	float ponto = (1.0 - smoothstep(0.75, 1.0, length(q))) * step(0.0, d.z);
	vec2 q2 = (d.xy - vec2(0.17, -0.19) * k) / 0.040;
	ponto += 0.35 * (1.0 - apagado) * (1.0 - smoothstep(0.5, 1.0, length(q2))) * step(0.0, d.z);
	ponto = mix(ponto, 1.6 * (1.0 - smoothstep(0.07, 0.13, g)), oco);
	ponto *= 1.0 - silhueta;
	EMISSION = c * 0.035 * (1.0 - apagado) + vec3(0.92, 0.95, 1.0) * ponto * mix(0.42, 0.62, apagado) + cor_brilho * brilho * (1.0 - smoothstep(0.0, 1.0, abs(a - 0.36) / 0.34)) * (1.0 - furo);
}
