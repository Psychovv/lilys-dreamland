class_name Poses
## Onde e como cada personagem aparece em cada lugar.
## pos: posição na sala. baixa: quanto o corpo desce por causa das pernas dobradas. mira: vira para a câmera e soma este giro (graus). giro: giro fixo.
## Ângulos das juntas em graus: x inclina para a frente, y para o lado, z gira.

const ANDANDO := {
	"coxaE": Vector3(-22, 0, 0), "canelaE": Vector3(26, 0, 0), "peE": Vector3(-4, 0, 0),
	"coxaD": Vector3(14, 0, 0), "canelaD": Vector3(10, 0, 0), "peD": Vector3(-22, 0, 0),
}
const ENGATINHANDO := {
	"quadril": Vector3(80, 0, 0), "tronco": Vector3(4, 0, 0), "pescoco": Vector3(-14, 0, 0), "cabeca": Vector3(-66, 6, 0),
	"bracoE": Vector3(-118, 6, 0), "antebracoE": Vector3(-30, 0, 0), "bracoD": Vector3(-86, -6, 0), "antebracoD": Vector3(-60, 0, 0),
	"coxaE": Vector3(-80, 0, 0), "canelaE": Vector3(80, 0, 0), "coxaD": Vector3(-90, 0, 0), "canelaD": Vector3(90, 0, 0),
}

const AGACHADA := { ## a coruja, com os joelhos dobrados
	"coxaE": Vector3(-24, -3, 0), "canelaE": Vector3(46, 0, 0), "peE": Vector3(-22, 0, 0),
	"coxaD": Vector3(-10, 5, 0), "canelaD": Vector3(34, 0, 0), "peD": Vector3(-24, 0, 0),
}

const LUGARES := {
	"lily": {
		&"palco": {"pos": Vector3(-1.95, 0.44, -1.2), "giro": 8.0, "pose": {
			"bracoE": Vector3(-20, 18, 0), "antebracoE": Vector3(-95, 0, 20), "cabeca": Vector3(0, -7, 8), "bracoD": Vector3(4, -10, 0), "coxaD": Vector3(0, -4, 0)}},
		&"salao": {"pos": Vector3(0.3, 0, 1.75), "mira": -20.0, "anda": true, "pose": {
			"tronco": Vector3(10, 0, 0), "cabeca": Vector3(-22, -12, 18), "bracoE": Vector3(-60, 8, 0), "antebracoE": Vector3(-50, 0, 0), "bracoD": Vector3(-35, -10, 0), "antebracoD": Vector3(-70, 0, 0)}},
		&"duto": {"pos": Vector3(0.02, -0.32, -3.7), "giro": 0.0, "escala": 0.92, "engatinha": true, "pose": {}},
		&"duto2": {"pos": Vector3(-0.06, -0.30, 0.55), "giro": 6.0, "escala": 0.92, "engatinha": true, "pose": {
			"cabeca": Vector3(-66, -14, 0), "antebracoE": Vector3(-20, 0, 0), "antebracoD": Vector3(-55, 0, 0), "boca": Vector3(14, 0, 0)}},
		&"grade": {"pos": Vector3(-0.02, 1.6, -3.24), "giro": 0.0, "escala": 0.95, "pose": {
			"quadril": Vector3(80, 0, 0), "pescoco": Vector3(-16, 0, 0), "cabeca": Vector3(-46, -10, 0), "boca": Vector3(10, 0, 0),
			"bracoE": Vector3(-138, -24, 0), "antebracoE": Vector3(-4, 0, 0), "maoE": Vector3(40, 0, 0),
			"bracoD": Vector3(-138, 24, 0), "antebracoD": Vector3(-4, 0, 0), "maoD": Vector3(40, 0, 0)}},
		&"apagao": {"pos": Vector3(-2.93, 0, -1.80), "mira": 0.0, "pose": {
			"cabeca": Vector3(6, -14, 0), "boca": Vector3(12, 0, 0), "bracoE": Vector3(-6, 8, 0), "bracoD": Vector3(-6, -8, 0)}},
	},
	"lola": {
		&"palco": {"pos": Vector3(-0.95, 0.44, -1.55), "giro": -6.0, "pose": {
			"bracoD": Vector3(-30, -14, 0), "antebracoD": Vector3(-60, 0, 0), "bracoE": Vector3(-8, 12, 0), "antebracoE": Vector3(-20, 0, 0), "cabeca": Vector3(4, 6, -6), "orelhaE2": Vector3(28, 0, 0)}},
		&"salao": {"pos": Vector3(-1.95, 0, -1.15), "mira": 18.0, "anda": true, "pose": {
			"bracoE": Vector3(-25, 6, 0), "antebracoE": Vector3(-30, 0, 0), "bracoD": Vector3(18, -6, 0), "cabeca": Vector3(-8, 8, -16)}},
		&"corredor_e": {"pos": Vector3(0.3, 0, -1.3), "mira": -8.0, "anda": true, "pose": {
			"tronco": Vector3(8, 4, 0), "bracoE": Vector3(24, 6, 0), "antebracoE": Vector3(-20, 0, 0), "bracoD": Vector3(-30, -6, 0), "antebracoD": Vector3(-45, 0, 0), "cabeca": Vector3(-20, -12, 8), "orelhaD2": Vector3(35, 0, 0)}},
		&"porta_e": {"pos": Vector3(-2.94, 0, -1.846), "mira": 10.0, "anda": true, "pose": {
			"tronco": Vector3(12, 6, 0), "cabeca": Vector3(-8, -14, 0), "bracoD": Vector3(-68, -12, 0), "antebracoD": Vector3(-38, 0, 0), "bracoE": Vector3(-14, 10, 0), "antebracoE": Vector3(-30, 0, 0), "boca": Vector3(7, 0, 0), "orelhaE2": Vector3(30, 0, 0)}},
	},
	"kiki": {
		&"palco": {"pos": Vector3(1.15, 0.44, -1.5), "giro": -12.0, "pose": {
			"bracoE": Vector3(-12, 10, 0), "bracoD": Vector3(-12, -14, 0), "antebracoD": Vector3(-40, 0, 0), "pescoco": Vector3(3, 5, 0), "cabeca": Vector3(2, -9, 8)}},
		&"salao": {"pos": Vector3(3.45, 0, -1.2), "mira": -16.0, "pose": {
			"pescoco": Vector3(8, -10, 0), "cabeca": Vector3(4, 18, 12), "bracoE": Vector3(-14, 8, 0), "antebracoE": Vector3(-30, 0, 0)}},
		&"corredor_d": {"pos": Vector3(-0.3, 0, -1.5), "mira": 10.0, "anda": true, "pose": {
			"pescoco": Vector3(14, 12, 0), "cabeca": Vector3(-20, -20, 0), "bracoE": Vector3(18, 8, 0), "bracoD": Vector3(-28, -8, 0), "antebracoD": Vector3(-40, 0, 0)}},
		&"porta_d": {"pos": Vector3(2.888, 0, -1.833), "mira": -6.0, "pose": {
			"quadril": Vector3(6, 0, 0), "tronco": Vector3(10, -6, 0), "pescoco": Vector3(16, -14, 0), "cabeca": Vector3(-22, 24, 0), "bracoE": Vector3(-55, 10, 0), "antebracoE": Vector3(-50, 0, 0), "bracoD": Vector3(-8, -8, 0)}},
	},
	"cao": {
		&"palco": {"pos": Vector3(0.1, 0.44, -1.15), "giro": 0.0, "pose": {
			"bracoE": Vector3(-52, 14, 0), "antebracoE": Vector3(-85, 0, 0), "bracoD": Vector3(-10, -12, 0), "antebracoD": Vector3(-35, 0, 0), "cabeca": Vector3(-3, -4, 0), "boca": Vector3(6, 0, 0)}},
		&"salao": {"pos": Vector3(0.55, 0, -3.55), "mira": 0.0, "pose": {
			"cabeca": Vector3(-4, 14, 0), "bracoD": Vector3(-6, -8, 0)}},
		&"corredor_d": {"pos": Vector3(0.32, 0, 0.1), "mira": -6.0, "anda": true, "pose": {
			"cabeca": Vector3(-20, 5, 0), "bracoE": Vector3(-12, 10, 0), "antebracoE": Vector3(-30, 0, 0), "bracoD": Vector3(-14, -14, 0), "antebracoD": Vector3(-85, 0, 0)}},
		&"porta_d": {"pos": Vector3(2.858, 0, -1.873), "mira": 0.0, "escala": 1.05, "pose": {
			"tronco": Vector3(6, 0, 0), "cabeca": Vector3(2, -12, 0), "bracoE": Vector3(-30, 14, 0), "antebracoE": Vector3(-105, 0, 0), "bracoD": Vector3(-6, -10, 0), "boca": Vector3(8, 0, 0)}},
	},
	"ed": {
		&"oficina": {"pos": Vector3(-1.15, 0, -1.75), "mira": 14.0, "pose": {
			"quadril": Vector3(6, 0, 0), "tronco": Vector3(16, 5, 0), "pescoco": Vector3(10, 0, 0), "cabeca": Vector3(30, 8, 0), "bracoE": Vector3(-18, 4, 0), "bracoD": Vector3(-16, 2, 0), "antebracoE": Vector3(-8, 0, 0), "coxaE": Vector3(-6, 0, 0), "coxaD": Vector3(-6, 0, 0)}},
		&"oficina2": {"pos": Vector3(0.5, 0, 0.1), "mira": -10.0, "anda": true, "pose": {
			"tronco": Vector3(10, 7, 0), "cabeca": Vector3(-32, 14, 0), "bracoE": Vector3(-75, 10, 0), "antebracoE": Vector3(-45, 0, 0), "bracoD": Vector3(-20, -10, 0), "boca": Vector3(14, 0, 0)}},
		&"corredor_e": {"pos": Vector3(0, 0, -3.8), "mira": 0.0, "corre": true, "pose": {
			"quadril": Vector3(14, 0, 0), "tronco": Vector3(16, -8, 0), "cabeca": Vector3(-42, 8, 0), "boca": Vector3(22, 0, 0), "bracoE": Vector3(-105, 8, 0), "antebracoE": Vector3(-25, 0, 0), "bracoD": Vector3(-85, -14, 0), "antebracoD": Vector3(-40, 0, 0)}},
		&"porta_e": {"pos": Vector3(-2.98, 0, -1.962), "mira": 6.0, "pose": {
			"quadril": Vector3(8, 0, 0), "tronco": Vector3(16, -6, 0), "cabeca": Vector3(-18, 8, 0), "boca": Vector3(24, 0, 0), "bracoE": Vector3(-95, 10, 0), "antebracoE": Vector3(-30, 0, 0), "bracoD": Vector3(-78, -10, 0), "antebracoD": Vector3(-45, 0, 0), "coxaE": Vector3(-35, 0, 0), "canelaE": Vector3(35, 0, 0)}},
	},
	"coruja": {
		&"deposito": {"pos": Vector3(-0.62, 0, -2.45), "mira": -3.0, "baixa": 0.055, "agacha": true, "pose": {
			"tronco": Vector3(14, 3, 0), "cabeca": Vector3(-6, -13, 7), "boca": Vector3(10, 0, 0),
			"bracoE": Vector3(-14, 10, 0), "antebracoE": Vector3(-34, 0, 8), "bracoD": Vector3(-8, -14, 0), "antebracoD": Vector3(-52, 0, -14)}},
		&"deposito2": {"pos": Vector3(-0.35, 0, -0.35), "mira": 4.0, "baixa": 0.055, "agacha": true, "pose": {
			"tronco": Vector3(30, -6, 0), "cabeca": Vector3(-30, 34, 0), "boca": Vector3(20, 0, 0),
			"bracoE": Vector3(-40, 22, 0), "antebracoE": Vector3(-40, 0, 8), "bracoD": Vector3(-50, -18, 0), "antebracoD": Vector3(-46, 0, -14)}},
		&"porta_e": {"pos": Vector3(-3.5, 0, -2.42), "mira": 2.0, "escala": 0.95, "baixa": 0.052, "agacha": true, "pose": {
			"tronco": Vector3(36, 0, 0), "cabeca": Vector3(-32, -22, 0), "boca": Vector3(16, 0, 0),
			"bracoE": Vector3(-46, 10, 0), "antebracoE": Vector3(-50, 0, 8), "bracoD": Vector3(-40, -12, 0), "antebracoD": Vector3(-60, 0, -14)}},
		&"porta_d": {"pos": Vector3(3.5, 0, -2.42), "mira": -2.0, "escala": 0.95, "baixa": 0.052, "agacha": true, "pose": {
			"tronco": Vector3(36, 0, 0), "cabeca": Vector3(-32, 26, 0), "boca": Vector3(16, 0, 0),
			"bracoE": Vector3(-46, 10, 0), "antebracoE": Vector3(-50, 0, 8), "bracoD": Vector3(-40, -12, 0), "antebracoD": Vector3(-60, 0, -14)}},
	},
}

const SALAS_DAS_PORTAS := [&"porta_e", &"porta_d", &"grade", &"apagao"]


## Sala onde fica um lugar.
static func sala(lugar: StringName) -> StringName:
	if lugar in SALAS_DAS_PORTAS:
		return &"escritorio"
	return Turno.sala_de(lugar)


## Coloca o boneco no lugar, na pose certa. `camera` é usada por quem encara o jogador.
static func colocar(b: Animatronico, id: String, lugar: StringName, no_sala: Node3D, camera: Vector3) -> void:
	var d: Dictionary = LUGARES[id][lugar]
	b.global_position = no_sala.to_global(d.pos)
	b.scale = Vector3.ONE * float(d.get("escala", 1.0))
	# pernas dobradas: desce o corpo para o pé encostar no chão, sem levar a sombra junto
	var baixa := float(d.get("baixa", 0.0))
	b.global_position.y -= baixa
	b.sombra.position.y = 0.012 + baixa / b.scale.y
	if d.has("mira"):
		var v := camera - b.global_position
		b.rotation = Vector3(0, atan2(v.x, v.z) + deg_to_rad(d.mira), 0)
	else:
		b.rotation = Vector3(0, deg_to_rad(d.giro), 0)
	var p := {}
	if d.get("anda", false):
		p.merge(ANDANDO)
	if d.get("agacha", false):
		p.merge(AGACHADA)
	if d.get("engatinha", false):
		p.merge(ENGATINHANDO)
	p.merge(d.pose, true)
	b.sombra.visible = not d.get("engatinha", false) and lugar != &"grade"
	b.posar(p, true)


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
