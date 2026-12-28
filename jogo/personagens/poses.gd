class_name Poses
## O jeito do corpo de cada personagem em cada lugar. A posição no mapa fica em dados/lugares.gd.
## baixa: quanto o corpo desce por causa das pernas dobradas.
## rosto (opcional): a cara (personagens/expressoes.gd), ou um roteiro [cara, segundos à vista, próxima cara].
## encara (opcional): quanto o rosto se vira para a câmera, de 0 a 1. O normal é 1, e aí "cabeca" é só o ajuste por cima.
## alvo (opcional): para onde o rosto e o olho apontam, um ponto da sala, em vez da câmera.
## olho (opcional): quanto o olho segue a câmera, de 0 a 1. O normal é 1, ou 0 quando tem alvo ou "encara" é 0.
## escuro (opcional): a luz da sala não pega nele, só a dele.   brilho (opcional): o olho aceso no escuro.
## tranco (opcional): o que soma na pose quando ele treme (Animatronico.tremer). A cabeça pula entre a pose e isto, sem passar pelo meio.
## luz e cor (opcionais): a luz dura que pega só nele: Vector3(graus para o lado, graus para cima, força). Lado positivo é a direita da tela.
## Ângulos das juntas em graus: x inclina para a frente, y para o lado (positivo = direita da tela), z gira. "palp" x fecha a pálpebra.

const ANDANDO := {
	"coxaE": Vector3(-22, 0, 0), "canelaE": Vector3(26, 0, 0), "peE": Vector3(-4, 0, 0),
	"coxaD": Vector3(14, 0, 0), "canelaD": Vector3(10, 0, 0), "peD": Vector3(-22, 0, 0),
}
const ENGATINHANDO := {
	"quadril": Vector3(80, 0, 0), "tronco": Vector3(4, 0, 0), "pescoco": Vector3(-14, 0, 0), "cabeca": Vector3(4, 6, 0),
	"bracoE": Vector3(-118, 6, 0), "antebracoE": Vector3(-30, 0, 0), "bracoD": Vector3(-86, -6, 0), "antebracoD": Vector3(-60, 0, 0),
	"coxaE": Vector3(-80, 0, 0), "canelaE": Vector3(80, 0, 0), "coxaD": Vector3(-90, 0, 0), "canelaD": Vector3(90, 0, 0),
}

const AGACHADA := { ## a coruja, com os joelhos dobrados
	"coxaE": Vector3(-24, -3, 0), "canelaE": Vector3(46, 0, 0), "peE": Vector3(-22, 0, 0),
	"coxaD": Vector3(-10, 5, 0), "canelaD": Vector3(34, 0, 0), "peD": Vector3(-24, 0, 0),
}

const RASTEJANDO := { ## a coruja de bruços: um braço puxa, o outro e as pernas vêm largados
	"quadril": Vector3(84, 0, 0), "tronco": Vector3(-6, 0, 0), "pescoco": Vector3(-10, 0, 0),
	"bracoE": Vector3(-172, 8, 0), "antebracoE": Vector3(-14, 0, 0), "maoE": Vector3(-20, 0, 0), "bracoD": Vector3(-40, -40, 0), "antebracoD": Vector3(-70, 0, 0),
	"coxaE": Vector3(4, 14, 0), "canelaE": Vector3(4, 0, 0), "peE": Vector3(50, 0, 0), "coxaD": Vector3(-6, -34, 0), "canelaD": Vector3(6, 40, 0), "peD": Vector3(50, 0, 0),
}

const SOLTO := {"bracoE": Vector3(-6, 8, 0), "bracoD": Vector3(-6, -8, 0)} ## para lugar que ainda não tem pose

const LUZ := Vector3(62, 34, 5.0)
const COR_LUZ := Color(0.86, 0.90, 1.0)
const LUZ_CAMERA := 1.05 ## força da luz dura de todos nas câmeras. Menor é mais escuro
const LUZ_COLADO := 1.35 ## e de quem está com o rosto colado na câmera
const FOCO_CAMERA := 25.0 ## e o facho fecha no rosto e no peito, em graus

const POSES := {
	"lily": {
		# no palco: desligada, olhando para longe. De vez em quando ("raro", em noite.gd) as duas viram para a câmera
		&"palco": {"luz": Vector3(84, 48, 3.6), "alvo": Vector3(-3.4, 1.0, 4.0), "pose": {
			"tronco": Vector3(4, 0, 0), "bracoE": Vector3(-20, 10, 0), "antebracoE": Vector3(-64, 0, 10), "bracoD": Vector3(-3, -7, 0), "antebracoD": Vector3(-10, 0, 0), "cabeca": Vector3(4, -7, 0), "palp": Vector3(12, 0, 0)}},
		# na frente da câmera, contra a luz: só o contorno
		&"salao": {"escuro": true, "luz": Vector3(152, 38, 5.5), "pose": {
			"tronco": Vector3(8, 4, 0), "cabeca": Vector3(4, 15, 0), "bracoE": Vector3(-4, 7, 0), "bracoD": Vector3(-14, -7, 0)}},
		# lá no fundo, só o olho aceso
		&"duto": {"engatinha": true, "brilho": 2.2, "luz": Vector3(-70, 15, 0.5), "pose": {"cabeca": Vector3(0, 16, 0)}},
		# cara colada na câmera do duto, metade no escuro
		&"duto2": {"engatinha": true, "luz": Vector3(104, 12, 4.5), "pose": {
			"antebracoE": Vector3(-20, 0, 0), "antebracoD": Vector3(-55, 0, 0), "cabeca": Vector3(6, -15, 0), "boca": Vector3(6, 0, 0), "palp": Vector3(6, 0, 0)}},
		&"grade": {"luz": Vector3(-35, -38, 1.4), "cor": Color(1, 0.86, 0.70), "pose": {
			"quadril": Vector3(80, 0, 0), "pescoco": Vector3(-16, 0, 0), "cabeca": Vector3(3, -12, 0), "boca": Vector3(8, 0, 0),
			"bracoE": Vector3(-138, -24, 0), "antebracoE": Vector3(-4, 0, 0), "maoE": Vector3(40, 0, 0),
			"bracoD": Vector3(-138, 24, 0), "antebracoD": Vector3(-4, 0, 0), "maoD": Vector3(40, 0, 0)}},
		&"apagao": {"pose": {
			"cabeca": Vector3(6, -14, 0), "boca": Vector3(12, 0, 0), "bracoE": Vector3(-6, 8, 0), "bracoD": Vector3(-6, -8, 0)}},
	},
	"lola": {
		&"palco": {"luz": Vector3(-84, 48, 3.6), "alvo": Vector3(3.2, 1.0, 4.0), "pose": {
			"tronco": Vector3(4, 0, 0), "bracoD": Vector3(-10, -34, 0), "antebracoD": Vector3(-40, -50, 0), "bracoE": Vector3(-14, 9, 0), "antebracoE": Vector3(-58, 0, 0), "cabeca": Vector3(4, 8, 0), "palp": Vector3(12, 0, 0), "orelhaE2": Vector3(28, 0, 0)}},
		# em pé ao lado da mesa, com a cabeça tombada
		&"salao": {"luz": Vector3(-78, 52, 4.2), "pose": {
			"tronco": Vector3(8, -4, 0), "pescoco": Vector3(6, 0, 0), "cabeca": Vector3(4, -19, 0), "bracoE": Vector3(-2, 5, 0), "bracoD": Vector3(-24, -7, 0), "antebracoD": Vector3(-30, 0, 0), "orelhaD2": Vector3(34, 0, 0)}},
		# de frente, a cabeça tombada e a boca aberta
		&"cozinha": {"luz": Vector3(78, 34, 5.0), "pose": {
			"tronco": Vector3(8, 0, 0), "cabeca": Vector3(4, 24, 0), "boca": Vector3(15, 0, 0), "orelhaE2": Vector3(26, 0, 0)}},
		# encostada na parede, metade da cara no escuro. Daqui ela vai para a porta, e treme
		&"corredor_e": {"luz": Vector3(98, 30, 4.8), "tranco": {"cabeca": Vector3(-10, -48, 26), "boca": Vector3(20, 0, 0), "pescoco": Vector3(0, -8, 0)}, "pose": {
			"quadril": Vector3(0, 3, 0), "tronco": Vector3(10, 6, 0), "pescoco": Vector3(6, 4, 0), "cabeca": Vector3(4, 16, 0), "bracoE": Vector3(-3, 6, 0), "bracoD": Vector3(-18, -6, 0), "antebracoD": Vector3(-24, 0, 0), "orelhaD2": Vector3(35, 0, 0)}},
		# metade atrás do batente, o corpo pendendo para dentro
		&"porta_e": {"luz": Vector3(62, 46, 4.2), "pose": {
			"quadril": Vector3(0, 5, 0), "tronco": Vector3(6, 13, 0), "pescoco": Vector3(0, 5, 0), "cabeca": Vector3(3, 14, 0), "palp": Vector3(7, 0, 0),
			"bracoD": Vector3(-34, -6, 0), "antebracoD": Vector3(-42, 0, 0), "bracoE": Vector3(-6, 8, 0), "boca": Vector3(4, 0, 0), "orelhaE2": Vector3(30, 0, 0)}},
	},
	"kiki": {
		# o corpo virado para outro lado e o pescoço dobrado para olhar
		&"playground": {"luz": Vector3(-82, 38, 4.2), "pose": {
			"tronco": Vector3(10, 0, 0), "pescoco": Vector3(20, -24, 0), "cabeca": Vector3(4, -16, 0), "bracoE": Vector3(-34, 10, 0), "antebracoE": Vector3(-52, 0, 0), "bracoD": Vector3(-8, -8, 0), "antebracoD": Vector3(-18, 0, 0)}},
		# passa de perfil na frente da câmera e só o olho vira
		&"playground2": {"luz": Vector3(-80, 20, 5.0), "pose": {
			"tronco": Vector3(10, 0, 0), "pescoco": Vector3(16, 10, 0), "cabeca": Vector3(6, -7, 24), "palp": Vector3(12, 0, 0), "boca": Vector3(3, 0, 0)}},
		# curvada para caber no corredor, com a cara na altura da câmera. Daqui ela vai para a porta, e treme
		&"corredor_d": {"luz": Vector3(-96, 34, 4.6), "tranco": {"cabeca": Vector3(-8, 52, -24), "boca": Vector3(20, 0, 0), "pescoco": Vector3(6, 16, 0)}, "pose": {
			"quadril": Vector3(6, 0, 0), "tronco": Vector3(16, 0, 0), "pescoco": Vector3(26, -10, 0), "cabeca": Vector3(0, -18, 0), "bracoE": Vector3(-14, 6, 0), "bracoD": Vector3(-30, -8, 0), "antebracoD": Vector3(-30, 0, 0)}},
		# estica o pescoço para dentro e procura, sem achar você
		&"porta_d": {"luz": Vector3(-60, 46, 4.2), "alvo": Vector3(-0.6, 1.2, -1.6), "pose": {
			"quadril": Vector3(2, -3, 0), "tronco": Vector3(8, -9, 0), "pescoco": Vector3(12, -22, 0), "cabeca": Vector3(4, 14, 0), "palp": Vector3(6, 0, 0),
			"bracoE": Vector3(-36, 8, 0), "antebracoE": Vector3(-44, 0, 0), "bracoD": Vector3(-6, -8, 0)}},
	},
	"cao": {
		# acena parado: a mão nunca desce
		&"sala_jogos": {"luz": Vector3(-72, 40, 3.8), "pose": {
			"bracoE": Vector3(-10, 78, 0), "antebracoE": Vector3(-6, 62, 0), "bracoD": Vector3(-5, -7, 0), "cabeca": Vector3(2, -13, 0), "palp": Vector3(8, 0, 0)}},
		# entre as mesas, no escuro: o contorno e os dois olhos
		&"salao": {"escuro": true, "brilho": 4.0, "luz": Vector3(160, 30, 2.2), "pose": {
			"bracoE": Vector3(-3, 6, 0), "bracoD": Vector3(-3, -6, 0), "cabeca": Vector3(4, 12, 0)}},
		&"corredor_e": {"luz": Vector3(92, 34, 4.4), "pose": {
			"tronco": Vector3(8, 0, 0), "bracoE": Vector3(-3, 6, 0), "bracoD": Vector3(-3, -6, 0), "cabeca": Vector3(4, 22, 0), "boca": Vector3(8, 0, 0)}},
		# de frente, no meio da porta, sem disfarçar
		&"porta_e": {"luz": Vector3(70, 48, 4.2), "pose": {
			"quadril": Vector3(4, 5, 0), "tronco": Vector3(10, 12, 0), "bracoE": Vector3(-4, 6, 0), "bracoD": Vector3(-4, -6, 0), "cabeca": Vector3(4, 18, 0), "boca": Vector3(9, 0, 0)}},
	},
	"ed": {
		# largado no chão, sentado como peça quebrada
		&"estoque": {"luz": Vector3(42, 56, 6.0), "encara": 0.0, "baixa": 0.72, "pose": {
			"quadril": Vector3(-6, 3, 0), "tronco": Vector3(20, 8, 0), "pescoco": Vector3(14, 0, 0), "cabeca": Vector3(26, 14, 0), "palp": Vector3(18, 0, 0), "bracoE": Vector3(-6, 8, 0), "antebracoE": Vector3(-10, 0, 0), "bracoD": Vector3(-30, -10, 0), "antebracoD": Vector3(-20, 0, 0), "coxaE": Vector3(-84, 8, 0), "canelaE": Vector3(6, 0, 0), "peE": Vector3(-10, 8, 0), "coxaD": Vector3(-88, -10, 0), "canelaD": Vector3(14, 0, 0), "peD": Vector3(-14, -10, 0)}},
		# levantou: a cara colada na câmera. Dá um tranco ao acordar
		&"estoque2": {"luz": Vector3(88, 24, 7.0), "tranco": {"cabeca": Vector3(-6, -50, -20), "boca": Vector3(16, 0, 0)}, "pose": {
			"tronco": Vector3(10, 0, 0), "cabeca": Vector3(6, 18, 10), "boca": Vector3(12, 0, 0)}},
		&"corredor_d": {"luz": Vector3(50, 55, 5.0), "pose": {
			"quadril": Vector3(14, 0, 0), "tronco": Vector3(16, -8, 0), "cabeca": Vector3(3, 8, 0), "boca": Vector3(22, 0, 0),
			"bracoE": Vector3(-105, 8, 0), "antebracoE": Vector3(-25, 0, 0), "bracoD": Vector3(-85, -14, 0), "antebracoD": Vector3(-40, 0, 0)}},
		&"porta_d": {"luz": Vector3(-64, 42, 4.6), "pose": {
			"quadril": Vector3(10, -4, 0), "tronco": Vector3(20, -10, 0), "cabeca": Vector3(0, -18, 0), "boca": Vector3(24, 0, 0), "bracoE": Vector3(-95, 10, 0), "antebracoE": Vector3(-30, 0, 0),
			"bracoD": Vector3(-78, -10, 0), "antebracoD": Vector3(-45, 0, 0), "coxaE": Vector3(-35, 0, 0), "canelaE": Vector3(35, 0, 0)}},
	},
	"coruja": {
		# estágios na passagem da oficina: no primeiro ela está fora da vista
		&"oficina": {"escuro": true, "luz": Vector3.ZERO, "pose": {}},
		# um brilho de olho, lá no fundo
		&"oficina2": {"escuro": true, "luz": Vector3.ZERO, "brilho": 4.0, "baixa": 0.055, "agacha": true, "pose": {"tronco": Vector3(14, 0, 0), "cabeca": Vector3(4, 12, 0)}},
		# metade da cara e a garra no batente
		&"oficina3": {"escuro": true, "brilho": 0.12, "luz": Vector3(-72, 30, 3.0), "baixa": 0.055, "agacha": true, "pose": {
			"tronco": Vector3(12, -4, 0), "cabeca": Vector3(4, -16, 0), "boca": Vector3(-4, 0, 0),
			"bracoE": Vector3(-14, 10, 0), "antebracoE": Vector3(-34, 0, 8), "bracoD": Vector3(-74, 4, 0), "antebracoD": Vector3(-30, 0, 0)}},
		# meio corpo para fora, a cabeça torta demais
		&"oficina4": {"escuro": true, "brilho": 0.3, "luz": Vector3(-66, 24, 4.0), "baixa": 0.055, "agacha": true, "pose": {
			"tronco": Vector3(26, -12, 0), "cabeca": Vector3(6, -78, 0), "boca": Vector3(8, 0, 0),
			"bracoE": Vector3(-34, 14, 0), "antebracoE": Vector3(-50, 0, 8), "bracoD": Vector3(-70, 0, 0), "antebracoD": Vector3(-36, 0, 0)}},
		# largada no chão onde a imagem voltou, com a cabeça deitada demais
		&"cozinha": {"rasteja": true, "brilho": 0.25, "luz": Vector3(-40, 68, 3.6), "pose": {"cabeca": Vector3(0, 84, 0), "boca": Vector3(10, 0, 0)}},
		&"salao": {"rasteja": true, "brilho": 0.25, "luz": Vector3(-40, 50, 5.4), "pose": {"cabeca": Vector3(-8, 104, 0)}},
		&"corredor_e": {"rasteja": true, "brilho": 0.25, "luz": Vector3(-60, 60, 4.0), "pose": {"cabeca": Vector3(0, 70, 0), "boca": Vector3(14, 0, 0)}},
		&"corredor_d": {"rasteja": true, "brilho": 0.25, "luz": Vector3(60, 60, 4.0), "pose": {"cabeca": Vector3(0, -110, 0), "boca": Vector3(14, 0, 0)}},
		# nas portas só aparece um pedaço
		# esquerda: ainda no chão, metade da cara encostada no piso e a garra já do lado de dentro
		&"porta_e": {"rasteja": true, "brilho": 0.2, "luz": Vector3(70, 40, 3.0), "pose": {"cabeca": Vector3(0, 80, 0), "boca": Vector3(12, 0, 0)}},
		# direita: subiu no batente, a cabeça desce de ponta-cabeça
		&"porta_d": {"baixa": 0.052, "agacha": true, "brilho": 0.2, "luz": Vector3(-70, 20, 3.0), "pose": {
			"tronco": Vector3(16, -30, 0), "pescoco": Vector3(0, -24, 0), "cabeca": Vector3(3, -158, 0), "boca": Vector3(12, 0, 0),
			"bracoE": Vector3(-46, 16, 0), "antebracoE": Vector3(-44, 0, 0), "bracoD": Vector3(4, 0, 0), "antebracoD": Vector3(-14, 0, 0)}},
	},
}


## Pose de um lugar: a própria, a emprestada em Lugares ("como") ou em pé com os braços soltos.
static func de(id: String, lugar: StringName) -> Dictionary:
	var p: Dictionary = POSES[id]
	return p.get(lugar, p.get(Lugares.como(id, lugar), {"pose": SOLTO}))


## Coloca o boneco no lugar, na pose certa. `camera` é usada por quem encara o jogador. Com `raro`, quem olharia para outro lado encara também.
static func colocar(b: Animatronico, id: String, lugar: StringName, no_sala: Node3D, camera: Vector3, raro := false) -> void:
	Lugares.por(b, id, lugar, no_sala, camera)
	var d := de(id, lugar)
	if raro and d.has("alvo"):
		d = d.duplicate()
		d.erase("alvo")
	b.tranco = d.get("tranco", {})
	# pernas dobradas: desce o corpo para o pé encostar no chão, sem levar a sombra junto
	var baixa := float(d.get("baixa", 0.0))
	b.global_position.y -= baixa
	b.sombra.position.y = 0.012 + baixa / b.scale.y
	var p := {}
	if d.get("anda", false):
		p.merge(ANDANDO)
	if d.get("agacha", false):
		p.merge(AGACHADA)
	if d.get("engatinha", false):
		p.merge(ENGATINHANDO)
	if d.get("rasteja", false):
		p.merge(RASTEJANDO)
	p.merge(d.pose, true)
	b.sombra.visible = not d.get("engatinha", false) and not d.get("rasteja", false) and lugar != &"grade" and not Lugares.colado(id, lugar)
	b.encarar(camera, 0.0)
	b.posar(p, true)
	b.expressao(d.get("rosto", &"neutro"), true)
	Lugares.aproximar(b, id, lugar, no_sala)
	var alvo := no_sala.to_global(d.alvo) if d.has("alvo") else camera
	b.persegue = d.get("olho", 0.0 if d.has("alvo") or d.get("encara", 1.0) <= 0.0 else 1.0)
	b.olho_acoes("brilho", d.get("brilho", 0.0))
	b.encarar(alvo, d.get("encara", 1.0))
	Lugares.aproximar(b, id, lugar, no_sala) # virar a cabeça tira o rosto do lugar


## A luz dura de cada um naquele lugar: [graus para o lado, graus para cima, força] e a cor.
static func iluminar(b: Animatronico, id: String, lugar: StringName, camera: Vector3, camada: int) -> void:
	var d := de(id, lugar)
	var l: Vector3 = d.get("luz", Vector3.ZERO if lugar == &"apagao" else LUZ)
	var na_camera := Lugares.sala(lugar) != &"escritorio"
	if na_camera:
		l.z *= LUZ_COLADO if Lugares.colado(id, lugar) else LUZ_CAMERA
	b.iluminar(camera, l, d.get("cor", COR_LUZ), camada, FOCO_CAMERA if na_camera and not d.get("rasteja", false) else 34.0)


# ------------------------------------------------------------------ susto

## Quadros do bote: distância, boca, inclinação do corpo, braços, giro da cabeça.
const BOTE := [
	[2.1, 0, 8, -10, 0], [1.45, 8, 14, -55, -5], [1.02, 20, 18, -85, 7], [0.70, 32, 20, -88, -6], [0.55, 42, 22, -86, 4],
	[0.49, 24, 22, -90, -9], [0.455, 44, 22, -84, 8], [0.50, 12, 20, -90, -3], [0.45, 38, 24, -84, -11]]
const BOCA := {"coruja": 0.8, "kiki": 0.6, "lily": 0.72, "lola": 0.85, "cao": 0.85}
const PESCOCO := {"lily": 26.0, "lola": 16.0, "cao": 16.0, "ed": 10.0}
const AVANCO := {"lily": 56.0, "kiki": 40.0, "coruja": 0.0}


## Pose do susto no instante t (segundos). Devolve também a distância até a câmera.
static func bote(id: String, t: float) -> Dictionary:
	var q: float
	if t < 0.3:
		q = t / 0.3 * 4.0
	else:
		q = 5.0 + fposmod((t - 0.3) / 0.062, 4.0)
	var i := int(q)
	var a: Array = BOTE[i]
	var b: Array = BOTE[i + 1 if i < 8 else 5]
	var f := q - i
	var v: Array[float] = []
	for k in 5:
		v.append(lerpf(a[k], b[k], f))
	var m := v[1] * float(BOCA.get(id, 1.0))
	var pe := float(PESCOCO.get(id, 0.0)) * minf(1.0, m / 18.0)
	var ab := 16.0 + maxf(0.0, minf(q, 5.0) - 1.5) * 9.0 + (18.0 if q >= 5.0 else 0.0)
	var bra := v[3]
	if id == "lily" and q >= 2.5:
		bra = lerpf(bra, -22.0, minf(1.0, q - 2.5))
		ab = 30.0
	var g := v[4]
	var vira := 0.0
	if id == "coruja": # chega com a cabeça de ponta-cabeça e desvira de uma vez
		vira = 175.0 * (1.0 - smoothstep(0.10, 0.27, t))
	return {"distancia": v[0], "pose": {
		"tronco": Vector3(v[2], g * 0.4, 0), "pescoco": Vector3(v[2] * 0.3 + pe, 0, 0),
		"cabeca": Vector3(-v[2] * 1.25 - (4.0 if q > 2.0 else 0.0) - pe, g + vira, g * 0.6), "boca": Vector3(m, 0, 0),
		"avanco": Vector3(0, -minf(1.0, m / 16.0) * float(AVANCO.get(id, 34.0)), minf(1.0, m / 16.0) * (14.0 if id == "lily" else 6.0)),
		"bracoE": Vector3(bra, ab + g * 0.4, 0), "antebracoE": Vector3(-35.0 - q * 3.0, 0, 0),
		"bracoD": Vector3(bra * 0.9, -ab - 2.0 + g * 0.4, 0), "antebracoD": Vector3(-50.0 - q * 2.0, 0, 0),
		"palp": Vector3(0.0 if id == "ed" else -12.0, 0, 0), "orelhaE": Vector3(0, g * 0.8, 0), "orelhaD": Vector3(0, g * 0.8, 0)}}
