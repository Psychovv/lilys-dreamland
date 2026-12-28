// Quem se inclina para dentro do escritório e a porta (ou a grade) que fecha.
// Em vez de o boneco dar um passo para trás, cada ponto que passou da chapa vai para trás dela na linha do olhar do
// jogador: na tela fica no mesmo lugar, e a chapa cobre. A conta igual em GDScript está em Animatronico.atras_da_chapa().
uniform vec4 chapa = vec4(0.0);  // direção que sai do escritório e distância do plano. Zero: porta aberta
uniform vec3 jogador = vec3(0.0);

vec3 atras_da_chapa(vec3 v, mat4 modelo) {
	if (dot(chapa.xyz, chapa.xyz) < 0.5) {
		return v;
	}
	vec3 m = (modelo * vec4(v, 1.0)).xyz;
	float d = dot(m, chapa.xyz) - chapa.w;
	if (d >= 0.35) {
		return v;
	}
	float novo = mix(0.05, 0.35, clamp((d + 1.2) / 1.55, 0.0, 1.0));
	float olho = dot(jogador, chapa.xyz) - chapa.w;
	m = jogador + (m - jogador) * (novo - olho) / max(d - olho, 0.05);
	return (inverse(modelo) * vec4(m, 1.0)).xyz;
}
