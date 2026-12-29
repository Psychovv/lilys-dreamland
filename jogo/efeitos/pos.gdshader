shader_type canvas_item;
// Acabamento da imagem. Tira a cara de 3D em tempo real e deixa com jeito de imagem renderizada antes,
// guardada com pouca qualidade e vista num monitor velho. Na ordem:
//   panorama   as bordas esticam na vertical, como a sala do FNaF
//   lente      na câmera a imagem é mole, de lente barata; fora dela, um leve contraste com a vizinhança
//   halo       a luz forte vaza em volta
//   cor        borrada como em imagem comprimida, quase sem saturação, sombras frias
//   tons       poucos degraus de claro e escuro, com o grão disfarçando
//   exposição  a câmera enxerga mal: o escuro some e o claro não passa de um teto
//   monitor    linhas, faixa rolando, chiado (só com `camera`)
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float camera = 0.0;    // 1 quando está no monitor
uniform float falha = 0.0; // 1: a câmera ficou sem sinal
uniform float chiado = 0.0;    // 0 a 1
uniform float escuro = 0.0;    // 0 a 1
uniform float vermelho = 0.0;
uniform float abafado = 0.0;   // 0 a 1: falta de ar. A vista embaça, ondula e fecha nas bordas
uniform float panorama = 0.16; // 0 desliga
uniform float saturacao = 0.62;
uniform float grao = 0.05;
uniform float vinheta = 0.85;
uniform float desvio = 0.0010;
uniform float claridade = 0.96; // menor que 1 abre as sombras
uniform float negro = 0.012;    // tudo abaixo disto vira preto
uniform float tons = 40.0;      // degraus de luz
uniform float lente = 1.3;      // borrão da câmera, em linhas de uma imagem de 600
uniform float escuridao = 1.28; // da câmera: maior fecha mais as sombras
uniform float pronta = 0.0;     // 1: a câmera mostra foto pré-renderizada, que já vem com os tons certos
uniform float teto = 0.66;      // da câmera: o branco mais claro
uniform float estatica = 0.060; // véu de chiado sempre por cima da câmera
// borrão do susto, em volta do rosto: quanto ele girou, andou e cresceu desde o quadro anterior (noite/susto.gd)
uniform vec2 borra_centro = vec2(0.5);
uniform vec2 borra_anda = vec2(0.0);
uniform float borra_giro = 0.0; // radianos
uniform float borra_zoom = 0.0;

float r(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
// a imagem borrada em disco: sem isso a borda dos bonecos fica recortada, com cara de 3D
vec3 mole(vec2 uv, vec2 ponto, float raio) {
	vec2 e = vec2(ponto.x / ponto.y, 1.0) * raio / 600.0;
	vec3 s = textureLod(tela, uv, 0.0).rgb * 2.0;
	s += textureLod(tela, uv + e * vec2(0.92, 0.38), 0.0).rgb + textureLod(tela, uv - e * vec2(0.92, 0.38), 0.0).rgb;
	s += textureLod(tela, uv + e * vec2(-0.38, 0.92), 0.0).rgb + textureLod(tela, uv - e * vec2(-0.38, 0.92), 0.0).rgb;
	return s / 6.0;
}
float luma(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
vec3 em_movimento(vec2 uv, vec2 ponto) {
	float larga = ponto.y / ponto.x;
	vec2 q = (uv - borra_centro) * vec2(larga, 1.0);
	vec3 s = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float k = float(i) / 11.0 - 0.5;
		float a = borra_giro * k;
		vec2 g = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a)) * (1.0 + borra_zoom * k);
		s += textureLod(tela, borra_centro + g / vec2(larga, 1.0) + borra_anda * k, 0.0).rgb;
	}
	return s / 12.0;
}

void fragment() {
	vec2 d = SCREEN_UV - 0.5;
	// panorama: quanto mais longe do meio na horizontal, mais a coluna estica na vertical
	vec2 uv = vec2(SCREEN_UV.x, 0.5 + d.y * (1.0 - panorama * 4.0 * d.x * d.x));
	uv += (uv - 0.5) * dot(d, d) * 0.05 * camera; // vidro do monitor
	float t = floor(TIME * 24.0);
	float linha = floor(uv.y * 40.0);
	float pulo = step(0.985, r(vec2(linha, t))) * (0.25 * chiado + 0.008 * camera);
	uv.x += pulo * (r(vec2(t, linha)) - 0.5);

	uv += abafado * vec2(sin(uv.y * 7.0 + TIME * 1.1), cos(uv.x * 6.0 + TIME * 0.9)) * 0.006;

	// caindo, a imagem rasga em faixas e escorrega antes de sumir
	uv.x += falha * (r(vec2(floor(uv.y * 14.0), t)) - 0.5) * 0.5;
	uv.y = mix(uv.y, fract(uv.y + falha * 0.7), step(0.02, falha));

	float k = desvio * (1.0 + camera * 1.2 + chiado * 9.0 + vermelho * 5.0) * 3.0;
	vec3 c = textureLod(tela, uv, 0.0).rgb;
	c.r = textureLod(tela, uv + d * k, 0.0).r;
	c.b = textureLod(tela, uv - d * k, 0.0).b;
	c = mix(c, mole(uv, SCREEN_PIXEL_SIZE, lente), camera);
	c = mix(c, mole(uv, SCREEN_PIXEL_SIZE, 9.0) * 0.5 + textureLod(tela, uv, 3.0).rgb * 0.5, abafado * 0.9);
	vec3 perto = textureLod(tela, uv, 1.6).rgb;
	if (abs(borra_giro) + abs(borra_zoom) + abs(borra_anda.x) + abs(borra_anda.y) > 0.004) {
		c = em_movimento(uv, SCREEN_PIXEL_SIZE);
		perto = c;
	}
	vec3 longe = textureLod(tela, uv, 4.5).rgb;

	float l = luma(c);
	float lp = luma(perto);
	float ll = luma(longe);
	float claro = l + ((l - lp) * 0.30 + (lp - ll) * 0.22) * (1.0 - camera);
	claro = max(claro, 0.0) + max(ll - 0.30, 0.0) * 0.35;
	// a cor vem da versão borrada, como em imagem comprimida
	vec3 cor = mix(c, perto, 0.75);
	cor = cor / max(luma(cor), 0.004);
	float s = saturacao * mix(1.0, 0.62, camera) * smoothstep(0.0, 0.10, claro);
	cor = mix(vec3(1.0), min(cor, vec3(3.2)), s);
	cor *= mix(vec3(0.84, 0.95, 1.16), mix(vec3(1.03, 1.0, 0.94), vec3(0.96, 1.02, 0.98), camera), smoothstep(0.02, 0.38, claro));

	float corte = negro * (1.0 - pronta);
	claro = pow(max(claro - corte, 0.0) / (1.0 - corte), claridade);
	// a câmera: joelho macio nas luzes e sombras fechadas
	float foto = pow(claro, mix(escuridao, 1.0, pronta)) * mix(1.75, 1.7, pronta);
	float alto = mix(teto, 0.9, pronta);
	foto = alto * (1.0 - exp(-foto / alto));
	claro = mix(claro, foto, camera);
	float n = r(floor(FRAGCOORD.xy / 1.5) + t * 3.0) - 0.5;
	float raiz = sqrt(claro);
	raiz = floor(raiz * tons + 0.5 + n * 0.9) / tons;
	claro = raiz * raiz;
	c = claro * cor;

	// monitor
	c *= 1.0 - camera * 0.15 * (0.5 + 0.5 * sin(FRAGCOORD.y * 2.1));
	float faixa = smoothstep(0.10, 0.0, abs(fract(uv.y - TIME * 0.09) - 0.5));
	c += faixa * 0.022 * camera;
	float risco = r(vec2(floor(FRAGCOORD.x / 5.0), floor(FRAGCOORD.y / 1.6)) + t * 5.0); // chiado deitado, de fita
	c += (risco - 0.5) * camera * 0.045 * (0.6 + 0.8 * r(vec2(t, 3.0)));
	// véu de estática: ganho alto de câmera no escuro. Soma no preto e quase some no claro
	float ve = r(floor(FRAGCOORD.xy / vec2(3.0, 2.0)) + t * 11.0);
	float onda = 0.65 + 0.35 * sin(TIME * 1.7) * sin(TIME * 0.61 + 1.0);
	c += vec3(0.90, 1.0, 0.95) * ve * ve * estatica * onda * camera * (1.0 - smoothstep(0.0, 0.5, claro) * 0.7);
	c = mix(c, vec3(r(floor(FRAGCOORD.xy / vec2(3.5, 2.0)) + t * 5.0)) * 0.6, clamp(chiado, 0.0, 1.0));
	// sem sinal: tela morta, com chuvisco fraco, umas linhas claras e uma barra subindo
	float fita = r(vec2(floor(FRAGCOORD.x / 9.0), floor(FRAGCOORD.y / 2.0)) + t * 7.0);
	float morta = 0.020 + 0.10 * fita * fita * fita + 0.16 * step(0.988, r(vec2(floor(uv.y * 90.0), t))) * fita;
	morta += 0.05 * smoothstep(0.16, 0.0, abs(fract(SCREEN_UV.y + TIME * 0.35) - 0.5));
	c = mix(c, vec3(0.86, 0.95, 1.0) * morta, smoothstep(0.35, 1.0, falha));
	c += n * grao;
	c = mix(c, c * vec3(1.35, 0.35, 0.35), vermelho);
	c *= 1.0 - smoothstep(0.16, 0.92, length(d * vec2(1.0, 0.92)) * 1.28) * vinheta;
	c *= 1.0 - abafado * (0.25 + 0.12 * sin(TIME * 2.1)) * smoothstep(0.05, 0.6, length(d)) * 2.2;
	c *= 1.0 - escuro;
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}
