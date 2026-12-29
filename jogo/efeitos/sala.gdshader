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

// salas com acabamento: o A da textura (ou da cor do vértice) guarda a altura, ou a lisura no piso
uniform float relevo = 0.0;   // altura das saliências, em metros. 0 desliga
uniform float brilho = 0.0;   // quanto as peças lisas brilham. 0 desliga
uniform bool chao = false;    // o A desta textura é lisura, e a sala reflete nela
uniform float reflexo = 0.0;  // quanto o piso reflete
uniform float pocas = 0.0;    // quanto do piso está molhado
uniform sampler2D espelho : source_color, filter_linear, repeat_disable, hint_default_black; // a sala vista por baixo do piso
uniform vec3 luz_solta = vec3(0.0); // para o cartaz fora do lugar: a luz calculada dele é a da parede de onde saiu
uniform int lampadas = 0;
uniform vec4 lampada[4];      // lugar e força

varying vec3 pos;
varying vec3 normal_mundo;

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
	normal_mundo = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

// inclina a normal pela altura desenhada na textura (Mikkelsen, sem tangente)
vec3 inclinar(vec3 n, sampler2D t, vec2 uv, float quanto) {
	vec3 dx = dFdx(pos);
	vec3 dy = dFdy(pos);
	float h = texture(t, uv).a;
	float hx = texture(t, uv + dFdx(uv)).a - h;
	float hy = texture(t, uv + dFdy(uv)).a - h;
	vec3 a = cross(dy, n);
	float d = dot(dx, a);
	return normalize(abs(d) * n - sign(d) * quanto * (hx * a + hy * cross(n, dx)));
}

// o que o espelho mostra neste ponto da tela, borrado
vec3 refletir(vec2 uv, vec2 borra) {
	vec3 s = texture(espelho, uv).rgb * 2.0;
	s += texture(espelho, uv + borra * vec2(0.9, 0.5)).rgb + texture(espelho, uv - borra * vec2(0.9, 0.5)).rgb;
	s += texture(espelho, uv + borra * vec2(-0.5, 1.3)).rgb + texture(espelho, uv - borra * vec2(-0.5, 1.3)).rgb;
	s += texture(espelho, uv + borra * vec2(0.2, 2.4)).rgb + texture(espelho, uv - borra * vec2(0.2, 2.4)).rgb;
	return s / 8.0;
}

// o lightmap guarda (luz / 8) elevado a 1/4, para não faltar detalhe no escuro
vec3 ler(sampler2D t, vec2 uv) {
	vec3 v = texture(t, uv).rgb;
	v *= v;
	return v * v * 8.0;
}

void fragment() {
	bool no_espelho = CAMERA_POSITION_WORLD.y < 0.0;
	if (no_espelho && pos.y < 0.004) {
		discard; // a câmera do reflexo fica embaixo do piso
	}
	float liso = COLOR.a;
	vec3 c = pow(COLOR.rgb, vec3(1.0 / 2.2)); // o Godot já entrega a cor do vértice convertida uma vez a mais
	if (usa_textura) {
		c = texture(cor_tex, UV).rgb;
	} else {
		vec3 p = pow(abs(normalize(cross(dFdx(pos), dFdy(pos)))) + 0.001, vec3(4.0));
		p /= p.x + p.y + p.z;
		float s = manchas(pos.zy * 0.55) * p.x + manchas(pos.xz * 0.55) * p.y + manchas(pos.xy * 0.55) * p.z;
		c *= mix(0.42, 1.12, smoothstep(0.25, 0.75, s));
	}
	vec3 direta = luz_solta.r > 0.0 ? luz_solta : ler(luz_base, UV2);
	vec3 lustre = vec3(0.0);
	vec3 olho = normalize(CAMERA_POSITION_WORLD - pos);
	vec3 n = normalize(cross(dFdx(pos), dFdy(pos)));
	n *= dot(n, olho) < 0.0 ? -1.0 : 1.0;
	vec3 nr = n;
	float molhado = 0.0;
	if (!no_espelho && (relevo > 0.0 || brilho > 0.0)) {
		if (usa_textura) {
			liso = chao ? texture(cor_tex, UV).a : 0.12;
			if (relevo > 0.0) { nr = inclinar(n, cor_tex, UV, chao ? relevo * 0.3 : relevo); }
			if (chao && pocas > 0.0) {
				molhado = smoothstep(0.55, 0.60, manchas(pos.xz * 0.31 + vec2(0.37, 0.11)) + 0.06 * liso) * pocas;
				liso = mix(liso, 1.0, molhado);
				nr = normalize(mix(nr, n, molhado));
				c *= 1.0 - 0.45 * molhado;
			}
		} else {
			vec3 s = normalize(normal_mundo);
			nr = s * (dot(s, olho) < 0.0 ? -1.0 : 1.0);
		}
		float plana = 0.0001;
		float virada = 0.0001;
		float ponto = 0.0;
		float dura = mix(6.0, 140.0, liso * liso);
		for (int i = 0; i < lampadas; i++) {
			vec3 raio = lampada[i].xyz - pos;
			float d2 = max(dist2(raio), 0.05);
			raio /= sqrt(d2);
			float w = lampada[i].w / d2;
			plana += w * (0.22 + max(dot(usa_textura ? n : nr, raio), 0.0));
			virada += w * (0.22 + max(dot(nr, raio), 0.0));
			ponto += w * pow(max(dot(nr, normalize(raio + olho)), 0.0), dura);
		}
		if (usa_textura) { direta *= clamp(virada / plana, 0.25, 2.2); }
		lustre = direta * min(ponto / plana, 6.0) * liso * liso * brilho; // na sombra a luz calculada é pouca, e o lustre some junto
	}
	vec3 l = direta * forca_base + vec3(0.35, 0.4, 0.6) * ambiente;
	if (forca_e > 0.0) { l += ler(luz_e, UV2) * forca_e; }
	if (forca_d > 0.0) { l += ler(luz_d, UV2) * forca_d; }
	for (int i = 0; i < vultos; i++) {
		l *= sombra_do_vulto(pos, vulto_pe[i], vulto_cabeca[i], vulto_luz[i].xyz);
	}
	l = pow(l, vec3(contraste));
	vec3 cor = (c * l + c * emissao * forca_base + lustre * forca_base) * exposicao;
	if (chao && reflexo > 0.0 && !no_espelho) {
		float raso = pow(1.0 - max(dot(n, olho), 0.0), 2.0);
		vec2 uv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + (nr.xz - n.xz) * 0.10;
		vec3 r = refletir(uv, vec2(0.0035, 0.006) * mix(1.6, 0.35, molhado));
		cor += r * mix(0.28, 1.1, raso) * liso * liso * reflexo * mix(1.0, 1.7, molhado);
	}
	ALBEDO = cor;
}
