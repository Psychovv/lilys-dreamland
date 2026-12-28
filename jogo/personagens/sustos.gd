class_name Sustos
## O bote de cada um, quadro a quadro. São robôs: a cara é uma máscara (olho aberto e fixo, sobrancelha parada)
## e só a mandíbula bate, como uma dobradiça. Cada um entra de um jeito e termina estourando a tela.
##
## quadro(id, t) devolve:
##   dist: metros do rosto até a câmera          lugar: desvio do rosto na tela, em meias alturas de tela (x, y)
##   giro: o corpo todo rodado, em graus (180 = de ponta-cabeça)
##   luz: 0 a 1                                  treme: quanto a câmera sacode, 0 a 1
##   pose: juntas, em graus, como em Poses

const QUADROS := 30.0 ## por segundo. Os trancos entre um quadro e outro fazem parte
const DURACAO := {"lily": 0.95, "lily2": 1.10, "lola": 0.80, "kiki": 0.90, "cao": 1.15, "ed": 1.0, "coruja": 1.05}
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


static func _pose(id: String, boca: float, inclina: float, cabeca: Vector3, braco_e: Vector3, braco_d: Vector3, cotovelo := -40.0) -> Dictionary:
	var m := boca * float(BOCA.get(id, 1.0))
	return {
		"tronco": Vector3(inclina, 0, 0), "pescoco": Vector3(inclina * 0.3, 0, 0), "cabeca": cabeca - Vector3(inclina * 1.3, 0, 0), "boca": Vector3(m, 0, 0),
		"avanco": Vector3(0, -float(AVANCO.get(id, 34.0)), 8.0),
		"bracoE": braco_e, "antebracoE": Vector3(cotovelo, 0, 0), "bracoD": braco_d, "antebracoD": Vector3(cotovelo * 1.25, 0, 0)}


## Despenca do teto de ponta-cabeça, balança e morde.
static func _lily(t: float) -> Dictionary:
	var cai := _ate(t, 0.0, 0.17)
	var morde := _ate(t, 0.50, 0.66)
	var balanco := sin(t * 21.0) * 16.0 * (1.0 - _ate(t, 0.2, 0.8)) * cai + _tranco(t, 0.066) * 5.0
	return {"dist": lerpf(0.80, 0.36, morde), "lugar": Vector2(sin(t * 21.0) * 0.12 * (1.0 - morde), lerpf(2.3, 0.05, cai) - 0.47 * morde), "giro": 180.0 + balanco,
		"luz": 1.0, "treme": 0.4 + 0.6 * morde,
		"pose": _pose("lily", 4.0 if t < 0.17 else _bate(t, 0.133), 6.0, Vector3(4.0 * morde, 0, 0), Vector3(-150, -48, 0), Vector3(-135, 56, 0), -18.0)}


## O segundo susto dela: espia por baixo, só orelha e olho, tomba a cabeça e pula para cima da câmera.
static func _lily2(t: float) -> Dictionary:
	var espia := _ate(t, 0.0, 0.14)
	var tomba := 0.0 if t < 0.28 else 17.0
	var pula := _ate(t, 0.44, 0.56)
	var morde := _ate(t, 0.76, 0.88)
	var k := _tranco(t, 0.066) * pula
	return {"dist": lerpf(lerpf(0.62, 0.50, pula), 0.34, morde), "lugar": Vector2(0.05 * k, lerpf(lerpf(-2.2, -0.86, espia), 0.16, pula) + 0.28 * morde), "giro": tomba * (1.0 - pula) + 11.0 * k,
		"luz": lerpf(0.55, 1.0, pula), "treme": pula,
		"pose": _pose("lily", 0.0 if t < 0.44 else _bate(t - 0.44, 0.133), 10.0, Vector3(6.0 * pula, -6.0 * k, 0), Vector3(-60, 52, 0), Vector3(-60, -52, 0), -30.0)}


## Invade pelo lado com a cabeça tombada, e a cabeça estala para o outro.
static func _lola(t: float) -> Dictionary:
	var entra := _ate(t, 0.0, 0.13)
	var perto := _ate(t, 0.36, 0.52)
	var tomba := 34.0 if t < 0.27 else (-38.0 if t < 0.43 else 14.0 * _tranco(t, 0.066))
	return {"dist": lerpf(0.62, 0.36, perto), "lugar": Vector2(lerpf(-2.6, 0.0, entra), 0.05 + 0.40 * perto), "giro": tomba * 0.45,
		"luz": 1.0, "treme": 0.3 + 0.7 * perto,
		"pose": _pose("lola", 5.0 if t < 0.10 or (t >= 0.23 and t < 0.30) else _bate(t, 0.166, 44.0, 8.0), 12.0, Vector3(4.0 * perto, tomba, 0), Vector3(-88, 26, 0), Vector3(-30, -14, 0))}


## O pescoço sobe por baixo da tela, para, e a boca desce em cima da câmera.
static func _kiki(t: float) -> Dictionary:
	var sobe := _ate(t, 0.0, 0.26)
	var desce := _ate(t, 0.42, 0.56)
	return {"dist": lerpf(0.78, 0.38, desce), "lugar": Vector2(0.10 * _tranco(t, 0.1) * (1.0 - desce), lerpf(-2.4, 0.22, sobe) + 0.28 * desce), "giro": _tranco(t, 0.066) * (4.0 + 7.0 * desce),
		"luz": 1.0, "treme": 0.2 + 0.8 * desce,
		"pose": _pose("kiki", 3.0 if t < 0.36 else _bate(t, 0.133, 46.0, 10.0), 4.0, Vector3(lerpf(6.0, 2.0, desce), 0, 0), Vector3(-20, 14, 0), Vector3(-20, -14, 0))}


## Já está parado na sua frente, no escuro, só os olhos. Depois, de uma vez, está em cima.
static func _cao(t: float) -> Dictionary:
	if t < 0.42:
		return {"dist": 1.0, "lugar": Vector2(0, 0.08), "giro": 0.0, "luz": 0.05, "treme": 0.0, "brilho": 1.8,
			"pose": _pose("cao", 0.0, 0.0, Vector3(0, 14.0 if t > 0.26 else 0.0, 0), Vector3(-3, 6, 0), Vector3(-3, -6, 0), -6.0)}
	var perto := _ate(t, 0.70, 0.86)
	var k := _tranco(t, 0.066)
	return {"dist": lerpf(0.50, 0.35, perto), "lugar": Vector2(0.06 * k, 0.15 + 0.30 * perto), "giro": 13.0 * k,
		"luz": 1.0, "treme": 1.0,
		"pose": _pose("cao", _bate(t - 0.42, 0.2, 46.0, 4.0), 14.0, Vector3(4.0 * perto, -8.0 * k, 0), Vector3(-55, 48, 0), Vector3(-55, -48, 0))}


## Vem correndo do fundo, manco, e bate de cara.
static func _ed(t: float) -> Dictionary:
	var corre := clampf(t / 0.46, 0.0, 1.0)
	var passo := sin(t * 27.0)
	var bate := _ate(t, 0.46, 0.56)
	return {"dist": lerpf(lerpf(3.4, 0.62, corre), 0.38, bate), "lugar": Vector2(0.16 * passo * (1.0 - bate) - 0.10 * bate, -0.10 + 0.14 * absf(passo) * (1.0 - bate) + 0.50 * bate),
		"giro": (15.0 * passo - 8.0) * (1.0 - bate) + (-16.0 + 9.0 * _tranco(t, 0.066)) * bate, "luz": 1.0, "treme": 0.25 + 0.75 * bate,
		"pose": _pose("ed", 14.0 if t < 0.3 else _bate(t, 0.1, 44.0, 14.0), 20.0, Vector3(5.0 * bate, 10.0 * passo * (1.0 - bate), 0), Vector3(-70 + 45 * passo, 14, 0), Vector3(-70 - 45 * passo, -14, 0)).merged({
			"coxaE": Vector3(-34 * passo, 0, 0), "coxaD": Vector3(34 * passo, 0, 0), "canelaE": Vector3(24, 0, 0), "canelaD": Vector3(24, 0, 0)})}


## Chega de cabeça virada, desvira num estalo e encosta um olho só na câmera.
static func _coruja(t: float) -> Dictionary:
	var vem := _ate(t, 0.0, 0.16)
	var olho := _ate(t, 0.62, 0.76)
	var vira := 178.0 if t < 0.30 else (70.0 if t < 0.34 else 0.0)
	return {"dist": lerpf(lerpf(1.3, 0.60, vem), 0.24, olho), "lugar": Vector2(0.34 * olho, 0.05), "giro": _tranco(t, 0.066) * (3.0 if t > 0.34 else 0.0),
		"luz": 1.0, "treme": 0.0 if t < 0.30 else 0.7,
		"pose": _pose("coruja", 2.0 if t < 0.34 else _bate(t, 0.133, 42.0, 8.0), 6.0, Vector3(0, vira, 0), Vector3(-60, 40, 0), Vector3(-60, -40, 0))}
