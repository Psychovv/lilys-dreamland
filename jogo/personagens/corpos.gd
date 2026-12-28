class_name Corpos
## Proporções e desgaste de cada personagem, aplicados por cima do modelo quando o jogo abre (Animatronico._encorpar).
## Para voltar ao modelo original, é só esvaziar a entrada dele.
##   largo: tronco e quadril        membros: braços e pernas        cabeca: tamanho da cabeça
##   pescoco: metros que a cabeça sobe. Com "gola" (a cor), o pescoço ganha uma capa de plástico, em dois gomos
##   ombro: metros que cada ombro cai (E, D)
##   desbota: 0 a 1, tira a cor viva de brinquedo novo
##   furos: junta -> [Vector4(x, y, z, raio)], em metros a partir da junta (y para cima, z para a frente). O osso de metal aparece por dentro

const CORPOS := {
	"lily": {"largo": 1.16, "membros": 1.14, "cabeca": 1.10, "pescoco": 0.10, "gola": Color8(222, 196, 192), "ombro": Vector2(0.0, 0.022), "desbota": 0.28, "furos": {
		"antebracoE": [Vector4(-0.02, -0.12, 0.06, 0.055)], "coxaD": [Vector4(0.05, -0.20, 0.08, 0.05)], "tronco": [Vector4(0.15, 0.12, 0.05, 0.05)]}},
	"lola": {"largo": 1.15, "membros": 1.14, "cabeca": 1.10, "pescoco": 0.02, "gola": Color8(222, 196, 192), "ombro": Vector2(0.026, 0.0), "desbota": 0.28, "furos": {
		"antebracoD": [Vector4(0.03, -0.11, 0.05, 0.07), Vector4(0.03, -0.17, 0.03, 0.06)], "tronco": [Vector4(-0.13, 0.36, 0.08, 0.05)], "canelaE": [Vector4(0.0, -0.10, 0.10, 0.055)]}},
	"kiki": {"largo": 1.18, "membros": 1.16, "cabeca": 1.08, "ombro": Vector2(0.0, 0.028), "desbota": 0.18, "furos": {
		"antebracoE": [Vector4(-0.02, -0.12, 0.05, 0.065)], "tronco": [Vector4(0.14, 0.30, 0.07, 0.05)], "canelaD": [Vector4(0.0, -0.12, 0.10, 0.06)]}},
	"cao": {"largo": 1.20, "membros": 1.18, "cabeca": 1.10, "pescoco": 0.02, "gola": Color8(154, 80, 40), "ombro": Vector2(0.02, 0.0), "desbota": 0.18, "furos": {
		"antebracoE": [Vector4(-0.02, -0.12, 0.06, 0.06)], "tronco": [Vector4(-0.15, 0.14, 0.06, 0.055)], "coxaD": [Vector4(0.0, -0.18, 0.10, 0.05)]}},
	"ed": {"largo": 1.14, "membros": 1.10, "cabeca": 1.06, "ombro": Vector2(0.0, 0.0), "desbota": 0.15},
}
