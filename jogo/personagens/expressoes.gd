class_name Expressoes
## As caras de cada personagem. No jogo todos usam a neutra e encaram o jogador, e no bote usam a MASCARA.
## As outras da Lily são rascunho e não aparecem. O olho pesado de cada lugar vem de "palp", na pose.
## Tudo é somado à pose do corpo. "sobr" vale para os dois lados; "sobrE" e "sobrD" somam só de um.
##   sobr: x sobe, y inclina (positivo = brava, negativo = triste), z aproxima do meio
##   palp: x fecha a de cima, y inclina (positivo = brava)      palp2: x negativo sobe a de baixo
##   orelha: x negativo deita para trás, y negativo abre para fora
##   boca, cabeca e olhos: graus, como nas poses                sorriso e rosnado: 0 a 1 (negativo inverte)
##   iris e pupila: tamanho                                     segue: quanto o olho persegue o jogador (0 a 1)

const PADRAO := {
	"sobr": Vector3.ZERO, "sobrE": Vector3.ZERO, "sobrD": Vector3.ZERO, "palp": Vector3.ZERO, "palpE": Vector3.ZERO, "palpD": Vector3.ZERO, "palp2": Vector3.ZERO,
	"orelha": Vector3.ZERO, "orelhaE": Vector3.ZERO, "orelhaD": Vector3.ZERO, "boca": Vector3.ZERO, "cabeca": Vector3.ZERO, "olhos": Vector3.ZERO,
	"sorriso": 0.0, "rosnado": 0.0, "iris": 1.0, "pupila": 1.0, "segue": 1.0,
}
## A cara do bote, igual para todos: uma máscara. Olho aberto e fixo, nada franze.
const MASCARA := {"palp": Vector3(3, 0, 0), "palp2": Vector3(-6, 0, 0), "segue": 0.0}
const CARAS := {
	"lily": {
		&"neutro": {"boca": Vector3(-9, 0, 0), "palp": Vector3(9, 5, 0), "palpE": Vector3(7, 0, 0), "sobr": Vector3(-6, 6, 0)},
		&"curioso": {
			"sobrE": Vector3(13, -6, 0), "sobrD": Vector3(-5, 9, 1), "palpE": Vector3(-9, 0, 0), "palpD": Vector3(11, 4, 0), "palp2": Vector3(-4, 0, 0),
			"orelhaE": Vector3(10, 8, 0), "orelhaD": Vector3(-14, -10, 0), "cabeca": Vector3(-2, 9, 0), "boca": Vector3(-10, 0, 0), "pupila": 1.35},
		&"bravo": {
			"sobr": Vector3(-13, 22, 3), "palp": Vector3(9, 17, 0), "palp2": Vector3(-15, 0, 0), "orelha": Vector3(-28, -16, 0),
			"cabeca": Vector3(1, 0, 0), "boca": Vector3(-3, 0, 0), "rosnado": 1.0, "pupila": 0.65},
		&"sorriso": { ## falso: a boca sorri, o olho não
			"sobr": Vector3(9, -3, 0), "palp": Vector3(-9, 0, 0), "orelha": Vector3(4, 4, 0), "boca": Vector3(-4, 0, 0), "sorriso": 1.0, "pupila": 0.55},
		&"vazio": { ## desligada: olha para o nada
			"sobr": Vector3(1, -13, 0), "palp": Vector3(24, -7, 0), "palpD": Vector3(6, 0, 0), "orelha": Vector3(-8, -16, 0), "cabeca": Vector3(0, 5, 0),
			"olhos": Vector3(3, 0, 5), "sorriso": -0.55, "pupila": 1.7, "segue": 0.0},
	},
	"lola": {&"neutro": {"palp": Vector3(10, -4, 0), "palpD": Vector3(9, 0, 0), "sobr": Vector3(-5, -4, 0)}},
	"kiki": {&"neutro": {"palp": Vector3(4, 0, 0), "palpE": Vector3(14, 0, 0), "sobrE": Vector3(-6, 5, 0), "boca": Vector3(4, 0, 0)}},
	"cao": {&"neutro": {"palp": Vector3(12, 0, 0), "sobr": Vector3(-7, 2, 0), "palpD": Vector3(4, 0, 0)}},
	"ed": {&"neutro": {"palpE": Vector3(30, -3, 0)}}, ## olho meio caído
	"coruja": {&"neutro": {"palp": Vector3(-14, 0, 0)}},
}


## Cara completa, com o que não foi dito no padrão. Quem ainda não tem a cara pedida fica na neutra.
static func cara(id: String, nome: StringName) -> Dictionary:
	var c := PADRAO.duplicate()
	if nome == &"susto":
		c.merge(MASCARA, true)
		if id == "coruja":
			c.palp = Vector3(-14, 0, 0)
		return c
	var dele: Dictionary = CARAS.get(id, {})
	c.merge(dele.get(nome, dele.get(&"neutro", {})), true)
	return c
