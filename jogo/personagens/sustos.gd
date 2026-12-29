class_name Sustos
## O bote de cada um, quadro a quadro. São robôs: a cara é uma máscara (olho aberto e fixo, sobrancelha parada)
## e só a mandíbula bate, como uma dobradiça. Cada um entra de um jeito e termina estourando a tela.
##
## quadro(id, t) devolve:
##   dist: metros do rosto até a câmera          lugar: desvio do rosto na tela, em meias alturas de tela (x, y)
##   giro: o corpo todo rodado, em graus (180 = de ponta-cabeça)
##   luz: 0 a 1                                  treme: quanto a câmera sacode, 0 a 1
##   olho (opcional): 0 e o olho para de seguir o jogador. É o que acontece quando a cabeça vai para trás
##   pose: juntas, em graus, como em Poses
## A diferença entre um quadro e o anterior vira borrão (Susto._borrar), então giro grande já sai borrado.

const QUADROS := 30.0 ## por segundo. Os trancos entre um quadro e outro fazem parte
const DURACAO := {"lily": 1.0, "lily2": 1.15, "lola": 0.95, "kiki": 1.20, "cao": 1.20, "ed": 1.05, "coruja": 1.15, "ouro": 1.9}
const AVANCO := {"lily": 56.0, "lola": 50.0, "cao": 60.0, "kiki": 40.0, "coruja": 0.0} ## a cabeça vem para a frente, para o queixo não bater no peito
const BOCA := {"coruja": 0.8, "kiki": 0.65, "lily": 0.8, "lola": 0.9, "cao": 0.9}


static func quadro(id: String, tempo: float) -> Dictionary:
	var t := floorf(tempo * QUADROS + 0.01) / QUADROS
	match id:
		"lily": return _lily(t)
		"lily2": return _lily2(t)
		"lola": return _lola(t)
		"kiki": return _kiki(t)
		"cao": return _cao(t)
		"ed": return _ed(t)
		"ouro": return _ouro(t)
	return _coruja(t)


## 0 antes de `a`, 1 depois de `b`, saindo rápido e freando.
static func _ate(t: float, a: float, b: float) -> float:
	var x := clampf((t - a) / (b - a), 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x)


## A mandíbula: abre e fecha de uma vez, sem amaciar.
static func _bate(t: float, periodo: float, aberta := 40.0, fechada := 6.0) -> float:
	return aberta if fposmod(t, periodo) < periodo * 0.6 else fechada


## Vai e volta entre -1 e 1, em degraus irregulares.
static func _tranco(t: float, periodo: float) -> float:
	const PASSOS := [1.0, -0.7, 0.35, -1.0, 0.8, -0.4]
	return PASSOS[int(t / periodo) % 6]


## A cabeça inteira jogada de um lado para o outro, entre -1 e 1, a partir de `ini`. É o que mais assusta: nada de pose para foto.
static func _sacode(t: float, ini: float, hz := 3.1) -> float:
	var x := maxf(0.0, t - ini) * TAU * hz
	return clampf(sin(x) * 1.25 + sin(x * 2.3 + 0.7) * 0.22 * minf(x, 1.0), -1.0, 1.0)


## Desvio que traz a boca para o meio da tela com a cabeça girada: ela fica `k` abaixo dos olhos.
static func _boca(giro: float, k: float) -> Vector2:
	return Vector2(0, k).rotated(deg_to_rad(giro))


static func _pose(id: String, boca: float, inclina: float, cabeca: Vector3, braco_e: Vector3, braco_d: Vector3, cotovelo := -40.0) -> Dictionary:
	var m := boca * float(BOCA.get(id, 1.0))
	return {
		"tronco": Vector3(inclina, 0, 0), "pescoco": Vector3(inclina * 0.3, 0, 0), "cabeca": cabeca - Vector3(inclina * 1.3, 0, 0), "boca": Vector3(m, 0, 0),
		"avanco": Vector3(0, -float(AVANCO.get(id, 34.0)), 8.0),
		"bracoE": braco_e, "antebracoE": Vector3(cotovelo, 0, 0), "bracoD": braco_d, "antebracoD": Vector3(cotovelo * 1.25, 0, 0)}


## Despenca do teto de ponta-cabeça, balança e morde.
static func _lily(t: float) -> Dictionary:
	var cai := _ate(t, 0.0, 0.17)
	var morde := _ate(t, 0.42, 0.56)
	var s := _sacode(t, 0.42)
	var balanco := sin(t * 21.0) * 16.0 * (1.0 - morde) * cai + 34.0 * s * morde
	return {"dist": lerpf(0.72, 0.31, morde), "lugar": Vector2(sin(t * 21.0) * 0.12 * (1.0 - morde), lerpf(2.3, 0.05, cai)) + _boca(180.0 + balanco, 0.50 * morde), "giro": 180.0 + balanco,
		"luz": 1.0, "treme": 0.4 + 0.6 * morde, "olho": 1.0 - morde,
		"pose": _pose("lily", 4.0 if t < 0.17 else _bate(t, 0.166, 46.0, 10.0), 6.0, Vector3(-12.0 * morde * absf(s), 0, 0), Vector3(-150, -48, 0), Vector3(-135, 56, 0), -18.0)}


## O segundo susto dela: espia por baixo, só orelha e olho, tomba a cabeça e pula para cima da câmera.
static func _lily2(t: float) -> Dictionary:
	var espia := _ate(t, 0.0, 0.14)
	var tomba := 0.0 if t < 0.28 else 24.0
	var pula := _ate(t, 0.44, 0.54)
	var morde := _ate(t, 0.72, 0.90)
	var gira := tomba * (1.0 - pula) + 38.0 * _sacode(t, 0.46) * pula
	return {"dist": lerpf(lerpf(0.62, 0.42, pula), 0.29, morde), "lugar": Vector2(0, lerpf(lerpf(-2.2, -0.86, espia), 0.0, pula)) + _boca(gira, 0.22 * pula + 0.42 * morde), "giro": gira,
		"luz": lerpf(0.55, 1.0, pula), "treme": pula,
		"pose": _pose("lily", 0.0 if t < 0.44 else _bate(t - 0.44, 0.166, 46.0, 10.0), 10.0, Vector3(-0.25 * absf(gira) * pula, 0, 0), Vector3(-60, 52, 0), Vector3(-60, -52, 0), -30.0)}


## A dourada não ataca. Ela só está mais perto a cada vez que a luz volta, sem mexer nada, com a boca aberta.
static func _ouro(t: float) -> Dictionary:
	var passo := int(t / 0.38)
	var aceso := fposmod(t, 0.38) > 0.09
	return {"dist": [1.25, 0.86, 0.58, 0.40, 0.27][mini(passo, 4)], "lugar": Vector2(0, 0.10 * passo), "giro": [0.0, -9.0, 6.0, -14.0, 0.0][mini(passo, 4)],
		"luz": (0.8 if aceso else 0.0), "treme": 1.0 if passo >= 4 else 0.0, "olho": 0.0,
		"pose": _pose("lily", 8.0 + 9.0 * passo, 4.0, Vector3(0, 0, 0), Vector3(-4, 6, 0), Vector3(-4, -6, 0), -4.0)}


## Invade pelo lado e a cabeça é jogada para trás, de um ombro para o outro: o olho some e sobra a boca.
static func _lola(t: float) -> Dictionary:
	var entra := _ate(t, 0.0, 0.13)
	var perto := _ate(t, 0.52, 0.80)
	var s := _sacode(t, 0.13, 2.5)
	return {"dist": lerpf(0.50, 0.27, perto), "lugar": Vector2(lerpf(-2.6, 0.0, entra), 0.0) + _boca(44.0 * s, 0.22 + 0.42 * perto), "giro": lerpf(-30.0, 0.0, entra) + 44.0 * s,
		"luz": 1.0, "treme": 0.3 + 0.7 * perto, "olho": 1.0 if t < 0.2 else 0.0,
		"pose": _pose("lola", 5.0 if t < 0.10 else _bate(t, 0.2, 50.0, 14.0), 12.0, Vector3(-20.0 * absf(s), 0, 0), Vector3(-88, 26, 0), Vector3(-30, -14, 0))}


## O pescoço entra deitado pela direita, sem barulho, e a cara para na sua frente, de lado, olhando. Aí a boca vem.
static func _kiki(t: float) -> Dictionary:
	var entra := _ate(t, 0.0, 0.22)
	var vem := _ate(t, 0.46, 0.56)
	var engole := _ate(t, 0.74, 1.0)
	var s := _sacode(t, 0.50, 2.7) * vem
	var gira := (84.0 if t < 0.34 else 97.0) * (1.0 - vem) + (18.0 + 46.0 * s) * vem
	return {"dist": lerpf(lerpf(0.66, 0.46, vem), 0.31, engole), "lugar": Vector2(lerpf(2.9, -0.10, entra) * (1.0 - vem), -0.04 * (1.0 - vem)) + _boca(gira, 0.20 * vem + 0.62 * engole),
		"giro": gira,
		"luz": lerpf(0.45, 1.0, vem), "treme": vem, "olho": 1.0 - engole,
		"pose": _pose("kiki", 0.0 if t < 0.46 else _bate(t - 0.46, 0.2, 52.0, 16.0), 4.0, Vector3(-14.0 * absf(s), 0, 0), Vector3(-20, 14, 0), Vector3(-20, -14, 0))}


## Já está parado na sua frente, no escuro, só os olhos. Depois, de uma vez, está em cima.
static func _cao(t: float) -> Dictionary:
	if t < 0.42:
		return {"dist": 1.0, "lugar": Vector2(0, 0.08), "giro": 0.0, "luz": 0.05, "treme": 0.0, "brilho": 1.8,
			"pose": _pose("cao", 0.0, 0.0, Vector3(0, 14.0 if t > 0.26 else 0.0, 0), Vector3(-3, 6, 0), Vector3(-3, -6, 0), -6.0)}
	var perto := _ate(t, 0.74, 1.0)
	var s := _sacode(t, 0.40, 3.4)
	return {"dist": lerpf(0.42, 0.26, perto), "lugar": _boca(36.0 * s, 0.22 + 0.44 * perto), "giro": 36.0 * s,
		"luz": 1.0, "treme": 1.0, "olho": 1.0 - perto,
		"pose": _pose("cao", _bate(t - 0.42, 0.166, 50.0, 8.0), 14.0, Vector3(-16.0 * absf(s), 0, 0), Vector3(-55, 48, 0), Vector3(-55, -48, 0))}


## Vem correndo do fundo, manco, e bate de cara.
static func _ed(t: float) -> Dictionary:
	var corre := clampf(t / 0.46, 0.0, 1.0)
	var passo := sin(t * 27.0)
	var bate := _ate(t, 0.46, 0.54)
	var s := _sacode(t, 0.54, 3.3) * bate
	return {"dist": lerpf(lerpf(3.4, 0.62, corre), 0.31, bate), "lugar": Vector2(0.16 * passo * (1.0 - bate) - 0.10 * bate, (-0.10 + 0.14 * absf(passo)) * (1.0 - bate)) + _boca(-16.0 + 32.0 * s, 0.52 * bate),
		"giro": (15.0 * passo - 8.0) * (1.0 - bate) + (-16.0 + 32.0 * s) * bate, "luz": 1.0, "treme": 0.25 + 0.75 * bate,
		"pose": _pose("ed", 14.0 if t < 0.3 else _bate(t, 0.133, 46.0, 14.0), 20.0, Vector3(-8.0 * absf(s), 10.0 * passo * (1.0 - bate), 0), Vector3(-70 + 45 * passo, 14, 0), Vector3(-70 - 45 * passo, -14, 0)).merged({
			"coxaE": Vector3(-34 * passo, 0, 0), "coxaD": Vector3(34 * passo, 0, 0), "canelaE": Vector3(24, 0, 0), "canelaD": Vector3(24, 0, 0)})}


## Chega de cabeça virada, desvira num estalo, sacode e encosta um olho só na câmera.
static func _coruja(t: float) -> Dictionary:
	var vem := _ate(t, 0.0, 0.16)
	var olho := _ate(t, 0.72, 0.86)
	var vira := 178.0 if t < 0.30 else (70.0 if t < 0.34 else 0.0)
	var s := _sacode(t, 0.34, 3.6) * (1.0 - olho)
	return {"dist": lerpf(lerpf(1.3, 0.52, vem), 0.22, olho), "lugar": Vector2(0.34 * olho + 0.12 * s, 0.05), "giro": 28.0 * s + _tranco(t, 0.066) * 4.0 * olho,
		"luz": 1.0, "treme": 0.0 if t < 0.30 else 0.7,
		"pose": _pose("coruja", 2.0 if t < 0.34 else _bate(t, 0.133, 42.0, 8.0), 6.0, Vector3(0, vira, 0), Vector3(-60, 40, 0), Vector3(-60, -40, 0))}
